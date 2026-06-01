(program 1.1.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam BRIDGE_CONTEXT
           [(lam v3_ctx_tail1
              [(lam BRIDGE_REDEEMER
                 [(lam v3_ctx_tail2
                    [(lam v3_scriptInfo
                       [(lam v3_si_pair
                          [(lam v3_si_fields
                             [(lam v3_si_tail
                                [(lam v3_maybeDatum
                                   [(lam v3_md_pair
                                      [(lam v3_md_fields
                                         [(lam BRIDGE_DATUM
                                            [(lam BRIDGE_SCRIPT
                                               (force
                                                 [(force (builtin ifThenElse))
                                                   [(lam cc_unwrapped_143
                                                      [(builtin equalsInteger)
                                                        cc_unwrapped_143
                                                        (con integer 0)])
                                                     [(builtin unIData)
                                                       [(force
                                                          (builtin headList))
                                                         [(force
                                                            (force
                                                              (builtin sndPair)))
                                                           [(builtin unConstrData)
                                                             BRIDGE_REDEEMER]]]]]
                                                   (delay
                                                     (force
                                                       [(force
                                                          (builtin ifThenElse))
                                                         [(lam x_1_int_5
                                                            [(builtin equalsInteger)
                                                              x_1_int_5
                                                              (con integer 1)])
                                                           [(builtin unIData)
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
                                                                    BRIDGE_REDEEMER]]]]]]]
                                                         (delay
                                                           (force
                                                             [(force
                                                                (builtin ifThenElse))
                                                               [(lam boolneg_15
                                                                  (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    boolneg_15
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                 [(lam fnarg_uw_7
                                                                    [(lam fnarg_uw_8
                                                                    [(lam fnarg_uw_9
                                                                    [(builtin verifyEd25519Signature)
                                                                    fnarg_uw_7
                                                                    fnarg_uw_8
                                                                    fnarg_uw_9])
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
                                                                    BRIDGE_REDEEMER]]]]]]]])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_REDEEMER]]]]]])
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
                                                                    BRIDGE_DATUM]]]]]]]]
                                                               (delay (error))
                                                               (delay
                                                                 [(lam add_result_17
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_18_int_22
                                                                    [(builtin equalsInteger)
                                                                    x_18_int_22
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
                                                                    BRIDGE_REDEEMER]]]]]]]]]
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam boolneg_32
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    boolneg_32
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(lam fnarg_uw_24
                                                                    [(lam fnarg_uw_25
                                                                    [(lam fnarg_uw_26
                                                                    [(builtin verifyEd25519Signature)
                                                                    fnarg_uw_24
                                                                    fnarg_uw_25
                                                                    fnarg_uw_26])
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
                                                                    BRIDGE_REDEEMER]]]]]]]]]])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_REDEEMER]]]]]])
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
                                                                    BRIDGE_DATUM]]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam add_result_34
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_35_int_39
                                                                    [(builtin equalsInteger)
                                                                    x_35_int_39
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_REDEEMER]]]]]]]]]]]
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam boolneg_49
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    boolneg_49
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(lam fnarg_uw_41
                                                                    [(lam fnarg_uw_42
                                                                    [(lam fnarg_uw_43
                                                                    [(builtin verifyEd25519Signature)
                                                                    fnarg_uw_41
                                                                    fnarg_uw_42
                                                                    fnarg_uw_43])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_REDEEMER]]]]]]]]]]]])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_REDEEMER]]]]]])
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
                                                                    BRIDGE_DATUM]]]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam add_result_51
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_53_int_56
                                                                    [(builtin lessThanInteger)
                                                                    add_result_51
                                                                    y_53_int_56])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_DATUM]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_EXPECTED_THRESH_uw_58
                                                                    [(lam WS_EXPECTED_PK_0_uw_60
                                                                    [(lam WS_EXPECTED_PK_1_uw_62
                                                                    [(lam WS_EXPECTED_PK_2_uw_64
                                                                    [(lam WS_EXPECTED_DIGEST
                                                                    [(lam WS_NEW_NONCE
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_203
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_203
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
                                                                    [(lam pair_241
                                                                    [(lam txfields_235
                                                                    [(lam tl_236
                                                                    [(lam tl_237
                                                                    [(lam ash_outs_d_205
                                                                    [(lam ash_outs_l_206
                                                                    [(lam ash_out_207
                                                                    [(lam pair_230
                                                                    [(lam ash_out_fields_208
                                                                    [(lam ash_addr_209
                                                                    [(lam ash_addr_pair_210
                                                                    [(lam ash_addr_fields_211
                                                                    [(lam ash_pc_212
                                                                    [(lam ash_pc_pair_213
                                                                    [(lam ash_pc_tag_214
                                                                    [(lam ash_is_script_217
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_217
                                                                    (delay
                                                                    [(lam ash_pc_fields_215
                                                                    [(lam ash_hash_216
                                                                    [(lam ash_hash_eq_218
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_218
                                                                    (delay
                                                                    [(lam adatum_f_259
                                                                    [(lam adatum_f_260
                                                                    [(lam adatum_f_261
                                                                    [(lam adatum_f_262
                                                                    [(lam adatum_f_263
                                                                    [(lam adatum_f_264
                                                                    [(lam adatum_nil_252
                                                                    [(lam adatum_l_265
                                                                    [(lam adatum_l_266
                                                                    [(lam adatum_l_267
                                                                    [(lam adatum_l_268
                                                                    [(lam adatum_l_269
                                                                    [(lam adatum_l_270
                                                                    [(lam adatum_l_271
                                                                    [(lam adatum_exp_255
                                                                    [(lam pair_291
                                                                    [(lam txfields_285
                                                                    [(lam tl_286
                                                                    [(lam tl_287
                                                                    [(lam outputs_d_244
                                                                    [(lam outputs_l_245
                                                                    [(lam txout_246
                                                                    [(lam pair_280
                                                                    [(lam outfields_247
                                                                    [(lam tl_275
                                                                    [(lam tl_276
                                                                    [(lam outdatum_248
                                                                    [(lam dpair_249
                                                                    [(lam dfields_250
                                                                    [(lam adatum_251
                                                                    [(lam eq_256
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_256
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_251
                                                                    adatum_exp_255]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_250]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_249]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_248]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_276]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_275]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_247]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_280]])
                                                                    [(builtin unConstrData)
                                                                    txout_246]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_245]])
                                                                    [(builtin unListData)
                                                                    outputs_d_244]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_287]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_286]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_285]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_291]])
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_271]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_DATUM]]]
                                                                    adatum_l_270]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_259
                                                                    adatum_l_269]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_260
                                                                    adatum_l_268]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_261
                                                                    adatum_l_267]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_262
                                                                    adatum_l_266]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_263
                                                                    adatum_l_265]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_264
                                                                    adatum_nil_252]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_NONCE]])
                                                                    [(builtin bData)
                                                                    WS_EXPECTED_DIGEST]])
                                                                    [(builtin bData)
                                                                    WS_EXPECTED_PK_2_uw_64]])
                                                                    [(builtin bData)
                                                                    WS_EXPECTED_PK_1_uw_62]])
                                                                    [(builtin bData)
                                                                    WS_EXPECTED_PK_0_uw_60]])
                                                                    [(builtin iData)
                                                                    WS_EXPECTED_THRESH_uw_58]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_216
                                                                    BRIDGE_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_215]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_213]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_214
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_213]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_212]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_211]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_210]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_209]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_208]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_230]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_207]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_206]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_205]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_237]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_236]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_235]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_241]])
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_CONTEXT]])]))
                                                                    [(lam pair_196
                                                                    [(lam txfields_190
                                                                    [(lam tl_191
                                                                    [(lam tl_192
                                                                    [(lam cto_outs_d_145
                                                                    [(lam cto_outs_l_146
                                                                    [(lam cto_walker_147
                                                                    [cto_walker_147
                                                                    cto_outs_l_146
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
                                                                    (lam cto_self_148
                                                                    (lam cto_lst_149
                                                                    (lam cto_acc_150
                                                                    [(lam cto_empty_164
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_164
                                                                    (delay
                                                                    cto_acc_150)
                                                                    (delay
                                                                    [(lam cto_head_153
                                                                    [(lam pair_185
                                                                    [(lam cto_toflds_154
                                                                    [(lam cto_addr_155
                                                                    [(lam pair_181
                                                                    [(lam cto_aflds_156
                                                                    [(lam cto_cred_157
                                                                    [(lam cto_cpair_158
                                                                    [(lam cto_ctag_159
                                                                    [(lam cto_isscr_165
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_165
                                                                    (delay
                                                                    [(lam cto_cflds_160
                                                                    [(lam cto_hash_161
                                                                    [(lam cto_hashe_166
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_166
                                                                    (delay
                                                                    [(lam cto_acc1_162
                                                                    [(lam cto_tail_163
                                                                    [cto_self_148
                                                                    cto_tail_163
                                                                    cto_acc1_162])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_149]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_150
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_163
                                                                    [cto_self_148
                                                                    cto_tail_163
                                                                    cto_acc_150])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_149]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_161
                                                                    BRIDGE_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_160]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_158]])
                                                                    (delay
                                                                    [(lam cto_tail_163
                                                                    [cto_self_148
                                                                    cto_tail_163
                                                                    cto_acc_150])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_149]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_159
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_158]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_157]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_156]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_181]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_155]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_154]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_185]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_153]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_149]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_149]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_145]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_192]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_191]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_190]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_196]])
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_CONTEXT]]])
                                                                    [(lam x_71_int_74
                                                                    [(builtin addInteger)
                                                                    x_71_int_74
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_DATUM]]]]]]]]]]]])
                                                                    [(lam fnarg_uw_66
                                                                    [(builtin sha2_256)
                                                                    fnarg_uw_66])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_REDEEMER]]]]]]])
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
                                                                    BRIDGE_DATUM]]]]]]]]])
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
                                                                    BRIDGE_DATUM]]]]]]]])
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
                                                                    BRIDGE_DATUM]]]]]]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_DATUM]]]]]])]))
                                                                    [(builtin addInteger)
                                                                    add_result_34
                                                                    (con integer 1)]])]))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_53_int_56
                                                                    [(builtin lessThanInteger)
                                                                    add_result_34
                                                                    y_53_int_56])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_DATUM]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_EXPECTED_THRESH_uw_58
                                                                    [(lam WS_EXPECTED_PK_0_uw_60
                                                                    [(lam WS_EXPECTED_PK_1_uw_62
                                                                    [(lam WS_EXPECTED_PK_2_uw_64
                                                                    [(lam WS_EXPECTED_DIGEST
                                                                    [(lam WS_NEW_NONCE
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_203
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_203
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
                                                                    [(lam pair_241
                                                                    [(lam txfields_235
                                                                    [(lam tl_236
                                                                    [(lam tl_237
                                                                    [(lam ash_outs_d_205
                                                                    [(lam ash_outs_l_206
                                                                    [(lam ash_out_207
                                                                    [(lam pair_230
                                                                    [(lam ash_out_fields_208
                                                                    [(lam ash_addr_209
                                                                    [(lam ash_addr_pair_210
                                                                    [(lam ash_addr_fields_211
                                                                    [(lam ash_pc_212
                                                                    [(lam ash_pc_pair_213
                                                                    [(lam ash_pc_tag_214
                                                                    [(lam ash_is_script_217
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_217
                                                                    (delay
                                                                    [(lam ash_pc_fields_215
                                                                    [(lam ash_hash_216
                                                                    [(lam ash_hash_eq_218
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_218
                                                                    (delay
                                                                    [(lam adatum_f_259
                                                                    [(lam adatum_f_260
                                                                    [(lam adatum_f_261
                                                                    [(lam adatum_f_262
                                                                    [(lam adatum_f_263
                                                                    [(lam adatum_f_264
                                                                    [(lam adatum_nil_252
                                                                    [(lam adatum_l_265
                                                                    [(lam adatum_l_266
                                                                    [(lam adatum_l_267
                                                                    [(lam adatum_l_268
                                                                    [(lam adatum_l_269
                                                                    [(lam adatum_l_270
                                                                    [(lam adatum_l_271
                                                                    [(lam adatum_exp_255
                                                                    [(lam pair_291
                                                                    [(lam txfields_285
                                                                    [(lam tl_286
                                                                    [(lam tl_287
                                                                    [(lam outputs_d_244
                                                                    [(lam outputs_l_245
                                                                    [(lam txout_246
                                                                    [(lam pair_280
                                                                    [(lam outfields_247
                                                                    [(lam tl_275
                                                                    [(lam tl_276
                                                                    [(lam outdatum_248
                                                                    [(lam dpair_249
                                                                    [(lam dfields_250
                                                                    [(lam adatum_251
                                                                    [(lam eq_256
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_256
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_251
                                                                    adatum_exp_255]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_250]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_249]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_248]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_276]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_275]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_247]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_280]])
                                                                    [(builtin unConstrData)
                                                                    txout_246]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_245]])
                                                                    [(builtin unListData)
                                                                    outputs_d_244]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_287]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_286]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_285]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_291]])
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_271]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_DATUM]]]
                                                                    adatum_l_270]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_259
                                                                    adatum_l_269]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_260
                                                                    adatum_l_268]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_261
                                                                    adatum_l_267]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_262
                                                                    adatum_l_266]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_263
                                                                    adatum_l_265]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_264
                                                                    adatum_nil_252]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_NONCE]])
                                                                    [(builtin bData)
                                                                    WS_EXPECTED_DIGEST]])
                                                                    [(builtin bData)
                                                                    WS_EXPECTED_PK_2_uw_64]])
                                                                    [(builtin bData)
                                                                    WS_EXPECTED_PK_1_uw_62]])
                                                                    [(builtin bData)
                                                                    WS_EXPECTED_PK_0_uw_60]])
                                                                    [(builtin iData)
                                                                    WS_EXPECTED_THRESH_uw_58]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_216
                                                                    BRIDGE_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_215]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_213]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_214
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_213]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_212]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_211]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_210]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_209]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_208]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_230]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_207]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_206]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_205]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_237]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_236]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_235]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_241]])
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_CONTEXT]])]))
                                                                    [(lam pair_196
                                                                    [(lam txfields_190
                                                                    [(lam tl_191
                                                                    [(lam tl_192
                                                                    [(lam cto_outs_d_145
                                                                    [(lam cto_outs_l_146
                                                                    [(lam cto_walker_147
                                                                    [cto_walker_147
                                                                    cto_outs_l_146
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
                                                                    (lam cto_self_148
                                                                    (lam cto_lst_149
                                                                    (lam cto_acc_150
                                                                    [(lam cto_empty_164
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_164
                                                                    (delay
                                                                    cto_acc_150)
                                                                    (delay
                                                                    [(lam cto_head_153
                                                                    [(lam pair_185
                                                                    [(lam cto_toflds_154
                                                                    [(lam cto_addr_155
                                                                    [(lam pair_181
                                                                    [(lam cto_aflds_156
                                                                    [(lam cto_cred_157
                                                                    [(lam cto_cpair_158
                                                                    [(lam cto_ctag_159
                                                                    [(lam cto_isscr_165
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_165
                                                                    (delay
                                                                    [(lam cto_cflds_160
                                                                    [(lam cto_hash_161
                                                                    [(lam cto_hashe_166
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_166
                                                                    (delay
                                                                    [(lam cto_acc1_162
                                                                    [(lam cto_tail_163
                                                                    [cto_self_148
                                                                    cto_tail_163
                                                                    cto_acc1_162])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_149]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_150
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_163
                                                                    [cto_self_148
                                                                    cto_tail_163
                                                                    cto_acc_150])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_149]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_161
                                                                    BRIDGE_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_160]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_158]])
                                                                    (delay
                                                                    [(lam cto_tail_163
                                                                    [cto_self_148
                                                                    cto_tail_163
                                                                    cto_acc_150])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_149]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_159
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_158]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_157]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_156]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_181]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_155]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_154]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_185]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_153]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_149]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_149]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_145]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_192]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_191]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_190]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_196]])
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_CONTEXT]]])
                                                                    [(lam x_71_int_74
                                                                    [(builtin addInteger)
                                                                    x_71_int_74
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_DATUM]]]]]]]]]]]])
                                                                    [(lam fnarg_uw_66
                                                                    [(builtin sha2_256)
                                                                    fnarg_uw_66])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_REDEEMER]]]]]]])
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
                                                                    BRIDGE_DATUM]]]]]]]]])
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
                                                                    BRIDGE_DATUM]]]]]]]])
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
                                                                    BRIDGE_DATUM]]]]]]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_DATUM]]]]]])]))]))
                                                                    [(builtin addInteger)
                                                                    add_result_17
                                                                    (con integer 1)]])]))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_35_int_39
                                                                    [(builtin equalsInteger)
                                                                    x_35_int_39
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_REDEEMER]]]]]]]]]]]
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam boolneg_49
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    boolneg_49
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(lam fnarg_uw_41
                                                                    [(lam fnarg_uw_42
                                                                    [(lam fnarg_uw_43
                                                                    [(builtin verifyEd25519Signature)
                                                                    fnarg_uw_41
                                                                    fnarg_uw_42
                                                                    fnarg_uw_43])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_REDEEMER]]]]]]]]]]]])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_REDEEMER]]]]]])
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
                                                                    BRIDGE_DATUM]]]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam add_result_51
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_53_int_56
                                                                    [(builtin lessThanInteger)
                                                                    add_result_51
                                                                    y_53_int_56])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_DATUM]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_EXPECTED_THRESH_uw_58
                                                                    [(lam WS_EXPECTED_PK_0_uw_60
                                                                    [(lam WS_EXPECTED_PK_1_uw_62
                                                                    [(lam WS_EXPECTED_PK_2_uw_64
                                                                    [(lam WS_EXPECTED_DIGEST
                                                                    [(lam WS_NEW_NONCE
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_203
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_203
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
                                                                    [(lam pair_241
                                                                    [(lam txfields_235
                                                                    [(lam tl_236
                                                                    [(lam tl_237
                                                                    [(lam ash_outs_d_205
                                                                    [(lam ash_outs_l_206
                                                                    [(lam ash_out_207
                                                                    [(lam pair_230
                                                                    [(lam ash_out_fields_208
                                                                    [(lam ash_addr_209
                                                                    [(lam ash_addr_pair_210
                                                                    [(lam ash_addr_fields_211
                                                                    [(lam ash_pc_212
                                                                    [(lam ash_pc_pair_213
                                                                    [(lam ash_pc_tag_214
                                                                    [(lam ash_is_script_217
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_217
                                                                    (delay
                                                                    [(lam ash_pc_fields_215
                                                                    [(lam ash_hash_216
                                                                    [(lam ash_hash_eq_218
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_218
                                                                    (delay
                                                                    [(lam adatum_f_259
                                                                    [(lam adatum_f_260
                                                                    [(lam adatum_f_261
                                                                    [(lam adatum_f_262
                                                                    [(lam adatum_f_263
                                                                    [(lam adatum_f_264
                                                                    [(lam adatum_nil_252
                                                                    [(lam adatum_l_265
                                                                    [(lam adatum_l_266
                                                                    [(lam adatum_l_267
                                                                    [(lam adatum_l_268
                                                                    [(lam adatum_l_269
                                                                    [(lam adatum_l_270
                                                                    [(lam adatum_l_271
                                                                    [(lam adatum_exp_255
                                                                    [(lam pair_291
                                                                    [(lam txfields_285
                                                                    [(lam tl_286
                                                                    [(lam tl_287
                                                                    [(lam outputs_d_244
                                                                    [(lam outputs_l_245
                                                                    [(lam txout_246
                                                                    [(lam pair_280
                                                                    [(lam outfields_247
                                                                    [(lam tl_275
                                                                    [(lam tl_276
                                                                    [(lam outdatum_248
                                                                    [(lam dpair_249
                                                                    [(lam dfields_250
                                                                    [(lam adatum_251
                                                                    [(lam eq_256
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_256
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_251
                                                                    adatum_exp_255]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_250]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_249]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_248]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_276]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_275]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_247]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_280]])
                                                                    [(builtin unConstrData)
                                                                    txout_246]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_245]])
                                                                    [(builtin unListData)
                                                                    outputs_d_244]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_287]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_286]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_285]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_291]])
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_271]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_DATUM]]]
                                                                    adatum_l_270]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_259
                                                                    adatum_l_269]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_260
                                                                    adatum_l_268]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_261
                                                                    adatum_l_267]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_262
                                                                    adatum_l_266]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_263
                                                                    adatum_l_265]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_264
                                                                    adatum_nil_252]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_NONCE]])
                                                                    [(builtin bData)
                                                                    WS_EXPECTED_DIGEST]])
                                                                    [(builtin bData)
                                                                    WS_EXPECTED_PK_2_uw_64]])
                                                                    [(builtin bData)
                                                                    WS_EXPECTED_PK_1_uw_62]])
                                                                    [(builtin bData)
                                                                    WS_EXPECTED_PK_0_uw_60]])
                                                                    [(builtin iData)
                                                                    WS_EXPECTED_THRESH_uw_58]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_216
                                                                    BRIDGE_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_215]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_213]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_214
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_213]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_212]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_211]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_210]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_209]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_208]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_230]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_207]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_206]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_205]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_237]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_236]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_235]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_241]])
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_CONTEXT]])]))
                                                                    [(lam pair_196
                                                                    [(lam txfields_190
                                                                    [(lam tl_191
                                                                    [(lam tl_192
                                                                    [(lam cto_outs_d_145
                                                                    [(lam cto_outs_l_146
                                                                    [(lam cto_walker_147
                                                                    [cto_walker_147
                                                                    cto_outs_l_146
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
                                                                    (lam cto_self_148
                                                                    (lam cto_lst_149
                                                                    (lam cto_acc_150
                                                                    [(lam cto_empty_164
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_164
                                                                    (delay
                                                                    cto_acc_150)
                                                                    (delay
                                                                    [(lam cto_head_153
                                                                    [(lam pair_185
                                                                    [(lam cto_toflds_154
                                                                    [(lam cto_addr_155
                                                                    [(lam pair_181
                                                                    [(lam cto_aflds_156
                                                                    [(lam cto_cred_157
                                                                    [(lam cto_cpair_158
                                                                    [(lam cto_ctag_159
                                                                    [(lam cto_isscr_165
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_165
                                                                    (delay
                                                                    [(lam cto_cflds_160
                                                                    [(lam cto_hash_161
                                                                    [(lam cto_hashe_166
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_166
                                                                    (delay
                                                                    [(lam cto_acc1_162
                                                                    [(lam cto_tail_163
                                                                    [cto_self_148
                                                                    cto_tail_163
                                                                    cto_acc1_162])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_149]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_150
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_163
                                                                    [cto_self_148
                                                                    cto_tail_163
                                                                    cto_acc_150])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_149]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_161
                                                                    BRIDGE_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_160]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_158]])
                                                                    (delay
                                                                    [(lam cto_tail_163
                                                                    [cto_self_148
                                                                    cto_tail_163
                                                                    cto_acc_150])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_149]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_159
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_158]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_157]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_156]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_181]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_155]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_154]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_185]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_153]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_149]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_149]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_145]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_192]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_191]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_190]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_196]])
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_CONTEXT]]])
                                                                    [(lam x_71_int_74
                                                                    [(builtin addInteger)
                                                                    x_71_int_74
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_DATUM]]]]]]]]]]]])
                                                                    [(lam fnarg_uw_66
                                                                    [(builtin sha2_256)
                                                                    fnarg_uw_66])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_REDEEMER]]]]]]])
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
                                                                    BRIDGE_DATUM]]]]]]]]])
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
                                                                    BRIDGE_DATUM]]]]]]]])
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
                                                                    BRIDGE_DATUM]]]]]]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_DATUM]]]]]])]))
                                                                    [(builtin addInteger)
                                                                    add_result_17
                                                                    (con integer 1)]])]))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_53_int_56
                                                                    [(builtin lessThanInteger)
                                                                    add_result_17
                                                                    y_53_int_56])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_DATUM]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_EXPECTED_THRESH_uw_58
                                                                    [(lam WS_EXPECTED_PK_0_uw_60
                                                                    [(lam WS_EXPECTED_PK_1_uw_62
                                                                    [(lam WS_EXPECTED_PK_2_uw_64
                                                                    [(lam WS_EXPECTED_DIGEST
                                                                    [(lam WS_NEW_NONCE
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_203
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_203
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
                                                                    [(lam pair_241
                                                                    [(lam txfields_235
                                                                    [(lam tl_236
                                                                    [(lam tl_237
                                                                    [(lam ash_outs_d_205
                                                                    [(lam ash_outs_l_206
                                                                    [(lam ash_out_207
                                                                    [(lam pair_230
                                                                    [(lam ash_out_fields_208
                                                                    [(lam ash_addr_209
                                                                    [(lam ash_addr_pair_210
                                                                    [(lam ash_addr_fields_211
                                                                    [(lam ash_pc_212
                                                                    [(lam ash_pc_pair_213
                                                                    [(lam ash_pc_tag_214
                                                                    [(lam ash_is_script_217
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_217
                                                                    (delay
                                                                    [(lam ash_pc_fields_215
                                                                    [(lam ash_hash_216
                                                                    [(lam ash_hash_eq_218
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_218
                                                                    (delay
                                                                    [(lam adatum_f_259
                                                                    [(lam adatum_f_260
                                                                    [(lam adatum_f_261
                                                                    [(lam adatum_f_262
                                                                    [(lam adatum_f_263
                                                                    [(lam adatum_f_264
                                                                    [(lam adatum_nil_252
                                                                    [(lam adatum_l_265
                                                                    [(lam adatum_l_266
                                                                    [(lam adatum_l_267
                                                                    [(lam adatum_l_268
                                                                    [(lam adatum_l_269
                                                                    [(lam adatum_l_270
                                                                    [(lam adatum_l_271
                                                                    [(lam adatum_exp_255
                                                                    [(lam pair_291
                                                                    [(lam txfields_285
                                                                    [(lam tl_286
                                                                    [(lam tl_287
                                                                    [(lam outputs_d_244
                                                                    [(lam outputs_l_245
                                                                    [(lam txout_246
                                                                    [(lam pair_280
                                                                    [(lam outfields_247
                                                                    [(lam tl_275
                                                                    [(lam tl_276
                                                                    [(lam outdatum_248
                                                                    [(lam dpair_249
                                                                    [(lam dfields_250
                                                                    [(lam adatum_251
                                                                    [(lam eq_256
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_256
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_251
                                                                    adatum_exp_255]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_250]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_249]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_248]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_276]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_275]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_247]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_280]])
                                                                    [(builtin unConstrData)
                                                                    txout_246]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_245]])
                                                                    [(builtin unListData)
                                                                    outputs_d_244]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_287]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_286]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_285]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_291]])
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_271]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_DATUM]]]
                                                                    adatum_l_270]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_259
                                                                    adatum_l_269]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_260
                                                                    adatum_l_268]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_261
                                                                    adatum_l_267]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_262
                                                                    adatum_l_266]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_263
                                                                    adatum_l_265]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_264
                                                                    adatum_nil_252]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_NONCE]])
                                                                    [(builtin bData)
                                                                    WS_EXPECTED_DIGEST]])
                                                                    [(builtin bData)
                                                                    WS_EXPECTED_PK_2_uw_64]])
                                                                    [(builtin bData)
                                                                    WS_EXPECTED_PK_1_uw_62]])
                                                                    [(builtin bData)
                                                                    WS_EXPECTED_PK_0_uw_60]])
                                                                    [(builtin iData)
                                                                    WS_EXPECTED_THRESH_uw_58]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_216
                                                                    BRIDGE_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_215]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_213]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_214
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_213]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_212]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_211]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_210]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_209]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_208]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_230]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_207]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_206]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_205]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_237]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_236]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_235]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_241]])
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_CONTEXT]])]))
                                                                    [(lam pair_196
                                                                    [(lam txfields_190
                                                                    [(lam tl_191
                                                                    [(lam tl_192
                                                                    [(lam cto_outs_d_145
                                                                    [(lam cto_outs_l_146
                                                                    [(lam cto_walker_147
                                                                    [cto_walker_147
                                                                    cto_outs_l_146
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
                                                                    (lam cto_self_148
                                                                    (lam cto_lst_149
                                                                    (lam cto_acc_150
                                                                    [(lam cto_empty_164
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_164
                                                                    (delay
                                                                    cto_acc_150)
                                                                    (delay
                                                                    [(lam cto_head_153
                                                                    [(lam pair_185
                                                                    [(lam cto_toflds_154
                                                                    [(lam cto_addr_155
                                                                    [(lam pair_181
                                                                    [(lam cto_aflds_156
                                                                    [(lam cto_cred_157
                                                                    [(lam cto_cpair_158
                                                                    [(lam cto_ctag_159
                                                                    [(lam cto_isscr_165
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_165
                                                                    (delay
                                                                    [(lam cto_cflds_160
                                                                    [(lam cto_hash_161
                                                                    [(lam cto_hashe_166
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_166
                                                                    (delay
                                                                    [(lam cto_acc1_162
                                                                    [(lam cto_tail_163
                                                                    [cto_self_148
                                                                    cto_tail_163
                                                                    cto_acc1_162])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_149]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_150
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_163
                                                                    [cto_self_148
                                                                    cto_tail_163
                                                                    cto_acc_150])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_149]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_161
                                                                    BRIDGE_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_160]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_158]])
                                                                    (delay
                                                                    [(lam cto_tail_163
                                                                    [cto_self_148
                                                                    cto_tail_163
                                                                    cto_acc_150])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_149]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_159
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_158]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_157]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_156]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_181]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_155]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_154]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_185]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_153]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_149]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_149]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_145]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_192]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_191]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_190]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_196]])
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_CONTEXT]]])
                                                                    [(lam x_71_int_74
                                                                    [(builtin addInteger)
                                                                    x_71_int_74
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_DATUM]]]]]]]]]]]])
                                                                    [(lam fnarg_uw_66
                                                                    [(builtin sha2_256)
                                                                    fnarg_uw_66])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_REDEEMER]]]]]]])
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
                                                                    BRIDGE_DATUM]]]]]]]]])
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
                                                                    BRIDGE_DATUM]]]]]]]])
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
                                                                    BRIDGE_DATUM]]]]]]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_DATUM]]]]]])]))]))]))
                                                                   [(builtin addInteger)
                                                                    (con integer 0)
                                                                    (con integer 1)]])]))
                                                         (delay
                                                           (force
                                                             [(force
                                                                (builtin ifThenElse))
                                                               [(lam x_18_int_22
                                                                  [(builtin equalsInteger)
                                                                    x_18_int_22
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
                                                                    BRIDGE_REDEEMER]]]]]]]]]
                                                               (delay
                                                                 (force
                                                                   [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam boolneg_32
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    boolneg_32
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(lam fnarg_uw_24
                                                                    [(lam fnarg_uw_25
                                                                    [(lam fnarg_uw_26
                                                                    [(builtin verifyEd25519Signature)
                                                                    fnarg_uw_24
                                                                    fnarg_uw_25
                                                                    fnarg_uw_26])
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
                                                                    BRIDGE_REDEEMER]]]]]]]]]])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_REDEEMER]]]]]])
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
                                                                    BRIDGE_DATUM]]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam add_result_34
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_35_int_39
                                                                    [(builtin equalsInteger)
                                                                    x_35_int_39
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_REDEEMER]]]]]]]]]]]
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam boolneg_49
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    boolneg_49
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(lam fnarg_uw_41
                                                                    [(lam fnarg_uw_42
                                                                    [(lam fnarg_uw_43
                                                                    [(builtin verifyEd25519Signature)
                                                                    fnarg_uw_41
                                                                    fnarg_uw_42
                                                                    fnarg_uw_43])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_REDEEMER]]]]]]]]]]]])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_REDEEMER]]]]]])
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
                                                                    BRIDGE_DATUM]]]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam add_result_51
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_53_int_56
                                                                    [(builtin lessThanInteger)
                                                                    add_result_51
                                                                    y_53_int_56])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_DATUM]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_EXPECTED_THRESH_uw_58
                                                                    [(lam WS_EXPECTED_PK_0_uw_60
                                                                    [(lam WS_EXPECTED_PK_1_uw_62
                                                                    [(lam WS_EXPECTED_PK_2_uw_64
                                                                    [(lam WS_EXPECTED_DIGEST
                                                                    [(lam WS_NEW_NONCE
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_203
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_203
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
                                                                    [(lam pair_241
                                                                    [(lam txfields_235
                                                                    [(lam tl_236
                                                                    [(lam tl_237
                                                                    [(lam ash_outs_d_205
                                                                    [(lam ash_outs_l_206
                                                                    [(lam ash_out_207
                                                                    [(lam pair_230
                                                                    [(lam ash_out_fields_208
                                                                    [(lam ash_addr_209
                                                                    [(lam ash_addr_pair_210
                                                                    [(lam ash_addr_fields_211
                                                                    [(lam ash_pc_212
                                                                    [(lam ash_pc_pair_213
                                                                    [(lam ash_pc_tag_214
                                                                    [(lam ash_is_script_217
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_217
                                                                    (delay
                                                                    [(lam ash_pc_fields_215
                                                                    [(lam ash_hash_216
                                                                    [(lam ash_hash_eq_218
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_218
                                                                    (delay
                                                                    [(lam adatum_f_259
                                                                    [(lam adatum_f_260
                                                                    [(lam adatum_f_261
                                                                    [(lam adatum_f_262
                                                                    [(lam adatum_f_263
                                                                    [(lam adatum_f_264
                                                                    [(lam adatum_nil_252
                                                                    [(lam adatum_l_265
                                                                    [(lam adatum_l_266
                                                                    [(lam adatum_l_267
                                                                    [(lam adatum_l_268
                                                                    [(lam adatum_l_269
                                                                    [(lam adatum_l_270
                                                                    [(lam adatum_l_271
                                                                    [(lam adatum_exp_255
                                                                    [(lam pair_291
                                                                    [(lam txfields_285
                                                                    [(lam tl_286
                                                                    [(lam tl_287
                                                                    [(lam outputs_d_244
                                                                    [(lam outputs_l_245
                                                                    [(lam txout_246
                                                                    [(lam pair_280
                                                                    [(lam outfields_247
                                                                    [(lam tl_275
                                                                    [(lam tl_276
                                                                    [(lam outdatum_248
                                                                    [(lam dpair_249
                                                                    [(lam dfields_250
                                                                    [(lam adatum_251
                                                                    [(lam eq_256
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_256
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_251
                                                                    adatum_exp_255]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_250]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_249]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_248]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_276]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_275]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_247]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_280]])
                                                                    [(builtin unConstrData)
                                                                    txout_246]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_245]])
                                                                    [(builtin unListData)
                                                                    outputs_d_244]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_287]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_286]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_285]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_291]])
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_271]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_DATUM]]]
                                                                    adatum_l_270]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_259
                                                                    adatum_l_269]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_260
                                                                    adatum_l_268]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_261
                                                                    adatum_l_267]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_262
                                                                    adatum_l_266]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_263
                                                                    adatum_l_265]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_264
                                                                    adatum_nil_252]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_NONCE]])
                                                                    [(builtin bData)
                                                                    WS_EXPECTED_DIGEST]])
                                                                    [(builtin bData)
                                                                    WS_EXPECTED_PK_2_uw_64]])
                                                                    [(builtin bData)
                                                                    WS_EXPECTED_PK_1_uw_62]])
                                                                    [(builtin bData)
                                                                    WS_EXPECTED_PK_0_uw_60]])
                                                                    [(builtin iData)
                                                                    WS_EXPECTED_THRESH_uw_58]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_216
                                                                    BRIDGE_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_215]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_213]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_214
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_213]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_212]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_211]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_210]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_209]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_208]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_230]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_207]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_206]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_205]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_237]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_236]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_235]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_241]])
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_CONTEXT]])]))
                                                                    [(lam pair_196
                                                                    [(lam txfields_190
                                                                    [(lam tl_191
                                                                    [(lam tl_192
                                                                    [(lam cto_outs_d_145
                                                                    [(lam cto_outs_l_146
                                                                    [(lam cto_walker_147
                                                                    [cto_walker_147
                                                                    cto_outs_l_146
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
                                                                    (lam cto_self_148
                                                                    (lam cto_lst_149
                                                                    (lam cto_acc_150
                                                                    [(lam cto_empty_164
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_164
                                                                    (delay
                                                                    cto_acc_150)
                                                                    (delay
                                                                    [(lam cto_head_153
                                                                    [(lam pair_185
                                                                    [(lam cto_toflds_154
                                                                    [(lam cto_addr_155
                                                                    [(lam pair_181
                                                                    [(lam cto_aflds_156
                                                                    [(lam cto_cred_157
                                                                    [(lam cto_cpair_158
                                                                    [(lam cto_ctag_159
                                                                    [(lam cto_isscr_165
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_165
                                                                    (delay
                                                                    [(lam cto_cflds_160
                                                                    [(lam cto_hash_161
                                                                    [(lam cto_hashe_166
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_166
                                                                    (delay
                                                                    [(lam cto_acc1_162
                                                                    [(lam cto_tail_163
                                                                    [cto_self_148
                                                                    cto_tail_163
                                                                    cto_acc1_162])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_149]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_150
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_163
                                                                    [cto_self_148
                                                                    cto_tail_163
                                                                    cto_acc_150])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_149]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_161
                                                                    BRIDGE_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_160]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_158]])
                                                                    (delay
                                                                    [(lam cto_tail_163
                                                                    [cto_self_148
                                                                    cto_tail_163
                                                                    cto_acc_150])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_149]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_159
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_158]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_157]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_156]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_181]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_155]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_154]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_185]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_153]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_149]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_149]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_145]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_192]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_191]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_190]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_196]])
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_CONTEXT]]])
                                                                    [(lam x_71_int_74
                                                                    [(builtin addInteger)
                                                                    x_71_int_74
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_DATUM]]]]]]]]]]]])
                                                                    [(lam fnarg_uw_66
                                                                    [(builtin sha2_256)
                                                                    fnarg_uw_66])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_REDEEMER]]]]]]])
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
                                                                    BRIDGE_DATUM]]]]]]]]])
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
                                                                    BRIDGE_DATUM]]]]]]]])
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
                                                                    BRIDGE_DATUM]]]]]]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_DATUM]]]]]])]))
                                                                    [(builtin addInteger)
                                                                    add_result_34
                                                                    (con integer 1)]])]))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_53_int_56
                                                                    [(builtin lessThanInteger)
                                                                    add_result_34
                                                                    y_53_int_56])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_DATUM]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_EXPECTED_THRESH_uw_58
                                                                    [(lam WS_EXPECTED_PK_0_uw_60
                                                                    [(lam WS_EXPECTED_PK_1_uw_62
                                                                    [(lam WS_EXPECTED_PK_2_uw_64
                                                                    [(lam WS_EXPECTED_DIGEST
                                                                    [(lam WS_NEW_NONCE
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_203
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_203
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
                                                                    [(lam pair_241
                                                                    [(lam txfields_235
                                                                    [(lam tl_236
                                                                    [(lam tl_237
                                                                    [(lam ash_outs_d_205
                                                                    [(lam ash_outs_l_206
                                                                    [(lam ash_out_207
                                                                    [(lam pair_230
                                                                    [(lam ash_out_fields_208
                                                                    [(lam ash_addr_209
                                                                    [(lam ash_addr_pair_210
                                                                    [(lam ash_addr_fields_211
                                                                    [(lam ash_pc_212
                                                                    [(lam ash_pc_pair_213
                                                                    [(lam ash_pc_tag_214
                                                                    [(lam ash_is_script_217
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_217
                                                                    (delay
                                                                    [(lam ash_pc_fields_215
                                                                    [(lam ash_hash_216
                                                                    [(lam ash_hash_eq_218
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_218
                                                                    (delay
                                                                    [(lam adatum_f_259
                                                                    [(lam adatum_f_260
                                                                    [(lam adatum_f_261
                                                                    [(lam adatum_f_262
                                                                    [(lam adatum_f_263
                                                                    [(lam adatum_f_264
                                                                    [(lam adatum_nil_252
                                                                    [(lam adatum_l_265
                                                                    [(lam adatum_l_266
                                                                    [(lam adatum_l_267
                                                                    [(lam adatum_l_268
                                                                    [(lam adatum_l_269
                                                                    [(lam adatum_l_270
                                                                    [(lam adatum_l_271
                                                                    [(lam adatum_exp_255
                                                                    [(lam pair_291
                                                                    [(lam txfields_285
                                                                    [(lam tl_286
                                                                    [(lam tl_287
                                                                    [(lam outputs_d_244
                                                                    [(lam outputs_l_245
                                                                    [(lam txout_246
                                                                    [(lam pair_280
                                                                    [(lam outfields_247
                                                                    [(lam tl_275
                                                                    [(lam tl_276
                                                                    [(lam outdatum_248
                                                                    [(lam dpair_249
                                                                    [(lam dfields_250
                                                                    [(lam adatum_251
                                                                    [(lam eq_256
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_256
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_251
                                                                    adatum_exp_255]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_250]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_249]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_248]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_276]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_275]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_247]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_280]])
                                                                    [(builtin unConstrData)
                                                                    txout_246]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_245]])
                                                                    [(builtin unListData)
                                                                    outputs_d_244]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_287]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_286]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_285]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_291]])
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_271]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_DATUM]]]
                                                                    adatum_l_270]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_259
                                                                    adatum_l_269]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_260
                                                                    adatum_l_268]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_261
                                                                    adatum_l_267]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_262
                                                                    adatum_l_266]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_263
                                                                    adatum_l_265]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_264
                                                                    adatum_nil_252]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_NONCE]])
                                                                    [(builtin bData)
                                                                    WS_EXPECTED_DIGEST]])
                                                                    [(builtin bData)
                                                                    WS_EXPECTED_PK_2_uw_64]])
                                                                    [(builtin bData)
                                                                    WS_EXPECTED_PK_1_uw_62]])
                                                                    [(builtin bData)
                                                                    WS_EXPECTED_PK_0_uw_60]])
                                                                    [(builtin iData)
                                                                    WS_EXPECTED_THRESH_uw_58]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_216
                                                                    BRIDGE_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_215]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_213]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_214
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_213]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_212]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_211]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_210]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_209]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_208]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_230]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_207]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_206]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_205]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_237]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_236]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_235]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_241]])
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_CONTEXT]])]))
                                                                    [(lam pair_196
                                                                    [(lam txfields_190
                                                                    [(lam tl_191
                                                                    [(lam tl_192
                                                                    [(lam cto_outs_d_145
                                                                    [(lam cto_outs_l_146
                                                                    [(lam cto_walker_147
                                                                    [cto_walker_147
                                                                    cto_outs_l_146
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
                                                                    (lam cto_self_148
                                                                    (lam cto_lst_149
                                                                    (lam cto_acc_150
                                                                    [(lam cto_empty_164
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_164
                                                                    (delay
                                                                    cto_acc_150)
                                                                    (delay
                                                                    [(lam cto_head_153
                                                                    [(lam pair_185
                                                                    [(lam cto_toflds_154
                                                                    [(lam cto_addr_155
                                                                    [(lam pair_181
                                                                    [(lam cto_aflds_156
                                                                    [(lam cto_cred_157
                                                                    [(lam cto_cpair_158
                                                                    [(lam cto_ctag_159
                                                                    [(lam cto_isscr_165
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_165
                                                                    (delay
                                                                    [(lam cto_cflds_160
                                                                    [(lam cto_hash_161
                                                                    [(lam cto_hashe_166
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_166
                                                                    (delay
                                                                    [(lam cto_acc1_162
                                                                    [(lam cto_tail_163
                                                                    [cto_self_148
                                                                    cto_tail_163
                                                                    cto_acc1_162])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_149]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_150
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_163
                                                                    [cto_self_148
                                                                    cto_tail_163
                                                                    cto_acc_150])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_149]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_161
                                                                    BRIDGE_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_160]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_158]])
                                                                    (delay
                                                                    [(lam cto_tail_163
                                                                    [cto_self_148
                                                                    cto_tail_163
                                                                    cto_acc_150])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_149]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_159
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_158]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_157]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_156]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_181]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_155]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_154]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_185]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_153]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_149]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_149]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_145]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_192]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_191]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_190]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_196]])
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_CONTEXT]]])
                                                                    [(lam x_71_int_74
                                                                    [(builtin addInteger)
                                                                    x_71_int_74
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_DATUM]]]]]]]]]]]])
                                                                    [(lam fnarg_uw_66
                                                                    [(builtin sha2_256)
                                                                    fnarg_uw_66])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_REDEEMER]]]]]]])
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
                                                                    BRIDGE_DATUM]]]]]]]]])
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
                                                                    BRIDGE_DATUM]]]]]]]])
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
                                                                    BRIDGE_DATUM]]]]]]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_DATUM]]]]]])]))]))
                                                                    [(builtin addInteger)
                                                                    (con integer 0)
                                                                    (con integer 1)]])]))
                                                               (delay
                                                                 (force
                                                                   [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_35_int_39
                                                                    [(builtin equalsInteger)
                                                                    x_35_int_39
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_REDEEMER]]]]]]]]]]]
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam boolneg_49
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    boolneg_49
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(lam fnarg_uw_41
                                                                    [(lam fnarg_uw_42
                                                                    [(lam fnarg_uw_43
                                                                    [(builtin verifyEd25519Signature)
                                                                    fnarg_uw_41
                                                                    fnarg_uw_42
                                                                    fnarg_uw_43])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_REDEEMER]]]]]]]]]]]])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_REDEEMER]]]]]])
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
                                                                    BRIDGE_DATUM]]]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam add_result_51
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_53_int_56
                                                                    [(builtin lessThanInteger)
                                                                    add_result_51
                                                                    y_53_int_56])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_DATUM]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_EXPECTED_THRESH_uw_58
                                                                    [(lam WS_EXPECTED_PK_0_uw_60
                                                                    [(lam WS_EXPECTED_PK_1_uw_62
                                                                    [(lam WS_EXPECTED_PK_2_uw_64
                                                                    [(lam WS_EXPECTED_DIGEST
                                                                    [(lam WS_NEW_NONCE
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_203
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_203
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
                                                                    [(lam pair_241
                                                                    [(lam txfields_235
                                                                    [(lam tl_236
                                                                    [(lam tl_237
                                                                    [(lam ash_outs_d_205
                                                                    [(lam ash_outs_l_206
                                                                    [(lam ash_out_207
                                                                    [(lam pair_230
                                                                    [(lam ash_out_fields_208
                                                                    [(lam ash_addr_209
                                                                    [(lam ash_addr_pair_210
                                                                    [(lam ash_addr_fields_211
                                                                    [(lam ash_pc_212
                                                                    [(lam ash_pc_pair_213
                                                                    [(lam ash_pc_tag_214
                                                                    [(lam ash_is_script_217
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_217
                                                                    (delay
                                                                    [(lam ash_pc_fields_215
                                                                    [(lam ash_hash_216
                                                                    [(lam ash_hash_eq_218
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_218
                                                                    (delay
                                                                    [(lam adatum_f_259
                                                                    [(lam adatum_f_260
                                                                    [(lam adatum_f_261
                                                                    [(lam adatum_f_262
                                                                    [(lam adatum_f_263
                                                                    [(lam adatum_f_264
                                                                    [(lam adatum_nil_252
                                                                    [(lam adatum_l_265
                                                                    [(lam adatum_l_266
                                                                    [(lam adatum_l_267
                                                                    [(lam adatum_l_268
                                                                    [(lam adatum_l_269
                                                                    [(lam adatum_l_270
                                                                    [(lam adatum_l_271
                                                                    [(lam adatum_exp_255
                                                                    [(lam pair_291
                                                                    [(lam txfields_285
                                                                    [(lam tl_286
                                                                    [(lam tl_287
                                                                    [(lam outputs_d_244
                                                                    [(lam outputs_l_245
                                                                    [(lam txout_246
                                                                    [(lam pair_280
                                                                    [(lam outfields_247
                                                                    [(lam tl_275
                                                                    [(lam tl_276
                                                                    [(lam outdatum_248
                                                                    [(lam dpair_249
                                                                    [(lam dfields_250
                                                                    [(lam adatum_251
                                                                    [(lam eq_256
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_256
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_251
                                                                    adatum_exp_255]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_250]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_249]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_248]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_276]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_275]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_247]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_280]])
                                                                    [(builtin unConstrData)
                                                                    txout_246]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_245]])
                                                                    [(builtin unListData)
                                                                    outputs_d_244]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_287]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_286]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_285]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_291]])
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_271]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_DATUM]]]
                                                                    adatum_l_270]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_259
                                                                    adatum_l_269]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_260
                                                                    adatum_l_268]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_261
                                                                    adatum_l_267]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_262
                                                                    adatum_l_266]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_263
                                                                    adatum_l_265]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_264
                                                                    adatum_nil_252]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_NONCE]])
                                                                    [(builtin bData)
                                                                    WS_EXPECTED_DIGEST]])
                                                                    [(builtin bData)
                                                                    WS_EXPECTED_PK_2_uw_64]])
                                                                    [(builtin bData)
                                                                    WS_EXPECTED_PK_1_uw_62]])
                                                                    [(builtin bData)
                                                                    WS_EXPECTED_PK_0_uw_60]])
                                                                    [(builtin iData)
                                                                    WS_EXPECTED_THRESH_uw_58]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_216
                                                                    BRIDGE_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_215]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_213]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_214
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_213]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_212]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_211]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_210]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_209]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_208]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_230]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_207]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_206]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_205]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_237]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_236]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_235]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_241]])
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_CONTEXT]])]))
                                                                    [(lam pair_196
                                                                    [(lam txfields_190
                                                                    [(lam tl_191
                                                                    [(lam tl_192
                                                                    [(lam cto_outs_d_145
                                                                    [(lam cto_outs_l_146
                                                                    [(lam cto_walker_147
                                                                    [cto_walker_147
                                                                    cto_outs_l_146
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
                                                                    (lam cto_self_148
                                                                    (lam cto_lst_149
                                                                    (lam cto_acc_150
                                                                    [(lam cto_empty_164
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_164
                                                                    (delay
                                                                    cto_acc_150)
                                                                    (delay
                                                                    [(lam cto_head_153
                                                                    [(lam pair_185
                                                                    [(lam cto_toflds_154
                                                                    [(lam cto_addr_155
                                                                    [(lam pair_181
                                                                    [(lam cto_aflds_156
                                                                    [(lam cto_cred_157
                                                                    [(lam cto_cpair_158
                                                                    [(lam cto_ctag_159
                                                                    [(lam cto_isscr_165
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_165
                                                                    (delay
                                                                    [(lam cto_cflds_160
                                                                    [(lam cto_hash_161
                                                                    [(lam cto_hashe_166
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_166
                                                                    (delay
                                                                    [(lam cto_acc1_162
                                                                    [(lam cto_tail_163
                                                                    [cto_self_148
                                                                    cto_tail_163
                                                                    cto_acc1_162])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_149]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_150
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_163
                                                                    [cto_self_148
                                                                    cto_tail_163
                                                                    cto_acc_150])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_149]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_161
                                                                    BRIDGE_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_160]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_158]])
                                                                    (delay
                                                                    [(lam cto_tail_163
                                                                    [cto_self_148
                                                                    cto_tail_163
                                                                    cto_acc_150])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_149]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_159
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_158]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_157]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_156]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_181]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_155]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_154]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_185]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_153]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_149]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_149]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_145]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_192]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_191]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_190]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_196]])
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_CONTEXT]]])
                                                                    [(lam x_71_int_74
                                                                    [(builtin addInteger)
                                                                    x_71_int_74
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_DATUM]]]]]]]]]]]])
                                                                    [(lam fnarg_uw_66
                                                                    [(builtin sha2_256)
                                                                    fnarg_uw_66])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_REDEEMER]]]]]]])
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
                                                                    BRIDGE_DATUM]]]]]]]]])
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
                                                                    BRIDGE_DATUM]]]]]]]])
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
                                                                    BRIDGE_DATUM]]]]]]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_DATUM]]]]]])]))
                                                                    [(builtin addInteger)
                                                                    (con integer 0)
                                                                    (con integer 1)]])]))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_53_int_56
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    y_53_int_56])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_DATUM]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_EXPECTED_THRESH_uw_58
                                                                    [(lam WS_EXPECTED_PK_0_uw_60
                                                                    [(lam WS_EXPECTED_PK_1_uw_62
                                                                    [(lam WS_EXPECTED_PK_2_uw_64
                                                                    [(lam WS_EXPECTED_DIGEST
                                                                    [(lam WS_NEW_NONCE
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_203
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_203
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
                                                                    [(lam pair_241
                                                                    [(lam txfields_235
                                                                    [(lam tl_236
                                                                    [(lam tl_237
                                                                    [(lam ash_outs_d_205
                                                                    [(lam ash_outs_l_206
                                                                    [(lam ash_out_207
                                                                    [(lam pair_230
                                                                    [(lam ash_out_fields_208
                                                                    [(lam ash_addr_209
                                                                    [(lam ash_addr_pair_210
                                                                    [(lam ash_addr_fields_211
                                                                    [(lam ash_pc_212
                                                                    [(lam ash_pc_pair_213
                                                                    [(lam ash_pc_tag_214
                                                                    [(lam ash_is_script_217
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_217
                                                                    (delay
                                                                    [(lam ash_pc_fields_215
                                                                    [(lam ash_hash_216
                                                                    [(lam ash_hash_eq_218
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_218
                                                                    (delay
                                                                    [(lam adatum_f_259
                                                                    [(lam adatum_f_260
                                                                    [(lam adatum_f_261
                                                                    [(lam adatum_f_262
                                                                    [(lam adatum_f_263
                                                                    [(lam adatum_f_264
                                                                    [(lam adatum_nil_252
                                                                    [(lam adatum_l_265
                                                                    [(lam adatum_l_266
                                                                    [(lam adatum_l_267
                                                                    [(lam adatum_l_268
                                                                    [(lam adatum_l_269
                                                                    [(lam adatum_l_270
                                                                    [(lam adatum_l_271
                                                                    [(lam adatum_exp_255
                                                                    [(lam pair_291
                                                                    [(lam txfields_285
                                                                    [(lam tl_286
                                                                    [(lam tl_287
                                                                    [(lam outputs_d_244
                                                                    [(lam outputs_l_245
                                                                    [(lam txout_246
                                                                    [(lam pair_280
                                                                    [(lam outfields_247
                                                                    [(lam tl_275
                                                                    [(lam tl_276
                                                                    [(lam outdatum_248
                                                                    [(lam dpair_249
                                                                    [(lam dfields_250
                                                                    [(lam adatum_251
                                                                    [(lam eq_256
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_256
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_251
                                                                    adatum_exp_255]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_250]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_249]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_248]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_276]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_275]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_247]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_280]])
                                                                    [(builtin unConstrData)
                                                                    txout_246]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_245]])
                                                                    [(builtin unListData)
                                                                    outputs_d_244]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_287]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_286]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_285]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_291]])
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_271]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_DATUM]]]
                                                                    adatum_l_270]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_259
                                                                    adatum_l_269]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_260
                                                                    adatum_l_268]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_261
                                                                    adatum_l_267]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_262
                                                                    adatum_l_266]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_263
                                                                    adatum_l_265]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_264
                                                                    adatum_nil_252]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_NONCE]])
                                                                    [(builtin bData)
                                                                    WS_EXPECTED_DIGEST]])
                                                                    [(builtin bData)
                                                                    WS_EXPECTED_PK_2_uw_64]])
                                                                    [(builtin bData)
                                                                    WS_EXPECTED_PK_1_uw_62]])
                                                                    [(builtin bData)
                                                                    WS_EXPECTED_PK_0_uw_60]])
                                                                    [(builtin iData)
                                                                    WS_EXPECTED_THRESH_uw_58]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_216
                                                                    BRIDGE_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_215]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_213]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_214
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_213]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_212]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_211]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_210]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_209]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_208]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_230]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_207]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_206]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_205]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_237]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_236]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_235]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_241]])
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_CONTEXT]])]))
                                                                    [(lam pair_196
                                                                    [(lam txfields_190
                                                                    [(lam tl_191
                                                                    [(lam tl_192
                                                                    [(lam cto_outs_d_145
                                                                    [(lam cto_outs_l_146
                                                                    [(lam cto_walker_147
                                                                    [cto_walker_147
                                                                    cto_outs_l_146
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
                                                                    (lam cto_self_148
                                                                    (lam cto_lst_149
                                                                    (lam cto_acc_150
                                                                    [(lam cto_empty_164
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_164
                                                                    (delay
                                                                    cto_acc_150)
                                                                    (delay
                                                                    [(lam cto_head_153
                                                                    [(lam pair_185
                                                                    [(lam cto_toflds_154
                                                                    [(lam cto_addr_155
                                                                    [(lam pair_181
                                                                    [(lam cto_aflds_156
                                                                    [(lam cto_cred_157
                                                                    [(lam cto_cpair_158
                                                                    [(lam cto_ctag_159
                                                                    [(lam cto_isscr_165
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_165
                                                                    (delay
                                                                    [(lam cto_cflds_160
                                                                    [(lam cto_hash_161
                                                                    [(lam cto_hashe_166
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_166
                                                                    (delay
                                                                    [(lam cto_acc1_162
                                                                    [(lam cto_tail_163
                                                                    [cto_self_148
                                                                    cto_tail_163
                                                                    cto_acc1_162])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_149]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_150
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_163
                                                                    [cto_self_148
                                                                    cto_tail_163
                                                                    cto_acc_150])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_149]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_161
                                                                    BRIDGE_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_160]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_158]])
                                                                    (delay
                                                                    [(lam cto_tail_163
                                                                    [cto_self_148
                                                                    cto_tail_163
                                                                    cto_acc_150])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_149]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_159
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_158]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_157]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_156]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_181]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_155]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_154]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_185]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_153]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_149]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_149]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_145]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_192]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_191]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_190]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_196]])
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_CONTEXT]]])
                                                                    [(lam x_71_int_74
                                                                    [(builtin addInteger)
                                                                    x_71_int_74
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_DATUM]]]]]]]]]]]])
                                                                    [(lam fnarg_uw_66
                                                                    [(builtin sha2_256)
                                                                    fnarg_uw_66])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_REDEEMER]]]]]]])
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
                                                                    BRIDGE_DATUM]]]]]]]]])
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
                                                                    BRIDGE_DATUM]]]]]]]])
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
                                                                    BRIDGE_DATUM]]]]]]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_DATUM]]]]]])]))]))]))]))
                                                   (delay
                                                     (force
                                                       [(force
                                                          (builtin ifThenElse))
                                                         [(lam cc_unwrapped_138
                                                            [(builtin equalsInteger)
                                                              cc_unwrapped_138
                                                              (con integer 1)])
                                                           [(builtin unIData)
                                                             [(force
                                                                (builtin headList))
                                                               [(force
                                                                  (force
                                                                    (builtin sndPair)))
                                                                 [(builtin unConstrData)
                                                                   BRIDGE_REDEEMER]]]]]
                                                         (delay
                                                           [(lam ignore_134
                                                              (force
                                                                [(force
                                                                   (builtin ifThenElse))
                                                                  [(lam x_109_int_113
                                                                    [(lam gt_result_114
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_114
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    x_109_int_113]])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_REDEEMER]]]]]]]]]]]]]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_116_int_120
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 3)
                                                                    x_116_int_120])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_REDEEMER]]]]]]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_EXPECTED_THRESH_uw_122
                                                                    [(lam WS_EXPECTED_PK_0_uw_124
                                                                    [(lam WS_EXPECTED_PK_1_uw_126
                                                                    [(lam WS_EXPECTED_PK_2_uw_128
                                                                    [(lam WS_EXPECTED_DIGEST_uw_130
                                                                    [(lam WS_NEW_NONCE_uw_132
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_203
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_203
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
                                                                    [(lam pair_241
                                                                    [(lam txfields_235
                                                                    [(lam tl_236
                                                                    [(lam tl_237
                                                                    [(lam ash_outs_d_205
                                                                    [(lam ash_outs_l_206
                                                                    [(lam ash_out_207
                                                                    [(lam pair_230
                                                                    [(lam ash_out_fields_208
                                                                    [(lam ash_addr_209
                                                                    [(lam ash_addr_pair_210
                                                                    [(lam ash_addr_fields_211
                                                                    [(lam ash_pc_212
                                                                    [(lam ash_pc_pair_213
                                                                    [(lam ash_pc_tag_214
                                                                    [(lam ash_is_script_217
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_217
                                                                    (delay
                                                                    [(lam ash_pc_fields_215
                                                                    [(lam ash_hash_216
                                                                    [(lam ash_hash_eq_218
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_218
                                                                    (delay
                                                                    [(lam adatum_f_259
                                                                    [(lam adatum_f_260
                                                                    [(lam adatum_f_261
                                                                    [(lam adatum_f_262
                                                                    [(lam adatum_f_263
                                                                    [(lam adatum_f_264
                                                                    [(lam adatum_nil_252
                                                                    [(lam adatum_l_265
                                                                    [(lam adatum_l_266
                                                                    [(lam adatum_l_267
                                                                    [(lam adatum_l_268
                                                                    [(lam adatum_l_269
                                                                    [(lam adatum_l_270
                                                                    [(lam adatum_l_271
                                                                    [(lam adatum_exp_255
                                                                    [(lam pair_291
                                                                    [(lam txfields_285
                                                                    [(lam tl_286
                                                                    [(lam tl_287
                                                                    [(lam outputs_d_244
                                                                    [(lam outputs_l_245
                                                                    [(lam txout_246
                                                                    [(lam pair_280
                                                                    [(lam outfields_247
                                                                    [(lam tl_275
                                                                    [(lam tl_276
                                                                    [(lam outdatum_248
                                                                    [(lam dpair_249
                                                                    [(lam dfields_250
                                                                    [(lam adatum_251
                                                                    [(lam eq_256
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_256
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_251
                                                                    adatum_exp_255]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_250]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_249]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_248]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_276]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_275]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_247]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_280]])
                                                                    [(builtin unConstrData)
                                                                    txout_246]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_245]])
                                                                    [(builtin unListData)
                                                                    outputs_d_244]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_287]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_286]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_285]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_291]])
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_271]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_DATUM]]]
                                                                    adatum_l_270]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_259
                                                                    adatum_l_269]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_260
                                                                    adatum_l_268]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_261
                                                                    adatum_l_267]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_262
                                                                    adatum_l_266]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_263
                                                                    adatum_l_265]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_264
                                                                    adatum_nil_252]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_NONCE_uw_132]])
                                                                    [(builtin bData)
                                                                    WS_EXPECTED_DIGEST_uw_130]])
                                                                    [(builtin bData)
                                                                    WS_EXPECTED_PK_2_uw_128]])
                                                                    [(builtin bData)
                                                                    WS_EXPECTED_PK_1_uw_126]])
                                                                    [(builtin bData)
                                                                    WS_EXPECTED_PK_0_uw_124]])
                                                                    [(builtin iData)
                                                                    WS_EXPECTED_THRESH_uw_122]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_216
                                                                    BRIDGE_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_215]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_213]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_214
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_213]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_212]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_211]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_210]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_209]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_208]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_230]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_207]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_206]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_205]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_237]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_236]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_235]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_241]])
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_CONTEXT]])]))
                                                                    [(lam pair_196
                                                                    [(lam txfields_190
                                                                    [(lam tl_191
                                                                    [(lam tl_192
                                                                    [(lam cto_outs_d_145
                                                                    [(lam cto_outs_l_146
                                                                    [(lam cto_walker_147
                                                                    [cto_walker_147
                                                                    cto_outs_l_146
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
                                                                    (lam cto_self_148
                                                                    (lam cto_lst_149
                                                                    (lam cto_acc_150
                                                                    [(lam cto_empty_164
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_164
                                                                    (delay
                                                                    cto_acc_150)
                                                                    (delay
                                                                    [(lam cto_head_153
                                                                    [(lam pair_185
                                                                    [(lam cto_toflds_154
                                                                    [(lam cto_addr_155
                                                                    [(lam pair_181
                                                                    [(lam cto_aflds_156
                                                                    [(lam cto_cred_157
                                                                    [(lam cto_cpair_158
                                                                    [(lam cto_ctag_159
                                                                    [(lam cto_isscr_165
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_165
                                                                    (delay
                                                                    [(lam cto_cflds_160
                                                                    [(lam cto_hash_161
                                                                    [(lam cto_hashe_166
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_166
                                                                    (delay
                                                                    [(lam cto_acc1_162
                                                                    [(lam cto_tail_163
                                                                    [cto_self_148
                                                                    cto_tail_163
                                                                    cto_acc1_162])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_149]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_150
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_163
                                                                    [cto_self_148
                                                                    cto_tail_163
                                                                    cto_acc_150])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_149]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_161
                                                                    BRIDGE_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_160]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_158]])
                                                                    (delay
                                                                    [(lam cto_tail_163
                                                                    [cto_self_148
                                                                    cto_tail_163
                                                                    cto_acc_150])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_149]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_159
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_158]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_157]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_156]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_181]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_155]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_154]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_185]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_153]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_149]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_149]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_145]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_192]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_191]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_190]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_196]])
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_CONTEXT]]])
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
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_DATUM]]]]]]]]]]])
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
                                                                    BRIDGE_DATUM]]]]]]]]]])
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
                                                                    BRIDGE_REDEEMER]]]]]]]]]]]]]]]])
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
                                                                    BRIDGE_REDEEMER]]]]]]]]]]]]]]])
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
                                                                    BRIDGE_REDEEMER]]]]]]]]]]]]]])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_REDEEMER]]]]]]]]]]]]])]))]))
                                                             [(lam pair_106
                                                                [(lam txfields_88
                                                                   [(lam tl_89
                                                                    [(lam tl_90
                                                                    [(lam tl_91
                                                                    [(lam tl_92
                                                                    [(lam tl_93
                                                                    [(lam tl_94
                                                                    [(lam tl_95
                                                                    [(lam tl_96
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_78
                                                                    [check_sig_78
                                                                    sig_list
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BRIDGE_DATUM]]]])
                                                                    [(lam f
                                                                    [(lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])
                                                                    (lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])])
                                                                    (lam self
                                                                    (lam sigs_76
                                                                    (lam pkh_77
                                                                    [(lam empty_80
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_80
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_82
                                                                    [(lam match_84
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_84
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_86
                                                                    [self
                                                                    rest_86
                                                                    pkh_77])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_76]])]))
                                                                    [(builtin equalsData)
                                                                    sig_82
                                                                    pkh_77]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_76]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_76]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_96]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_95]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_94]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_93]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_92]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_91]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_90]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_89]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_88]])
                                                                  [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_106]])
                                                               [(builtin unConstrData)
                                                                 BRIDGE_CONTEXT]]])
                                                         (delay (error))]))]))
                                              [(builtin bData)
                                                (con bytestring #abababababababababababababababababababababcafebbbbbbbb)]])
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