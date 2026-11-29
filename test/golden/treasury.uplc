(program 1.1.0
[(lam f_headList_347
   [(lam f_tailList_348
      [(lam f_chooseData_349
         [(lam f_sndPair_350
            [(lam factor_351
               [(lam Z_291
                  (lam ctx_0
                    (case
                      [factor_351 ctx_0]
                      (error)
                      (case
                        [(builtin unConstrData) ctx_0]
                        (lam pv11_pair_a_305
                          (lam pv11_pair_b_306
                            (case
                              [(builtin equalsInteger)
                                pv11_pair_a_305
                                (con integer 0)]
                              (error)
                              (case
                                pv11_pair_b_306
                                (lam pv11_list_h_345
                                  (lam pv11_list_t_346
                                    (case
                                      pv11_list_t_346
                                      (lam pv11_list_h_343
                                        (lam pv11_list_t_344
                                          (case
                                            pv11_list_t_344
                                            (lam pv11_list_h_341
                                              (lam pv11_list_t_342
                                                (case
                                                  pv11_list_t_342
                                                  (lam pv11_list_h_339
                                                    (lam pv11_list_t_340
                                                      (error)))
                                                  (case
                                                    [factor_351
                                                      pv11_list_h_345]
                                                    (error)
                                                    (case
                                                      [(builtin unConstrData)
                                                        pv11_list_h_345]
                                                      (lam pv11_pair_a_303
                                                        (lam pv11_pair_b_304
                                                          (case
                                                            [(builtin equalsInteger)
                                                              pv11_pair_a_303
                                                              (con integer 0)]
                                                            (error)
                                                            (case
                                                              [(force
                                                                 (builtin nullList))
                                                                [f_tailList_348
                                                                  [(force
                                                                    (builtin dropList))
                                                                    (con integer 15)
                                                                    pv11_pair_b_304]]]
                                                              (error)
                                                              (case
                                                                [factor_351
                                                                  pv11_list_h_341]
                                                                (error)
                                                                (case
                                                                  [(builtin unConstrData)
                                                                    pv11_list_h_341]
                                                                  (lam pv11_pair_a_301
                                                                    (lam pv11_pair_b_302
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_301
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_302
                                                                    (lam pv11_list_h_337
                                                                    (lam pv11_list_t_338
                                                                    (case
                                                                    pv11_list_t_338
                                                                    (lam pv11_list_h_335
                                                                    (lam pv11_list_t_336
                                                                    (case
                                                                    pv11_list_t_336
                                                                    (lam pv11_list_h_333
                                                                    (lam pv11_list_t_334
                                                                    (error)))
                                                                    (case
                                                                    [factor_351
                                                                    pv11_list_h_337]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_337]
                                                                    (lam pv11_pair_a_299
                                                                    (lam pv11_pair_b_300
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_299
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_295_59
                                                                    [(lam v3_pay_txid_281_60
                                                                    [(lam v3_shape_tail_296_61
                                                                    [(lam v3_pay_idx_282_62
                                                                    (case
                                                                    v3_shape_tail_296_61
                                                                    (lam pv11_list_h_331
                                                                    (lam pv11_list_t_332
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_349
                                                                    v3_pay_txid_281_60
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_349
                                                                    v3_pay_idx_282_62
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    (case
                                                                    [factor_351
                                                                    pv11_list_h_335]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_335]
                                                                    (lam pv11_pair_a_297
                                                                    (lam pv11_pair_b_298
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_297
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_298
                                                                    (lam pv11_list_h_329
                                                                    (lam pv11_list_t_330
                                                                    (case
                                                                    pv11_list_t_330
                                                                    (lam pv11_list_h_327
                                                                    (lam pv11_list_t_328
                                                                    (error)))
                                                                    [Z_291
                                                                    (lam self_229_83
                                                                    (lam WS_SIGNER_IDX_84
                                                                    (lam WS_AUTH_COUNT_85
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 5)
                                                                    WS_SIGNER_IDX_84]
                                                                    (case
                                                                    [(builtin equalsByteString)
                                                                    [(builtin unBData)
                                                                    [Z_291
                                                                    (lam self_245_229
                                                                    (lam fnd_lst_246_230
                                                                    (lam fnd_idx_247_231
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    fnd_idx_247_231
                                                                    (con integer 0)]
                                                                    [self_245_229
                                                                    [f_tailList_348
                                                                    fnd_lst_246_230]
                                                                    [(builtin subtractInteger)
                                                                    fnd_idx_247_231
                                                                    (con integer 1)]]
                                                                    [f_headList_347
                                                                    fnd_lst_246_230]))))
                                                                    [(builtin unListData)
                                                                    [f_headList_347
                                                                    [f_sndPair_350
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_329]]]]
                                                                    [(builtin subtractInteger)
                                                                    WS_SIGNER_IDX_84
                                                                    (con integer 1)]]]
                                                                    [(builtin unBData)
                                                                    [f_headList_347
                                                                    [f_tailList_348
                                                                    [f_tailList_348
                                                                    [f_sndPair_350
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_343]]]]]]]
                                                                    [self_229_83
                                                                    [(builtin addInteger)
                                                                    WS_SIGNER_IDX_84
                                                                    (con integer 1)]
                                                                    WS_AUTH_COUNT_85]
                                                                    [self_229_83
                                                                    [(builtin addInteger)
                                                                    WS_SIGNER_IDX_84
                                                                    (con integer 1)]
                                                                    [(builtin addInteger)
                                                                    WS_AUTH_COUNT_85
                                                                    (con integer 1)]])
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    WS_AUTH_COUNT_85
                                                                    (con integer 1)]
                                                                    [(lam link_fields_cached_treasury_redeemer_5_90
                                                                    [(lam sig_expected_18_94
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    (case
                                                                    [(builtin unListData)
                                                                    [f_headList_347
                                                                    [f_tailList_348
                                                                    [(force
                                                                    (builtin dropList))
                                                                    (con integer 7)
                                                                    pv11_pair_b_304]]]]
                                                                    (lam pv11_list_h_325
                                                                    (lam pv11_list_t_326
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    sig_expected_18_94
                                                                    pv11_list_h_325]
                                                                    (case
                                                                    pv11_list_t_326
                                                                    (lam pv11_list_h_323
                                                                    (lam pv11_list_t_324
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    sig_expected_18_94
                                                                    pv11_list_h_323]
                                                                    (case
                                                                    pv11_list_t_324
                                                                    (lam pv11_list_h_321
                                                                    (lam pv11_list_t_322
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    sig_expected_18_94
                                                                    pv11_list_h_321]
                                                                    (case
                                                                    pv11_list_t_322
                                                                    (lam pv11_list_h_319
                                                                    (lam pv11_list_t_320
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    sig_expected_18_94
                                                                    pv11_list_h_319]
                                                                    (case
                                                                    pv11_list_t_320
                                                                    (lam pv11_list_h_317
                                                                    (lam pv11_list_t_318
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    sig_expected_18_94
                                                                    pv11_list_h_317]
                                                                    (case
                                                                    pv11_list_t_318
                                                                    (lam pv11_list_h_315
                                                                    (lam pv11_list_t_316
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    sig_expected_18_94
                                                                    pv11_list_h_315]
                                                                    (case
                                                                    pv11_list_t_316
                                                                    (lam pv11_list_h_313
                                                                    (lam pv11_list_t_314
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    sig_expected_18_94
                                                                    pv11_list_h_313]
                                                                    (case
                                                                    pv11_list_t_314
                                                                    (lam pv11_list_h_311
                                                                    (lam pv11_list_t_312
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    sig_expected_18_94
                                                                    pv11_list_h_311]
                                                                    (case
                                                                    pv11_list_t_312
                                                                    (lam pv11_list_h_309
                                                                    (lam pv11_list_t_310
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    sig_expected_18_94
                                                                    pv11_list_h_309]
                                                                    (case
                                                                    pv11_list_t_310
                                                                    (lam pv11_list_h_307
                                                                    (lam pv11_list_t_308
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    sig_expected_18_94
                                                                    pv11_list_h_307]
                                                                    (con bool False)
                                                                    (con bool True))))
                                                                    (con bool False))
                                                                    (con bool True))))
                                                                    (con bool False))
                                                                    (con bool True))))
                                                                    (con bool False))
                                                                    (con bool True))))
                                                                    (con bool False))
                                                                    (con bool True))))
                                                                    (con bool False))
                                                                    (con bool True))))
                                                                    (con bool False))
                                                                    (con bool True))))
                                                                    (con bool False))
                                                                    (con bool True))))
                                                                    (con bool False))
                                                                    (con bool True))))
                                                                    (con bool False))
                                                                    (con bool True))))
                                                                    (con bool False))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_347
                                                                    link_fields_cached_treasury_redeemer_5_90]]
                                                                    (con integer 0)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_347
                                                                    link_fields_cached_treasury_redeemer_5_90]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    [(lam ignore_221_222
                                                                    (con unit ()))
                                                                    [Z_291
                                                                    (lam self_156_170
                                                                    (lam WS_SIGNER_IDX_171
                                                                    (lam WS_APPROVAL_COUNT_172
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 5)
                                                                    WS_SIGNER_IDX_171]
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [Z_291
                                                                    (lam self_180_192
                                                                    (lam lst_182_193
                                                                    (lam item_183_194
                                                                    (case
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lst_182_193]
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_headList_347
                                                                    lst_182_193]
                                                                    item_183_194]
                                                                    [self_180_192
                                                                    [f_tailList_348
                                                                    lst_182_193]
                                                                    item_183_194]
                                                                    (con bool True))
                                                                    (con bool False)))))
                                                                    [(builtin unListData)
                                                                    [f_headList_347
                                                                    [f_tailList_348
                                                                    [(force
                                                                    (builtin dropList))
                                                                    (con integer 7)
                                                                    pv11_pair_b_304]]]]
                                                                    [Z_291
                                                                    (lam self_164_206
                                                                    (lam fnd_lst_165_207
                                                                    (lam fnd_idx_166_208
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    fnd_idx_166_208
                                                                    (con integer 0)]
                                                                    [self_164_206
                                                                    [f_tailList_348
                                                                    fnd_lst_165_207]
                                                                    [(builtin subtractInteger)
                                                                    fnd_idx_166_208
                                                                    (con integer 1)]]
                                                                    [f_headList_347
                                                                    fnd_lst_165_207]))))
                                                                    [(builtin unListData)
                                                                    [f_headList_347
                                                                    [f_sndPair_350
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_329]]]]
                                                                    [(builtin subtractInteger)
                                                                    WS_SIGNER_IDX_171
                                                                    (con integer 1)]]]
                                                                    (delay
                                                                    [self_156_170
                                                                    [(builtin addInteger)
                                                                    WS_SIGNER_IDX_171
                                                                    (con integer 1)]
                                                                    [(builtin addInteger)
                                                                    WS_APPROVAL_COUNT_172
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [self_156_170
                                                                    [(builtin addInteger)
                                                                    WS_SIGNER_IDX_171
                                                                    (con integer 1)]
                                                                    WS_APPROVAL_COUNT_172])])
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    WS_APPROVAL_COUNT_172
                                                                    [(builtin unIData)
                                                                    [f_headList_347
                                                                    [f_tailList_348
                                                                    [f_tailList_348
                                                                    [f_sndPair_350
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_329]]]]]]]
                                                                    (con unit ())
                                                                    (error))))))
                                                                    (con integer 1)
                                                                    (con integer 0)]])
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_347
                                                                    [f_tailList_348
                                                                    link_fields_cached_treasury_redeemer_5_90]]]
                                                                    (con integer 1)]
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_347
                                                                    [f_tailList_348
                                                                    [f_sndPair_350
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_329]]]]]
                                                                    [(builtin unIData)
                                                                    [f_headList_347
                                                                    [f_tailList_348
                                                                    link_fields_cached_treasury_redeemer_5_90]]]]
                                                                    (con unit ())
                                                                    (error))
                                                                    (error))))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_347
                                                                    [f_tailList_348
                                                                    [f_tailList_348
                                                                    link_fields_cached_treasury_redeemer_5_90]]]])
                                                                    [f_sndPair_350
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_343]]]
                                                                    (error))))))
                                                                    (con integer 1)
                                                                    (con integer 0)])))
                                                                    (error)))))))))))
                                                                    [f_headList_347
                                                                    v3_shape_tail_295_59]])
                                                                    [f_tailList_348
                                                                    v3_shape_tail_295_59]])
                                                                    [f_headList_347
                                                                    pv11_pair_b_300]])
                                                                    [f_tailList_348
                                                                    pv11_pair_b_300]]))))))))
                                                                    (error))))
                                                                    (error))))))))))))))))
                                            (error))))
                                      (error))))
                                (error)))))))))
                 (lam f_292
                   [(lam x_293 [f_292 (lam v_294 [x_293 x_293 v_294])])
                     (lam x_295 [f_292 (lam v_296 [x_295 x_295 v_296])])])])
              (lam ctx_352
                [f_chooseData_349
                  ctx_352
                  (con bool True)
                  (con bool False)
                  (con bool False)
                  (con bool False)
                  (con bool False)])])
           (force (force (builtin sndPair)))])
        (force (builtin chooseData))])
     (force (builtin tailList))])
  (force (builtin headList))])