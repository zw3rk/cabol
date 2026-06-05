(program 1.1.0
(lam ctx
  [(lam PROP_SCRIPT
     [(lam v3_ctx_pair
        [(lam v3_ctx_fields
           [(lam TREASURY_CONTEXT
              [(lam v3_ctx_tail1
                 [(lam v3_ctx_tail2
                    [(lam v3_scriptInfo
                       [(lam v3_si_pair
                          [(lam v3_si_fields
                             [(lam v3_si_tail
                                [(lam v3_maybeDatum
                                   [(lam v3_md_pair
                                      [(lam v3_md_fields
                                         [(lam TREASURY_DATUM
                                            [(lam ignore_438
                                               [(lam WS_PROP_ID
                                                  (force
                                                    [(force
                                                       (builtin ifThenElse))
                                                      [(lam y_129_bs_132
                                                         [(lam eq_result_133
                                                            (force
                                                              [(force
                                                                 (builtin ifThenElse))
                                                                eq_result_133
                                                                (delay
                                                                  (con bool False))
                                                                (delay
                                                                  (con bool True))]))
                                                           [(builtin equalsByteString)
                                                             WS_PROP_ID
                                                             y_129_bs_132]])
                                                        [(builtin unBData)
                                                          [(force
                                                             (builtin headList))
                                                            [(force
                                                               (force
                                                                 (builtin sndPair)))
                                                              [(builtin unConstrData)
                                                                TREASURY_DATUM]]]]]
                                                      (delay (error))
                                                      (delay
                                                        [(lam WS_PROP_STATE
                                                           (force
                                                             [(force
                                                                (builtin ifThenElse))
                                                               [(lam eq_result_219
                                                                  (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_219
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                 [(builtin equalsInteger)
                                                                   WS_PROP_STATE
                                                                   (con integer 1)]]
                                                               (delay (error))
                                                               (delay
                                                                 [(lam WS_PROP_PAYLOAD
                                                                    [(lam WS_AMT_CACHE_uw_312
                                                                    [(lam WS_AMT_BS
                                                                    [(lam WS_CONCAT_1
                                                                    [(lam WS_CONCAT_2
                                                                    [(lam WS_CONCAT_3
                                                                    [(lam WS_EXPECTED_PAYLOAD
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_336
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_336
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsByteString)
                                                                    WS_PROP_PAYLOAD
                                                                    WS_EXPECTED_PAYLOAD]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_PAID_AMT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_433_int_436
                                                                    [(builtin lessThanInteger)
                                                                    WS_PAID_AMT
                                                                    y_433_int_436])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    TREASURY_DATUM]]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam pair_429
                                                                    [(lam txfields_423
                                                                    [(lam tl_424
                                                                    [(lam tl_425
                                                                    [(lam vpp_outs_d_337
                                                                    [(lam vpp_outs_l_338
                                                                    [(lam vpp_walker_339
                                                                    [vpp_walker_339
                                                                    vpp_outs_l_338
                                                                    (con integer 0)])
                                                                    [(lam f
                                                                    [(lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])
                                                                    (lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])])
                                                                    (lam vpp_self_340
                                                                    (lam vpp_lst_341
                                                                    (lam vpp_acc_342
                                                                    [(lam vpp_empty_361
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_empty_361
                                                                    (delay
                                                                    vpp_acc_342)
                                                                    (delay
                                                                    [(lam vpp_head_347
                                                                    [(lam pair_418
                                                                    [(lam vpp_oflds_348
                                                                    [(lam vpp_addr_349
                                                                    [(lam pair_414
                                                                    [(lam vpp_aflds_350
                                                                    [(lam vpp_cred_351
                                                                    [(lam vpp_cpair_352
                                                                    [(lam vpp_ctag_353
                                                                    [(lam vpp_ispk_362
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_ispk_362
                                                                    (delay
                                                                    [(lam vpp_cflds_354
                                                                    [(lam vpp_apkh_355
                                                                    [(lam vpp_match_363
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_match_363
                                                                    (delay
                                                                    [(lam tl_404
                                                                    [(lam vpp_val_356
                                                                    [(lam vpp_outer_357
                                                                    [(lam vpp_amt_358
                                                                    [(lam vpp_acc1_359
                                                                    [(lam vpp_tail_360
                                                                    [vpp_self_340
                                                                    vpp_tail_360
                                                                    vpp_acc1_359])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_341]])
                                                                    [(builtin addInteger)
                                                                    vpp_acc_342
                                                                    vpp_amt_358]])
                                                                    [(lam lookup_fn_390
                                                                    [lookup_fn_390
                                                                    vpp_outer_357])
                                                                    [(lam f
                                                                    [(lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])
                                                                    (lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])])
                                                                    (lam lookup_self
                                                                    (lam lookup_lst_391
                                                                    [(lam lookup_empty_392
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_392
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_393
                                                                    [(lam lookup_key_394
                                                                    [(lam lookup_match_395
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_395
                                                                    (delay
                                                                    [(lam voa_inner_m_371
                                                                    [(lam voa_inner_p_372
                                                                    [(lam lookup_fn_376
                                                                    [lookup_fn_376
                                                                    voa_inner_p_372])
                                                                    [(lam f
                                                                    [(lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])
                                                                    (lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])])
                                                                    (lam lookup_self
                                                                    (lam lookup_lst_377
                                                                    [(lam lookup_empty_378
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_378
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_379
                                                                    [(lam lookup_key_380
                                                                    [(lam lookup_match_381
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_381
                                                                    (delay
                                                                    [(lam voa_amount_d_373
                                                                    [(builtin unIData)
                                                                    voa_amount_d_373])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_379]])
                                                                    (delay
                                                                    [(lam lookup_tail_382
                                                                    [lookup_self
                                                                    lookup_tail_382])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_377]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_380
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    TREASURY_DATUM]]]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_379]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_377]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_377]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_371]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_393]])
                                                                    (delay
                                                                    [(lam lookup_tail_396
                                                                    [lookup_self
                                                                    lookup_tail_396])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_391]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_394
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    TREASURY_DATUM]]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_393]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_391]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_391]]))]]])
                                                                    [(builtin unMapData)
                                                                    vpp_val_356]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_404]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_oflds_348]])
                                                                    (delay
                                                                    [(lam vpp_tail_360
                                                                    [vpp_self_340
                                                                    vpp_tail_360
                                                                    vpp_acc_342])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_341]])]))
                                                                    [(builtin equalsData)
                                                                    vpp_apkh_355
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    TREASURY_DATUM]]]]]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_cflds_354]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vpp_cpair_352]])
                                                                    (delay
                                                                    [(lam vpp_tail_360
                                                                    [vpp_self_340
                                                                    vpp_tail_360
                                                                    vpp_acc_342])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_341]])]))
                                                                    [(builtin equalsInteger)
                                                                    vpp_ctag_353
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    vpp_cpair_352]])
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_351]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_aflds_350]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_414]])
                                                                    [(builtin unConstrData)
                                                                    vpp_addr_349]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_oflds_348]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_418]])
                                                                    [(builtin unConstrData)
                                                                    vpp_head_347]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_lst_341]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    vpp_lst_341]])))]])
                                                                    [(builtin unListData)
                                                                    vpp_outs_d_337]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_425]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_424]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_423]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_429]])
                                                                    [(builtin unConstrData)
                                                                    TREASURY_CONTEXT]]])]))
                                                                    [(builtin sha2_256)
                                                                    WS_CONCAT_3]])
                                                                    [(builtin appendByteString)
                                                                    WS_CONCAT_2
                                                                    WS_AMT_BS]])
                                                                    [(lam fnarg_uw_324
                                                                    [(builtin appendByteString)
                                                                    WS_CONCAT_1
                                                                    fnarg_uw_324])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    TREASURY_DATUM]]]]]]]]])
                                                                    [(lam fnarg_uw_318
                                                                    [(lam fnarg_uw_319
                                                                    [(builtin appendByteString)
                                                                    fnarg_uw_318
                                                                    fnarg_uw_319])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    TREASURY_DATUM]]]]]]])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    TREASURY_DATUM]]]]]]])
                                                                    [(builtin integerToByteString)
                                                                    (con bool True)
                                                                    (con integer 8)
                                                                    WS_AMT_CACHE_uw_312]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    TREASURY_DATUM]]]]]]]]])
                                                                   [(lam pair_309
                                                                    [(lam txfields_307
                                                                    [(lam rid_ins_d_220
                                                                    [(lam rid_ins_l_221
                                                                    [(lam rid_walker_222
                                                                    [rid_walker_222
                                                                    rid_ins_l_221])
                                                                    [(lam f
                                                                    [(lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])
                                                                    (lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])])
                                                                    (lam rid_self_223
                                                                    (lam rid_lst_224
                                                                    [(lam rid_empty_247
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    rid_empty_247
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam rid_head_226
                                                                    [(lam pair_302
                                                                    [(lam rid_iflds_227
                                                                    [(lam tl_299
                                                                    [(lam rid_txout_228
                                                                    [(lam pair_296
                                                                    [(lam rid_toflds_229
                                                                    [(lam rid_addr_230
                                                                    [(lam pair_292
                                                                    [(lam rid_aflds_231
                                                                    [(lam rid_cred_232
                                                                    [(lam rid_cpair_233
                                                                    [(lam rid_ctag_234
                                                                    [(lam rid_isscr_248
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    rid_isscr_248
                                                                    (delay
                                                                    [(lam rid_cflds_235
                                                                    [(lam rid_ahash_236
                                                                    [(lam rid_hashe_249
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    rid_hashe_249
                                                                    (delay
                                                                    [(lam tl_282
                                                                    [(lam tl_283
                                                                    [(lam rid_dat_d_237
                                                                    [(lam rid_dat_p_238
                                                                    [(lam rid_dat_t_239
                                                                    [(lam rid_isinl_250
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    rid_isinl_250
                                                                    (delay
                                                                    [(lam rid_dat_f_240
                                                                    [(lam rid_inl_d_241
                                                                    [(lam rid_inl_p_242
                                                                    [(lam rid_inl_f_243
                                                                    [(lam tl_259
                                                                    [(lam tl_260
                                                                    [(lam tl_261
                                                                    [(lam tl_262
                                                                    [(lam tl_263
                                                                    [(lam tl_264
                                                                    [(lam tl_265
                                                                    [(lam tl_266
                                                                    [(lam rid_tgt_d_244
                                                                    [(builtin unBData)
                                                                    rid_tgt_d_244])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_266]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_265]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_264]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_263]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_262]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_261]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_260]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_259]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    rid_inl_f_243]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    rid_inl_p_242]])
                                                                    [(builtin unConstrData)
                                                                    rid_inl_d_241]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rid_dat_f_240]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    rid_dat_p_238]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    rid_dat_t_239
                                                                    (con integer 2)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    rid_dat_p_238]])
                                                                    [(builtin unConstrData)
                                                                    rid_dat_d_237]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_283]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_282]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    rid_toflds_229]])
                                                                    (delay
                                                                    [(lam rid_tail_246
                                                                    [rid_self_223
                                                                    rid_tail_246])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    rid_lst_224]])]))
                                                                    [(builtin equalsData)
                                                                    rid_ahash_236
                                                                    PROP_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rid_cflds_235]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    rid_cpair_233]])
                                                                    (delay
                                                                    [(lam rid_tail_246
                                                                    [rid_self_223
                                                                    rid_tail_246])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    rid_lst_224]])]))
                                                                    [(builtin equalsInteger)
                                                                    rid_ctag_234
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    rid_cpair_233]])
                                                                    [(builtin unConstrData)
                                                                    rid_cred_232]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rid_aflds_231]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_292]])
                                                                    [(builtin unConstrData)
                                                                    rid_addr_230]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rid_toflds_229]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_296]])
                                                                    [(builtin unConstrData)
                                                                    rid_txout_228]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_299]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    rid_iflds_227]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_302]])
                                                                    [(builtin unConstrData)
                                                                    rid_head_226]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rid_lst_224]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    rid_lst_224]]))]])
                                                                    [(builtin unListData)
                                                                    rid_ins_d_220]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    txfields_307]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_309]])
                                                                    [(builtin unConstrData)
                                                                    TREASURY_CONTEXT]]])]))
                                                          [(lam pair_212
                                                             [(lam txfields_210
                                                                [(lam rid_ins_d_135
                                                                   [(lam rid_ins_l_136
                                                                    [(lam rid_walker_137
                                                                    [rid_walker_137
                                                                    rid_ins_l_136])
                                                                    [(lam f
                                                                    [(lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])
                                                                    (lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])])
                                                                    (lam rid_self_138
                                                                    (lam rid_lst_139
                                                                    [(lam rid_empty_162
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    rid_empty_162
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam rid_head_141
                                                                    [(lam pair_205
                                                                    [(lam rid_iflds_142
                                                                    [(lam tl_202
                                                                    [(lam rid_txout_143
                                                                    [(lam pair_199
                                                                    [(lam rid_toflds_144
                                                                    [(lam rid_addr_145
                                                                    [(lam pair_195
                                                                    [(lam rid_aflds_146
                                                                    [(lam rid_cred_147
                                                                    [(lam rid_cpair_148
                                                                    [(lam rid_ctag_149
                                                                    [(lam rid_isscr_163
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    rid_isscr_163
                                                                    (delay
                                                                    [(lam rid_cflds_150
                                                                    [(lam rid_ahash_151
                                                                    [(lam rid_hashe_164
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    rid_hashe_164
                                                                    (delay
                                                                    [(lam tl_185
                                                                    [(lam tl_186
                                                                    [(lam rid_dat_d_152
                                                                    [(lam rid_dat_p_153
                                                                    [(lam rid_dat_t_154
                                                                    [(lam rid_isinl_165
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    rid_isinl_165
                                                                    (delay
                                                                    [(lam rid_dat_f_155
                                                                    [(lam rid_inl_d_156
                                                                    [(lam rid_inl_p_157
                                                                    [(lam rid_inl_f_158
                                                                    [(lam tl_174
                                                                    [(lam tl_175
                                                                    [(lam rid_tgt_d_159
                                                                    [(builtin unIData)
                                                                    rid_tgt_d_159])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_175]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_174]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    rid_inl_f_158]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    rid_inl_p_157]])
                                                                    [(builtin unConstrData)
                                                                    rid_inl_d_156]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rid_dat_f_155]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    rid_dat_p_153]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    rid_dat_t_154
                                                                    (con integer 2)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    rid_dat_p_153]])
                                                                    [(builtin unConstrData)
                                                                    rid_dat_d_152]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_186]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_185]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    rid_toflds_144]])
                                                                    (delay
                                                                    [(lam rid_tail_161
                                                                    [rid_self_138
                                                                    rid_tail_161])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    rid_lst_139]])]))
                                                                    [(builtin equalsData)
                                                                    rid_ahash_151
                                                                    PROP_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rid_cflds_150]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    rid_cpair_148]])
                                                                    (delay
                                                                    [(lam rid_tail_161
                                                                    [rid_self_138
                                                                    rid_tail_161])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    rid_lst_139]])]))
                                                                    [(builtin equalsInteger)
                                                                    rid_ctag_149
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    rid_cpair_148]])
                                                                    [(builtin unConstrData)
                                                                    rid_cred_147]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rid_aflds_146]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_195]])
                                                                    [(builtin unConstrData)
                                                                    rid_addr_145]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rid_toflds_144]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_199]])
                                                                    [(builtin unConstrData)
                                                                    rid_txout_143]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_202]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    rid_iflds_142]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_205]])
                                                                    [(builtin unConstrData)
                                                                    rid_head_141]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rid_lst_139]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    rid_lst_139]]))]])
                                                                    [(builtin unListData)
                                                                    rid_ins_d_135]])
                                                                  [(force
                                                                    (builtin headList))
                                                                    txfields_210]])
                                                               [(force
                                                                  (force
                                                                    (builtin sndPair)))
                                                                 pair_212]])
                                                            [(builtin unConstrData)
                                                              TREASURY_CONTEXT]]])]))
                                                 [(lam pair_125
                                                    [(lam txfields_123
                                                       [(lam rid_ins_d_52
                                                          [(lam rid_ins_l_53
                                                             [(lam rid_walker_54
                                                                [rid_walker_54
                                                                  rid_ins_l_53])
                                                               [(lam f
                                                                  [(lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])
                                                                    (lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])])
                                                                 (lam rid_self_55
                                                                   (lam rid_lst_56
                                                                    [(lam rid_empty_79
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    rid_empty_79
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam rid_head_58
                                                                    [(lam pair_118
                                                                    [(lam rid_iflds_59
                                                                    [(lam tl_115
                                                                    [(lam rid_txout_60
                                                                    [(lam pair_112
                                                                    [(lam rid_toflds_61
                                                                    [(lam rid_addr_62
                                                                    [(lam pair_108
                                                                    [(lam rid_aflds_63
                                                                    [(lam rid_cred_64
                                                                    [(lam rid_cpair_65
                                                                    [(lam rid_ctag_66
                                                                    [(lam rid_isscr_80
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    rid_isscr_80
                                                                    (delay
                                                                    [(lam rid_cflds_67
                                                                    [(lam rid_ahash_68
                                                                    [(lam rid_hashe_81
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    rid_hashe_81
                                                                    (delay
                                                                    [(lam tl_98
                                                                    [(lam tl_99
                                                                    [(lam rid_dat_d_69
                                                                    [(lam rid_dat_p_70
                                                                    [(lam rid_dat_t_71
                                                                    [(lam rid_isinl_82
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    rid_isinl_82
                                                                    (delay
                                                                    [(lam rid_dat_f_72
                                                                    [(lam rid_inl_d_73
                                                                    [(lam rid_inl_p_74
                                                                    [(lam rid_inl_f_75
                                                                    [(lam rid_tgt_d_76
                                                                    [(builtin unBData)
                                                                    rid_tgt_d_76])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rid_inl_f_75]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    rid_inl_p_74]])
                                                                    [(builtin unConstrData)
                                                                    rid_inl_d_73]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rid_dat_f_72]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    rid_dat_p_70]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    rid_dat_t_71
                                                                    (con integer 2)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    rid_dat_p_70]])
                                                                    [(builtin unConstrData)
                                                                    rid_dat_d_69]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_99]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_98]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    rid_toflds_61]])
                                                                    (delay
                                                                    [(lam rid_tail_78
                                                                    [rid_self_55
                                                                    rid_tail_78])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    rid_lst_56]])]))
                                                                    [(builtin equalsData)
                                                                    rid_ahash_68
                                                                    PROP_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rid_cflds_67]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    rid_cpair_65]])
                                                                    (delay
                                                                    [(lam rid_tail_78
                                                                    [rid_self_55
                                                                    rid_tail_78])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    rid_lst_56]])]))
                                                                    [(builtin equalsInteger)
                                                                    rid_ctag_66
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    rid_cpair_65]])
                                                                    [(builtin unConstrData)
                                                                    rid_cred_64]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rid_aflds_63]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_108]])
                                                                    [(builtin unConstrData)
                                                                    rid_addr_62]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rid_toflds_61]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_112]])
                                                                    [(builtin unConstrData)
                                                                    rid_txout_60]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_115]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    rid_iflds_59]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_118]])
                                                                    [(builtin unConstrData)
                                                                    rid_head_58]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rid_lst_56]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    rid_lst_56]]))]])
                                                            [(builtin unListData)
                                                              rid_ins_d_52]])
                                                         [(force
                                                            (builtin headList))
                                                           txfields_123]])
                                                      [(force
                                                         (force
                                                           (builtin sndPair)))
                                                        pair_125]])
                                                   [(builtin unConstrData)
                                                     TREASURY_CONTEXT]]])
                                              [(lam pair_49
                                                 [(lam txfields_47
                                                    [(lam atin_ins_d_2
                                                       [(lam atin_ins_l_3
                                                          [(lam atin_walker_4
                                                             [atin_walker_4
                                                               atin_ins_l_3])
                                                            [(lam f
                                                               [(lam x
                                                                  [f
                                                                    (lam v
                                                                    [x x v])])
                                                                 (lam x
                                                                   [f
                                                                    (lam v
                                                                    [x x v])])])
                                                              (lam atin_self_5
                                                                (lam atin_lst_6
                                                                  [(lam atin_empty_21
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    atin_empty_21
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam atin_head_7
                                                                    [(lam pair_42
                                                                    [(lam atin_in_flds_8
                                                                    [(lam tl_39
                                                                    [(lam atin_txout_9
                                                                    [(lam pair_36
                                                                    [(lam atin_to_flds_10
                                                                    [(lam atin_addr_11
                                                                    [(lam pair_32
                                                                    [(lam atin_addr_flds_12
                                                                    [(lam atin_cred_13
                                                                    [(lam atin_cred_pair_14
                                                                    [(lam atin_cred_tag_15
                                                                    [(lam atin_isscr_17
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    atin_isscr_17
                                                                    (delay
                                                                    [(lam atin_cred_flds_18
                                                                    [(lam atin_hash_19
                                                                    [(lam atin_hash_eq_20
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    atin_hash_eq_20
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam atin_tail_22
                                                                    [atin_self_5
                                                                    atin_tail_22])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    atin_lst_6]])]))
                                                                    [(builtin equalsData)
                                                                    atin_hash_19
                                                                    PROP_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    atin_cred_flds_18]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    atin_cred_pair_14]])
                                                                    (delay
                                                                    [(lam atin_tail_22
                                                                    [atin_self_5
                                                                    atin_tail_22])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    atin_lst_6]])]))
                                                                    [(builtin equalsInteger)
                                                                    atin_cred_tag_15
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    atin_cred_pair_14]])
                                                                    [(builtin unConstrData)
                                                                    atin_cred_13]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    atin_addr_flds_12]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_32]])
                                                                    [(builtin unConstrData)
                                                                    atin_addr_11]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    atin_to_flds_10]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_36]])
                                                                    [(builtin unConstrData)
                                                                    atin_txout_9]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_39]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    atin_in_flds_8]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_42]])
                                                                    [(builtin unConstrData)
                                                                    atin_head_7]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    atin_lst_6]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    atin_lst_6]]))]])
                                                         [(builtin unListData)
                                                           atin_ins_d_2]])
                                                      [(force
                                                         (builtin headList))
                                                        txfields_47]])
                                                   [(force
                                                      (force (builtin sndPair)))
                                                     pair_49]])
                                                [(builtin unConstrData)
                                                  TREASURY_CONTEXT]]])
                                           [(force (builtin headList))
                                             v3_md_fields]])
                                        [(force (force (builtin sndPair)))
                                          v3_md_pair]])
                                     [(builtin unConstrData) v3_maybeDatum]])
                                  [(force (builtin headList)) v3_si_tail]])
                               [(force (builtin tailList)) v3_si_fields]])
                            [(force (force (builtin sndPair))) v3_si_pair]])
                         [(builtin unConstrData) v3_scriptInfo]])
                      [(force (builtin headList)) v3_ctx_tail2]])
                   [(force (builtin tailList)) v3_ctx_tail1]])
                [(force (builtin tailList)) v3_ctx_fields]])
             [(force (builtin headList)) v3_ctx_fields]])
          [(force (force (builtin sndPair))) v3_ctx_pair]])
       [(builtin unConstrData) ctx]])
    [(builtin bData)
      (con bytestring #babababababababababababababababababababababababababababa)]]))