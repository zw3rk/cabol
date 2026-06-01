(program 1.1.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam HEAD_CONTEXT
           [(lam v3_ctx_tail1
              [(lam HEAD_REDEEMER
                 [(lam v3_ctx_tail2
                    [(lam v3_scriptInfo
                       [(lam v3_si_pair
                          [(lam v3_si_fields
                             [(lam v3_si_tail
                                [(lam v3_maybeDatum
                                   [(lam v3_md_pair
                                      [(lam v3_md_fields
                                         [(lam HEAD_DATUM
                                            [(lam HEAD_SCRIPT
                                               (force
                                                 [(force (builtin ifThenElse))
                                                   [(lam cc_unwrapped_381
                                                      [(builtin equalsInteger)
                                                        cc_unwrapped_381
                                                        (con integer 0)])
                                                     [(builtin unIData)
                                                       [(force
                                                          (builtin headList))
                                                         [(force
                                                            (force
                                                              (builtin sndPair)))
                                                           [(builtin unConstrData)
                                                             HEAD_REDEEMER]]]]]
                                                   (delay
                                                     (force
                                                       [(force
                                                          (builtin ifThenElse))
                                                         [(lam not_result_6
                                                            (force
                                                              [(force
                                                                 (builtin ifThenElse))
                                                                not_result_6
                                                                (delay
                                                                  (con bool False))
                                                                (delay
                                                                  (con bool True))]))
                                                           [(lam cc_unwrapped_4
                                                              [(builtin equalsInteger)
                                                                cc_unwrapped_4
                                                                (con integer 0)])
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
                                                                    HEAD_DATUM]]]]]]]]]]
                                                         (delay (error))
                                                         (delay
                                                           (force
                                                             [(force
                                                                (builtin ifThenElse))
                                                               [(lam x_7_int_11
                                                                  [(lam gt_result_12
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_12
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    x_7_int_11]])
                                                                 [(builtin unIData)
                                                                   [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    HEAD_REDEEMER]]]]]]
                                                               (delay (error))
                                                               (delay
                                                                 (force
                                                                   [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam boolneg_22
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    boolneg_22
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(lam fnarg_uw_14
                                                                    [(lam fnarg_uw_15
                                                                    [(lam fnarg_uw_16
                                                                    [(builtin verifyEd25519Signature)
                                                                    fnarg_uw_14
                                                                    fnarg_uw_15
                                                                    fnarg_uw_16])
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
                                                                    HEAD_REDEEMER]]]]]]]])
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
                                                                    HEAD_REDEEMER]]]]]]])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    HEAD_DATUM]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam boolneg_31
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    boolneg_31
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(lam fnarg_uw_23
                                                                    [(lam fnarg_uw_24
                                                                    [(lam fnarg_uw_25
                                                                    [(builtin verifyEd25519Signature)
                                                                    fnarg_uw_23
                                                                    fnarg_uw_24
                                                                    fnarg_uw_25])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    HEAD_REDEEMER]]]]]]]]])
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
                                                                    HEAD_REDEEMER]]]]]]])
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
                                                                    HEAD_DATUM]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam boolneg_40
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    boolneg_40
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(lam fnarg_uw_32
                                                                    [(lam fnarg_uw_33
                                                                    [(lam fnarg_uw_34
                                                                    [(builtin verifyEd25519Signature)
                                                                    fnarg_uw_32
                                                                    fnarg_uw_33
                                                                    fnarg_uw_34])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    HEAD_REDEEMER]]]]]]]]]])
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
                                                                    HEAD_REDEEMER]]]]]]])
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
                                                                    HEAD_DATUM]]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_NOW
                                                                    [(lam WS_NEW_DEADLINE
                                                                    [(lam WS_NEW_VERSION_uw_74
                                                                    [(lam WS_NEW_DIGEST_uw_76
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_261
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_261
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_OUT_COUNT
                                                                    (con integer 1)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam pair_299
                                                                    [(lam txfields_293
                                                                    [(lam tl_294
                                                                    [(lam tl_295
                                                                    [(lam ash_outs_d_263
                                                                    [(lam ash_outs_l_264
                                                                    [(lam ash_out_265
                                                                    [(lam pair_288
                                                                    [(lam ash_out_fields_266
                                                                    [(lam ash_addr_267
                                                                    [(lam ash_addr_pair_268
                                                                    [(lam ash_addr_fields_269
                                                                    [(lam ash_pc_270
                                                                    [(lam ash_pc_pair_271
                                                                    [(lam ash_pc_tag_272
                                                                    [(lam ash_is_script_275
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_275
                                                                    (delay
                                                                    [(lam ash_pc_fields_273
                                                                    [(lam ash_hash_274
                                                                    [(lam ash_hash_eq_276
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_276
                                                                    (delay
                                                                    [(lam adatum_f_320
                                                                    [(lam adatum_f_321
                                                                    [(lam adatum_f_322
                                                                    [(lam adatum_f_323
                                                                    [(lam adatum_nil_310
                                                                    [(lam adatum_l_324
                                                                    [(lam adatum_l_325
                                                                    [(lam adatum_l_326
                                                                    [(lam adatum_l_327
                                                                    [(lam adatum_l_328
                                                                    [(lam adatum_l_329
                                                                    [(lam adatum_l_330
                                                                    [(lam adatum_l_331
                                                                    [(lam adatum_exp_313
                                                                    [(lam pair_351
                                                                    [(lam txfields_345
                                                                    [(lam tl_346
                                                                    [(lam tl_347
                                                                    [(lam outputs_d_302
                                                                    [(lam outputs_l_303
                                                                    [(lam txout_304
                                                                    [(lam pair_340
                                                                    [(lam outfields_305
                                                                    [(lam tl_335
                                                                    [(lam tl_336
                                                                    [(lam outdatum_306
                                                                    [(lam dpair_307
                                                                    [(lam dfields_308
                                                                    [(lam adatum_309
                                                                    [(lam eq_314
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_314
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_309
                                                                    adatum_exp_313]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_308]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_307]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_306]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_336]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_335]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_305]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_340]])
                                                                    [(builtin unConstrData)
                                                                    txout_304]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_303]])
                                                                    [(builtin unListData)
                                                                    outputs_d_302]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_347]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_346]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_345]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_351]])
                                                                    [(builtin unConstrData)
                                                                    HEAD_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_331]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    HEAD_DATUM]]]
                                                                    adatum_l_330]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    HEAD_DATUM]]]]
                                                                    adatum_l_329]])
                                                                    [(force
                                                                    (builtin mkCons))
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
                                                                    HEAD_DATUM]]]]]
                                                                    adatum_l_328]])
                                                                    [(force
                                                                    (builtin mkCons))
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
                                                                    HEAD_DATUM]]]]]]
                                                                    adatum_l_327]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_320
                                                                    adatum_l_326]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_321
                                                                    adatum_l_325]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_322
                                                                    adatum_l_324]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_323
                                                                    adatum_nil_310]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_DEADLINE]])
                                                                    [(builtin bData)
                                                                    WS_NEW_DIGEST_uw_76]])
                                                                    [(builtin iData)
                                                                    WS_NEW_VERSION_uw_74]])
                                                                    [(builtin iData)
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_274
                                                                    HEAD_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_273]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_271]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_272
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_271]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_270]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_269]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_268]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_267]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_266]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_288]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_265]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_264]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_263]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_295]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_294]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_293]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_299]])
                                                                    [(builtin unConstrData)
                                                                    HEAD_CONTEXT]])]))
                                                                    [(lam pair_254
                                                                    [(lam txfields_248
                                                                    [(lam tl_249
                                                                    [(lam tl_250
                                                                    [(lam cto_outs_d_203
                                                                    [(lam cto_outs_l_204
                                                                    [(lam cto_walker_205
                                                                    [cto_walker_205
                                                                    cto_outs_l_204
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
                                                                    (lam cto_self_206
                                                                    (lam cto_lst_207
                                                                    (lam cto_acc_208
                                                                    [(lam cto_empty_222
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_222
                                                                    (delay
                                                                    cto_acc_208)
                                                                    (delay
                                                                    [(lam cto_head_211
                                                                    [(lam pair_243
                                                                    [(lam cto_toflds_212
                                                                    [(lam cto_addr_213
                                                                    [(lam pair_239
                                                                    [(lam cto_aflds_214
                                                                    [(lam cto_cred_215
                                                                    [(lam cto_cpair_216
                                                                    [(lam cto_ctag_217
                                                                    [(lam cto_isscr_223
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_223
                                                                    (delay
                                                                    [(lam cto_cflds_218
                                                                    [(lam cto_hash_219
                                                                    [(lam cto_hashe_224
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_224
                                                                    (delay
                                                                    [(lam cto_acc1_220
                                                                    [(lam cto_tail_221
                                                                    [cto_self_206
                                                                    cto_tail_221
                                                                    cto_acc1_220])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_207]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_208
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_221
                                                                    [cto_self_206
                                                                    cto_tail_221
                                                                    cto_acc_208])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_207]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_219
                                                                    HEAD_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_218]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_216]])
                                                                    (delay
                                                                    [(lam cto_tail_221
                                                                    [cto_self_206
                                                                    cto_tail_221
                                                                    cto_acc_208])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_207]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_217
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_216]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_215]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_214]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_239]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_213]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_212]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_243]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_211]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_207]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_207]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_203]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_250]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_249]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_248]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_254]])
                                                                    [(builtin unConstrData)
                                                                    HEAD_CONTEXT]]])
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
                                                                    HEAD_REDEEMER]]]]]]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    HEAD_REDEEMER]]]]]])
                                                                    [(builtin addInteger)
                                                                    WS_NOW
                                                                    (con integer 100)]])
                                                                    [(lam vt_ctx_pair
                                                                    [(lam vt_ctx_fields
                                                                    [(lam tl_53
                                                                    [(lam tl_54
                                                                    [(lam tl_55
                                                                    [(lam tl_56
                                                                    [(lam tl_57
                                                                    [(lam tl_58
                                                                    [(lam tl_59
                                                                    [(lam vt_vr_data
                                                                    [(lam vt_vr_pair
                                                                    [(lam vt_vr_fields
                                                                    [(lam vt_ub_tail
                                                                    [(lam vt_ub_data
                                                                    [(lam vt_ub_pair
                                                                    [(lam vt_ub_fields
                                                                    [(lam vt_ext_data
                                                                    [(lam vt_ext_pair
                                                                    [(lam vt_ext_fields
                                                                    [(lam vt_val_data
                                                                    [(builtin unIData)
                                                                    vt_val_data])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vt_ext_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vt_ext_pair]])
                                                                    [(builtin unConstrData)
                                                                    vt_ext_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vt_ub_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vt_ub_pair]])
                                                                    [(builtin unConstrData)
                                                                    vt_ub_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vt_ub_tail]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vt_vr_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vt_vr_pair]])
                                                                    [(builtin unConstrData)
                                                                    vt_vr_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_59]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_58]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_57]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_56]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_55]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_54]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_53]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vt_ctx_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vt_ctx_pair]])
                                                                    [(builtin unConstrData)
                                                                    HEAD_CONTEXT]]])]))]))]))]))]))
                                                   (delay
                                                     (force
                                                       [(force
                                                          (builtin ifThenElse))
                                                         [(lam cc_unwrapped_376
                                                            [(builtin equalsInteger)
                                                              cc_unwrapped_376
                                                              (con integer 1)])
                                                           [(builtin unIData)
                                                             [(force
                                                                (builtin headList))
                                                               [(force
                                                                  (force
                                                                    (builtin sndPair)))
                                                                 [(builtin unConstrData)
                                                                   HEAD_REDEEMER]]]]]
                                                         (delay
                                                           (force
                                                             [(force
                                                                (builtin ifThenElse))
                                                               [(lam not_result_83
                                                                  (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    not_result_83
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                 [(lam cc_unwrapped_81
                                                                    [(builtin equalsInteger)
                                                                    cc_unwrapped_81
                                                                    (con integer 1)])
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
                                                                    HEAD_DATUM]]]]]]]]]]
                                                               (delay (error))
                                                               (delay
                                                                 (force
                                                                   [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_84_int_88
                                                                    [(lam y_85_int_89
                                                                    [(lam gt_result_90
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_90
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    y_85_int_89
                                                                    x_84_int_88]])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    HEAD_DATUM]]]]]]]]]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    HEAD_REDEEMER]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam boolneg_101
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    boolneg_101
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(lam fnarg_uw_93
                                                                    [(lam fnarg_uw_94
                                                                    [(lam fnarg_uw_95
                                                                    [(builtin verifyEd25519Signature)
                                                                    fnarg_uw_93
                                                                    fnarg_uw_94
                                                                    fnarg_uw_95])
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
                                                                    HEAD_REDEEMER]]]]]]]])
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
                                                                    HEAD_REDEEMER]]]]]]])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    HEAD_DATUM]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam boolneg_110
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    boolneg_110
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(lam fnarg_uw_102
                                                                    [(lam fnarg_uw_103
                                                                    [(lam fnarg_uw_104
                                                                    [(builtin verifyEd25519Signature)
                                                                    fnarg_uw_102
                                                                    fnarg_uw_103
                                                                    fnarg_uw_104])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    HEAD_REDEEMER]]]]]]]]])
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
                                                                    HEAD_REDEEMER]]]]]]])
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
                                                                    HEAD_DATUM]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam boolneg_119
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    boolneg_119
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(lam fnarg_uw_111
                                                                    [(lam fnarg_uw_112
                                                                    [(lam fnarg_uw_113
                                                                    [(builtin verifyEd25519Signature)
                                                                    fnarg_uw_111
                                                                    fnarg_uw_112
                                                                    fnarg_uw_113])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    HEAD_REDEEMER]]]]]]]]]])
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
                                                                    HEAD_REDEEMER]]]]]]])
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
                                                                    HEAD_DATUM]]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_NOW
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_150_int_153
                                                                    [(lam lt_result_154
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lt_result_154
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    WS_NOW
                                                                    y_150_int_153]])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    HEAD_DATUM]]]]]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_NEW_VERSION_uw_156
                                                                    [(lam WS_NEW_DIGEST_uw_158
                                                                    [(lam WS_NEW_DEADLINE_uw_160
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_261
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_261
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_OUT_COUNT
                                                                    (con integer 1)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam pair_299
                                                                    [(lam txfields_293
                                                                    [(lam tl_294
                                                                    [(lam tl_295
                                                                    [(lam ash_outs_d_263
                                                                    [(lam ash_outs_l_264
                                                                    [(lam ash_out_265
                                                                    [(lam pair_288
                                                                    [(lam ash_out_fields_266
                                                                    [(lam ash_addr_267
                                                                    [(lam ash_addr_pair_268
                                                                    [(lam ash_addr_fields_269
                                                                    [(lam ash_pc_270
                                                                    [(lam ash_pc_pair_271
                                                                    [(lam ash_pc_tag_272
                                                                    [(lam ash_is_script_275
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_275
                                                                    (delay
                                                                    [(lam ash_pc_fields_273
                                                                    [(lam ash_hash_274
                                                                    [(lam ash_hash_eq_276
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_276
                                                                    (delay
                                                                    [(lam adatum_f_320
                                                                    [(lam adatum_f_321
                                                                    [(lam adatum_f_322
                                                                    [(lam adatum_f_323
                                                                    [(lam adatum_nil_310
                                                                    [(lam adatum_l_324
                                                                    [(lam adatum_l_325
                                                                    [(lam adatum_l_326
                                                                    [(lam adatum_l_327
                                                                    [(lam adatum_l_328
                                                                    [(lam adatum_l_329
                                                                    [(lam adatum_l_330
                                                                    [(lam adatum_l_331
                                                                    [(lam adatum_exp_313
                                                                    [(lam pair_351
                                                                    [(lam txfields_345
                                                                    [(lam tl_346
                                                                    [(lam tl_347
                                                                    [(lam outputs_d_302
                                                                    [(lam outputs_l_303
                                                                    [(lam txout_304
                                                                    [(lam pair_340
                                                                    [(lam outfields_305
                                                                    [(lam tl_335
                                                                    [(lam tl_336
                                                                    [(lam outdatum_306
                                                                    [(lam dpair_307
                                                                    [(lam dfields_308
                                                                    [(lam adatum_309
                                                                    [(lam eq_314
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_314
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_309
                                                                    adatum_exp_313]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_308]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_307]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_306]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_336]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_335]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_305]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_340]])
                                                                    [(builtin unConstrData)
                                                                    txout_304]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_303]])
                                                                    [(builtin unListData)
                                                                    outputs_d_302]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_347]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_346]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_345]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_351]])
                                                                    [(builtin unConstrData)
                                                                    HEAD_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_331]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    HEAD_DATUM]]]
                                                                    adatum_l_330]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    HEAD_DATUM]]]]
                                                                    adatum_l_329]])
                                                                    [(force
                                                                    (builtin mkCons))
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
                                                                    HEAD_DATUM]]]]]
                                                                    adatum_l_328]])
                                                                    [(force
                                                                    (builtin mkCons))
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
                                                                    HEAD_DATUM]]]]]]
                                                                    adatum_l_327]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_320
                                                                    adatum_l_326]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_321
                                                                    adatum_l_325]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_322
                                                                    adatum_l_324]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_323
                                                                    adatum_nil_310]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_DEADLINE_uw_160]])
                                                                    [(builtin bData)
                                                                    WS_NEW_DIGEST_uw_158]])
                                                                    [(builtin iData)
                                                                    WS_NEW_VERSION_uw_156]])
                                                                    [(builtin iData)
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_274
                                                                    HEAD_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_273]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_271]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_272
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_271]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_270]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_269]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_268]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_267]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_266]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_288]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_265]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_264]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_263]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_295]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_294]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_293]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_299]])
                                                                    [(builtin unConstrData)
                                                                    HEAD_CONTEXT]])]))
                                                                    [(lam pair_254
                                                                    [(lam txfields_248
                                                                    [(lam tl_249
                                                                    [(lam tl_250
                                                                    [(lam cto_outs_d_203
                                                                    [(lam cto_outs_l_204
                                                                    [(lam cto_walker_205
                                                                    [cto_walker_205
                                                                    cto_outs_l_204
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
                                                                    (lam cto_self_206
                                                                    (lam cto_lst_207
                                                                    (lam cto_acc_208
                                                                    [(lam cto_empty_222
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_222
                                                                    (delay
                                                                    cto_acc_208)
                                                                    (delay
                                                                    [(lam cto_head_211
                                                                    [(lam pair_243
                                                                    [(lam cto_toflds_212
                                                                    [(lam cto_addr_213
                                                                    [(lam pair_239
                                                                    [(lam cto_aflds_214
                                                                    [(lam cto_cred_215
                                                                    [(lam cto_cpair_216
                                                                    [(lam cto_ctag_217
                                                                    [(lam cto_isscr_223
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_223
                                                                    (delay
                                                                    [(lam cto_cflds_218
                                                                    [(lam cto_hash_219
                                                                    [(lam cto_hashe_224
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_224
                                                                    (delay
                                                                    [(lam cto_acc1_220
                                                                    [(lam cto_tail_221
                                                                    [cto_self_206
                                                                    cto_tail_221
                                                                    cto_acc1_220])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_207]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_208
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_221
                                                                    [cto_self_206
                                                                    cto_tail_221
                                                                    cto_acc_208])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_207]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_219
                                                                    HEAD_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_218]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_216]])
                                                                    (delay
                                                                    [(lam cto_tail_221
                                                                    [cto_self_206
                                                                    cto_tail_221
                                                                    cto_acc_208])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_207]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_217
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_216]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_215]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_214]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_239]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_213]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_212]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_243]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_211]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_207]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_207]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_203]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_250]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_249]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_248]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_254]])
                                                                    [(builtin unConstrData)
                                                                    HEAD_CONTEXT]]])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    HEAD_DATUM]]]]]]]]]]]])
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
                                                                    HEAD_REDEEMER]]]]]]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    HEAD_REDEEMER]]]]]])]))
                                                                    [(lam vt_ctx_pair
                                                                    [(lam vt_ctx_fields
                                                                    [(lam tl_132
                                                                    [(lam tl_133
                                                                    [(lam tl_134
                                                                    [(lam tl_135
                                                                    [(lam tl_136
                                                                    [(lam tl_137
                                                                    [(lam tl_138
                                                                    [(lam vt_vr_data
                                                                    [(lam vt_vr_pair
                                                                    [(lam vt_vr_fields
                                                                    [(lam vt_ub_tail
                                                                    [(lam vt_ub_data
                                                                    [(lam vt_ub_pair
                                                                    [(lam vt_ub_fields
                                                                    [(lam vt_ext_data
                                                                    [(lam vt_ext_pair
                                                                    [(lam vt_ext_fields
                                                                    [(lam vt_val_data
                                                                    [(builtin unIData)
                                                                    vt_val_data])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vt_ext_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vt_ext_pair]])
                                                                    [(builtin unConstrData)
                                                                    vt_ext_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vt_ub_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vt_ub_pair]])
                                                                    [(builtin unConstrData)
                                                                    vt_ub_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vt_ub_tail]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vt_vr_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vt_vr_pair]])
                                                                    [(builtin unConstrData)
                                                                    vt_vr_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_138]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_137]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_136]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_135]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_134]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_133]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_132]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vt_ctx_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vt_ctx_pair]])
                                                                    [(builtin unConstrData)
                                                                    HEAD_CONTEXT]]])]))]))]))]))]))
                                                         (delay
                                                           (force
                                                             [(force
                                                                (builtin ifThenElse))
                                                               [(lam cc_unwrapped_371
                                                                  [(builtin equalsInteger)
                                                                    cc_unwrapped_371
                                                                    (con integer 2)])
                                                                 [(builtin unIData)
                                                                   [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    HEAD_REDEEMER]]]]]
                                                               (delay
                                                                 (force
                                                                   [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam not_result_167
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    not_result_167
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(lam cc_unwrapped_165
                                                                    [(builtin equalsInteger)
                                                                    cc_unwrapped_165
                                                                    (con integer 1)])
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
                                                                    HEAD_DATUM]]]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_NOW
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_197_int_200
                                                                    [(lam gt_result_201
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_201
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    y_197_int_200
                                                                    WS_NOW]])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    HEAD_DATUM]]]]]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam vf_ctx_pair
                                                                    [(lam vf_ctx_fields
                                                                    [(lam tl_179
                                                                    [(lam tl_180
                                                                    [(lam tl_181
                                                                    [(lam tl_182
                                                                    [(lam tl_183
                                                                    [(lam tl_184
                                                                    [(lam tl_185
                                                                    [(lam vf_vr_data
                                                                    [(lam vf_vr_pair
                                                                    [(lam vf_vr_fields
                                                                    [(lam vf_lb_data
                                                                    [(lam vf_lb_pair
                                                                    [(lam vf_lb_fields
                                                                    [(lam vf_ext_data
                                                                    [(lam vf_ext_pair
                                                                    [(lam vf_ext_fields
                                                                    [(lam vf_val_data
                                                                    [(builtin unIData)
                                                                    vf_val_data])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vf_ext_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vf_ext_pair]])
                                                                    [(builtin unConstrData)
                                                                    vf_ext_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vf_lb_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vf_lb_pair]])
                                                                    [(builtin unConstrData)
                                                                    vf_lb_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vf_vr_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vf_vr_pair]])
                                                                    [(builtin unConstrData)
                                                                    vf_vr_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_185]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_184]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_183]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_182]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_181]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_180]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_179]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vf_ctx_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vf_ctx_pair]])
                                                                    [(builtin unConstrData)
                                                                    HEAD_CONTEXT]]])]))
                                                               (delay (error))]))]))]))
                                              [(builtin bData)
                                                (con bytestring #abababababababababababababababababababababcafeeeeeeeeeee)]])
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
                [(force (builtin headList)) v3_ctx_tail1]])
             [(force (builtin tailList)) v3_ctx_fields]])
          [(force (builtin headList)) v3_ctx_fields]])
       [(force (force (builtin sndPair))) v3_ctx_pair]])
    [(builtin unConstrData) ctx]]))