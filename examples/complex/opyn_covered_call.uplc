(program 1.1.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam POSITION_CONTEXT
           [(lam v3_ctx_tail1
              [(lam POSITION_REDEEMER
                 [(lam v3_ctx_tail2
                    [(lam v3_scriptInfo
                       [(lam v3_si_pair
                          [(lam v3_si_fields
                             [(lam v3_si_tail
                                [(lam v3_maybeDatum
                                   [(lam v3_md_pair
                                      [(lam v3_md_fields
                                         [(lam POSITION_DATUM
                                            [(lam POSITION_SCRIPT
                                               (force
                                                 [(force (builtin ifThenElse))
                                                   [(lam cc_unwrapped_887
                                                      [(builtin equalsInteger)
                                                        cc_unwrapped_887
                                                        (con integer 0)])
                                                     [(builtin unIData)
                                                       [(force
                                                          (builtin headList))
                                                         [(force
                                                            (force
                                                              (builtin sndPair)))
                                                           [(builtin unConstrData)
                                                             POSITION_REDEEMER]]]]]
                                                   (delay
                                                     (force
                                                       [(force
                                                          (builtin ifThenElse))
                                                         [(lam x_327_int_331
                                                            [(lam gt_result_332
                                                               (force
                                                                 [(force
                                                                    (builtin ifThenElse))
                                                                   gt_result_332
                                                                   (delay
                                                                    (con bool False))
                                                                   (delay
                                                                    (con bool True))]))
                                                              [(builtin lessThanInteger)
                                                                (con integer 0)
                                                                x_327_int_331]])
                                                           [(builtin unIData)
                                                             [(force
                                                                (builtin headList))
                                                               [(force
                                                                  (builtin tailList))
                                                                 [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                   [(builtin unConstrData)
                                                                    POSITION_REDEEMER]]]]]]
                                                         (delay (error))
                                                         (delay
                                                           [(lam time_ctx_pair
                                                              [(lam time_ctx_fields
                                                                 [(lam tl_350
                                                                    [(lam tl_351
                                                                    [(lam tl_352
                                                                    [(lam tl_353
                                                                    [(lam tl_354
                                                                    [(lam tl_355
                                                                    [(lam tl_356
                                                                    [(lam time_vr_data
                                                                    [(lam time_vr_pair
                                                                    [(lam time_vr_fields
                                                                    [(lam time_ub_tail
                                                                    [(lam time_ub_data
                                                                    [(lam time_ub_pair
                                                                    [(lam time_ub_fields
                                                                    [(lam time_ext_data
                                                                    [(lam time_ext_pair
                                                                    [(lam time_ext_fields
                                                                    [(lam time_val_data
                                                                    [(lam time_range_end
                                                                    [(lam expiry_334_int_335
                                                                    [(lam time_valid_337
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    time_valid_337
                                                                    (delay
                                                                    [(lam ignore_418
                                                                    [(lam WS_NEW_UNDERLYING
                                                                    [(lam WS_NEW_SUPPLY
                                                                    [(lam WS_EXPECTED_MINT_uw_416
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_59
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_59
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
                                                                    [(lam pair_97
                                                                    [(lam txfields_91
                                                                    [(lam tl_92
                                                                    [(lam tl_93
                                                                    [(lam ash_outs_d_61
                                                                    [(lam ash_outs_l_62
                                                                    [(lam ash_out_63
                                                                    [(lam pair_86
                                                                    [(lam ash_out_fields_64
                                                                    [(lam ash_addr_65
                                                                    [(lam ash_addr_pair_66
                                                                    [(lam ash_addr_fields_67
                                                                    [(lam ash_pc_68
                                                                    [(lam ash_pc_pair_69
                                                                    [(lam ash_pc_tag_70
                                                                    [(lam ash_is_script_73
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_73
                                                                    (delay
                                                                    [(lam ash_pc_fields_71
                                                                    [(lam ash_hash_72
                                                                    [(lam ash_hash_eq_74
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_74
                                                                    (delay
                                                                    [(lam adatum_f_121
                                                                    [(lam adatum_f_124
                                                                    [(lam adatum_nil_108
                                                                    [(lam adatum_l_125
                                                                    [(lam adatum_l_126
                                                                    [(lam adatum_l_127
                                                                    [(lam adatum_l_128
                                                                    [(lam adatum_l_129
                                                                    [(lam adatum_l_130
                                                                    [(lam adatum_l_131
                                                                    [(lam adatum_l_132
                                                                    [(lam adatum_l_133
                                                                    [(lam adatum_l_134
                                                                    [(lam adatum_l_135
                                                                    [(lam adatum_exp_111
                                                                    [(lam pair_155
                                                                    [(lam txfields_149
                                                                    [(lam tl_150
                                                                    [(lam tl_151
                                                                    [(lam outputs_d_100
                                                                    [(lam outputs_l_101
                                                                    [(lam txout_102
                                                                    [(lam pair_144
                                                                    [(lam outfields_103
                                                                    [(lam tl_139
                                                                    [(lam tl_140
                                                                    [(lam outdatum_104
                                                                    [(lam dpair_105
                                                                    [(lam dfields_106
                                                                    [(lam adatum_107
                                                                    [(lam eq_112
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_112
                                                                    (delay
                                                                    [(lam WS_UNDERLYING_AT_OUT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_272
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_272
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_UNDERLYING_AT_OUT
                                                                    WS_NEW_UNDERLYING]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_ACTUAL_MINT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_326
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_326
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_MINT
                                                                    WS_EXPECTED_MINT_uw_416]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam voa_outer_p_289
                                                                    [(lam lookup_fn_309
                                                                    [lookup_fn_309
                                                                    voa_outer_p_289])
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
                                                                    (lam lookup_lst_310
                                                                    [(lam lookup_empty_311
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_311
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_312
                                                                    [(lam lookup_key_313
                                                                    [(lam lookup_match_314
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_314
                                                                    (delay
                                                                    [(lam voa_inner_m_290
                                                                    [(lam voa_inner_p_291
                                                                    [(lam lookup_fn_295
                                                                    [lookup_fn_295
                                                                    voa_inner_p_291])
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
                                                                    (lam lookup_lst_296
                                                                    [(lam lookup_empty_297
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_297
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_298
                                                                    [(lam lookup_key_299
                                                                    [(lam lookup_match_300
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_300
                                                                    (delay
                                                                    [(lam voa_amount_d_292
                                                                    [(builtin unIData)
                                                                    voa_amount_d_292])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_298]])
                                                                    (delay
                                                                    [(lam lookup_tail_301
                                                                    [lookup_self
                                                                    lookup_tail_301])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_296]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_299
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
                                                                    POSITION_DATUM]]]]]]]]]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_298]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_296]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_296]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_290]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_312]])
                                                                    (delay
                                                                    [(lam lookup_tail_315
                                                                    [lookup_self
                                                                    lookup_tail_315])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_310]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_313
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
                                                                    POSITION_DATUM]]]]]]]]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_312]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_310]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_310]]))]])
                                                                    [(lam pair_286
                                                                    [(lam txfields_276
                                                                    [(lam tl_277
                                                                    [(lam tl_278
                                                                    [(lam tl_279
                                                                    [(lam tl_280
                                                                    [(lam vom_mint_d_273
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_273])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_280]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_279]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_278]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_277]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_276]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_286]])
                                                                    [(builtin unConstrData)
                                                                    POSITION_CONTEXT]]]])]))
                                                                    [(lam pair_265
                                                                    [(lam txfields_259
                                                                    [(lam tl_260
                                                                    [(lam tl_261
                                                                    [(lam sov_outs_d_173
                                                                    [(lam sov_outs_l_174
                                                                    [(lam sov_walker_175
                                                                    [sov_walker_175
                                                                    sov_outs_l_174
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
                                                                    (lam sov_self_176
                                                                    (lam sov_lst_177
                                                                    (lam sov_acc_178
                                                                    [(lam sov_empty_197
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_197
                                                                    (delay
                                                                    sov_acc_178)
                                                                    (delay
                                                                    [(lam sov_head_183
                                                                    [(lam pair_254
                                                                    [(lam sov_toflds_184
                                                                    [(lam sov_addr_185
                                                                    [(lam pair_250
                                                                    [(lam sov_aflds_186
                                                                    [(lam sov_cred_187
                                                                    [(lam sov_cpair_188
                                                                    [(lam sov_ctag_189
                                                                    [(lam sov_isscr_198
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_198
                                                                    (delay
                                                                    [(lam sov_cflds_190
                                                                    [(lam sov_ahash_191
                                                                    [(lam sov_hashe_199
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_199
                                                                    (delay
                                                                    [(lam tl_240
                                                                    [(lam sov_val_192
                                                                    [(lam sov_outer_193
                                                                    [(lam sov_amt_194
                                                                    [(lam sov_acc1_195
                                                                    [(lam sov_tail_196
                                                                    [sov_self_176
                                                                    sov_tail_196
                                                                    sov_acc1_195])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_177]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_178
                                                                    sov_amt_194]])
                                                                    [(lam lookup_fn_226
                                                                    [lookup_fn_226
                                                                    sov_outer_193])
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
                                                                    (lam lookup_lst_227
                                                                    [(lam lookup_empty_228
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_228
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_229
                                                                    [(lam lookup_key_230
                                                                    [(lam lookup_match_231
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_231
                                                                    (delay
                                                                    [(lam voa_inner_m_207
                                                                    [(lam voa_inner_p_208
                                                                    [(lam lookup_fn_212
                                                                    [lookup_fn_212
                                                                    voa_inner_p_208])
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
                                                                    (lam lookup_lst_213
                                                                    [(lam lookup_empty_214
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_214
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_215
                                                                    [(lam lookup_key_216
                                                                    [(lam lookup_match_217
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_217
                                                                    (delay
                                                                    [(lam voa_amount_d_209
                                                                    [(builtin unIData)
                                                                    voa_amount_d_209])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_215]])
                                                                    (delay
                                                                    [(lam lookup_tail_218
                                                                    [lookup_self
                                                                    lookup_tail_218])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_213]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_216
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
                                                                    POSITION_DATUM]]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_215]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_213]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_213]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_207]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_229]])
                                                                    (delay
                                                                    [(lam lookup_tail_232
                                                                    [lookup_self
                                                                    lookup_tail_232])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_227]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_230
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_DATUM]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_229]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_227]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_227]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_192]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_240]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_184]])
                                                                    (delay
                                                                    [(lam sov_tail_196
                                                                    [sov_self_176
                                                                    sov_tail_196
                                                                    sov_acc_178])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_177]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_191
                                                                    POSITION_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_190]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_188]])
                                                                    (delay
                                                                    [(lam sov_tail_196
                                                                    [sov_self_176
                                                                    sov_tail_196
                                                                    sov_acc_178])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_177]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_189
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_188]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_187]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_186]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_250]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_185]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_184]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_254]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_183]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_177]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_177]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_173]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_261]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_260]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_259]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_265]])
                                                                    [(builtin unConstrData)
                                                                    POSITION_CONTEXT]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_107
                                                                    adatum_exp_111]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_106]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_105]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_104]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_140]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_139]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_103]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_144]])
                                                                    [(builtin unConstrData)
                                                                    txout_102]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_101]])
                                                                    [(builtin unListData)
                                                                    outputs_d_100]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_151]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_150]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_149]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_155]])
                                                                    [(builtin unConstrData)
                                                                    POSITION_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_135]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_DATUM]]]
                                                                    adatum_l_134]])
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
                                                                    POSITION_DATUM]]]]
                                                                    adatum_l_133]])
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
                                                                    POSITION_DATUM]]]]]
                                                                    adatum_l_132]])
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
                                                                    POSITION_DATUM]]]]]]
                                                                    adatum_l_131]])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_DATUM]]]]]]]
                                                                    adatum_l_130]])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_DATUM]]]]]]]]
                                                                    adatum_l_129]])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_DATUM]]]]]]]]]
                                                                    adatum_l_128]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_121
                                                                    adatum_l_127]])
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
                                                                    POSITION_DATUM]]]]]]]]]]]
                                                                    adatum_l_126]])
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
                                                                    POSITION_DATUM]]]]]]]]]]]]
                                                                    adatum_l_125]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_124
                                                                    adatum_nil_108]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_SUPPLY]])
                                                                    [(builtin iData)
                                                                    WS_NEW_UNDERLYING]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_72
                                                                    POSITION_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_71]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_69]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_70
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_69]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_68]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_67]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_66]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_65]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_64]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_86]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_63]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_62]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_61]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_93]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_92]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_91]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_97]])
                                                                    [(builtin unConstrData)
                                                                    POSITION_CONTEXT]])]))
                                                                    [(lam pair_52
                                                                    [(lam txfields_46
                                                                    [(lam tl_47
                                                                    [(lam tl_48
                                                                    [(lam cto_outs_d_1
                                                                    [(lam cto_outs_l_2
                                                                    [(lam cto_walker_3
                                                                    [cto_walker_3
                                                                    cto_outs_l_2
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
                                                                    (lam cto_self_4
                                                                    (lam cto_lst_5
                                                                    (lam cto_acc_6
                                                                    [(lam cto_empty_20
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_20
                                                                    (delay
                                                                    cto_acc_6)
                                                                    (delay
                                                                    [(lam cto_head_9
                                                                    [(lam pair_41
                                                                    [(lam cto_toflds_10
                                                                    [(lam cto_addr_11
                                                                    [(lam pair_37
                                                                    [(lam cto_aflds_12
                                                                    [(lam cto_cred_13
                                                                    [(lam cto_cpair_14
                                                                    [(lam cto_ctag_15
                                                                    [(lam cto_isscr_21
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_21
                                                                    (delay
                                                                    [(lam cto_cflds_16
                                                                    [(lam cto_hash_17
                                                                    [(lam cto_hashe_22
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_22
                                                                    (delay
                                                                    [(lam cto_acc1_18
                                                                    [(lam cto_tail_19
                                                                    [cto_self_4
                                                                    cto_tail_19
                                                                    cto_acc1_18])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_5]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_6
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_19
                                                                    [cto_self_4
                                                                    cto_tail_19
                                                                    cto_acc_6])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_5]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_17
                                                                    POSITION_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_16]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_14]])
                                                                    (delay
                                                                    [(lam cto_tail_19
                                                                    [cto_self_4
                                                                    cto_tail_19
                                                                    cto_acc_6])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_5]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_15
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_14]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_13]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_12]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_37]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_11]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_10]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_41]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_9]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_5]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_5]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_1]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_48]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_47]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_46]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_52]])
                                                                    [(builtin unConstrData)
                                                                    POSITION_CONTEXT]]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_REDEEMER]]]]]])
                                                                    [(lam x_409_int_412
                                                                    [(lam y_410_int_413
                                                                    [(builtin addInteger)
                                                                    x_409_int_412
                                                                    y_410_int_413])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_REDEEMER]]]]]])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_DATUM]]]]]]]]]]]]]]]])
                                                                    [(lam x_401_int_404
                                                                    [(lam y_402_int_405
                                                                    [(builtin addInteger)
                                                                    x_401_int_404
                                                                    y_402_int_405])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_REDEEMER]]]]]])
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
                                                                    POSITION_DATUM]]]]]]]]]]]]])
                                                                    [(lam pair_397
                                                                    [(lam txfields_379
                                                                    [(lam tl_380
                                                                    [(lam tl_381
                                                                    [(lam tl_382
                                                                    [(lam tl_383
                                                                    [(lam tl_384
                                                                    [(lam tl_385
                                                                    [(lam tl_386
                                                                    [(lam tl_387
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_369
                                                                    [check_sig_369
                                                                    sig_list
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_DATUM]]]])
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
                                                                    (lam sigs_367
                                                                    (lam pkh_368
                                                                    [(lam empty_371
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_371
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_373
                                                                    [(lam match_375
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_375
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_377
                                                                    [self
                                                                    rest_377
                                                                    pkh_368])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_367]])]))
                                                                    [(builtin equalsData)
                                                                    sig_373
                                                                    pkh_368]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_367]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_367]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_387]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_386]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_385]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_384]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_383]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_382]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_381]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_380]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_379]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_397]])
                                                                    [(builtin unConstrData)
                                                                    POSITION_CONTEXT]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin lessThanInteger)
                                                                    time_range_end
                                                                    expiry_334_int_335]])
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
                                                                    POSITION_DATUM]]]]]]]]]]])
                                                                    [(builtin unIData)
                                                                    time_val_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    time_ext_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_ext_pair]])
                                                                    [(builtin unConstrData)
                                                                    time_ext_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    time_ub_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_ub_pair]])
                                                                    [(builtin unConstrData)
                                                                    time_ub_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    time_ub_tail]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    time_vr_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_vr_pair]])
                                                                    [(builtin unConstrData)
                                                                    time_vr_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_356]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_355]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_354]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_353]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_352]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_351]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_350]])
                                                                   [(force
                                                                    (builtin tailList))
                                                                    time_ctx_fields]])
                                                                [(force
                                                                   (force
                                                                    (builtin sndPair)))
                                                                  time_ctx_pair]])
                                                             [(builtin unConstrData)
                                                               POSITION_CONTEXT]])]))
                                                   (delay
                                                     (force
                                                       [(force
                                                          (builtin ifThenElse))
                                                         [(lam cc_unwrapped_881
                                                            [(builtin equalsInteger)
                                                              cc_unwrapped_881
                                                              (con integer 1)])
                                                           [(builtin unIData)
                                                             [(force
                                                                (builtin headList))
                                                               [(force
                                                                  (force
                                                                    (builtin sndPair)))
                                                                 [(builtin unConstrData)
                                                                   POSITION_REDEEMER]]]]]
                                                         (delay
                                                           (force
                                                             [(force
                                                                (builtin ifThenElse))
                                                               [(lam x_419_int_423
                                                                  [(lam gt_result_424
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_424
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    x_419_int_423]])
                                                                 [(builtin unIData)
                                                                   [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_REDEEMER]]]]]]
                                                               (delay (error))
                                                               (delay
                                                                 (force
                                                                   [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_426_int_430
                                                                    [(lam y_427_int_431
                                                                    [(builtin lessThanInteger)
                                                                    y_427_int_431
                                                                    x_426_int_430])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_DATUM]]]]]]]]]]]]]]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_REDEEMER]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_434_int_438
                                                                    [(lam y_435_int_439
                                                                    [(builtin lessThanInteger)
                                                                    y_435_int_439
                                                                    x_434_int_438])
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
                                                                    POSITION_DATUM]]]]]]]]]]]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_REDEEMER]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam time_ctx_pair
                                                                    [(lam time_ctx_fields
                                                                    [(lam tl_458
                                                                    [(lam tl_459
                                                                    [(lam tl_460
                                                                    [(lam tl_461
                                                                    [(lam tl_462
                                                                    [(lam tl_463
                                                                    [(lam tl_464
                                                                    [(lam time_vr_data
                                                                    [(lam time_vr_pair
                                                                    [(lam time_vr_fields
                                                                    [(lam time_ub_tail
                                                                    [(lam time_ub_data
                                                                    [(lam time_ub_pair
                                                                    [(lam time_ub_fields
                                                                    [(lam time_ext_data
                                                                    [(lam time_ext_pair
                                                                    [(lam time_ext_fields
                                                                    [(lam time_val_data
                                                                    [(lam time_range_end
                                                                    [(lam expiry_442_int_443
                                                                    [(lam time_valid_445
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    time_valid_445
                                                                    (delay
                                                                    [(lam WS_STRIKE_OWED
                                                                    [(lam WS_WRITER_RECV_STRIKE
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin lessThanInteger)
                                                                    WS_WRITER_RECV_STRIKE
                                                                    WS_STRIKE_OWED]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_WRITER_RECV_UNDERL
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_678_int_681
                                                                    [(builtin lessThanInteger)
                                                                    WS_WRITER_RECV_UNDERL
                                                                    y_678_int_681])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_REDEEMER]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_NEW_UNDERLYING
                                                                    [(lam WS_NEW_SUPPLY
                                                                    [(lam WS_EXPECTED_MINT
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_59
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_59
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
                                                                    [(lam pair_97
                                                                    [(lam txfields_91
                                                                    [(lam tl_92
                                                                    [(lam tl_93
                                                                    [(lam ash_outs_d_61
                                                                    [(lam ash_outs_l_62
                                                                    [(lam ash_out_63
                                                                    [(lam pair_86
                                                                    [(lam ash_out_fields_64
                                                                    [(lam ash_addr_65
                                                                    [(lam ash_addr_pair_66
                                                                    [(lam ash_addr_fields_67
                                                                    [(lam ash_pc_68
                                                                    [(lam ash_pc_pair_69
                                                                    [(lam ash_pc_tag_70
                                                                    [(lam ash_is_script_73
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_73
                                                                    (delay
                                                                    [(lam ash_pc_fields_71
                                                                    [(lam ash_hash_72
                                                                    [(lam ash_hash_eq_74
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_74
                                                                    (delay
                                                                    [(lam adatum_f_121
                                                                    [(lam adatum_f_124
                                                                    [(lam adatum_nil_108
                                                                    [(lam adatum_l_125
                                                                    [(lam adatum_l_126
                                                                    [(lam adatum_l_127
                                                                    [(lam adatum_l_128
                                                                    [(lam adatum_l_129
                                                                    [(lam adatum_l_130
                                                                    [(lam adatum_l_131
                                                                    [(lam adatum_l_132
                                                                    [(lam adatum_l_133
                                                                    [(lam adatum_l_134
                                                                    [(lam adatum_l_135
                                                                    [(lam adatum_exp_111
                                                                    [(lam pair_155
                                                                    [(lam txfields_149
                                                                    [(lam tl_150
                                                                    [(lam tl_151
                                                                    [(lam outputs_d_100
                                                                    [(lam outputs_l_101
                                                                    [(lam txout_102
                                                                    [(lam pair_144
                                                                    [(lam outfields_103
                                                                    [(lam tl_139
                                                                    [(lam tl_140
                                                                    [(lam outdatum_104
                                                                    [(lam dpair_105
                                                                    [(lam dfields_106
                                                                    [(lam adatum_107
                                                                    [(lam eq_112
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_112
                                                                    (delay
                                                                    [(lam WS_UNDERLYING_AT_OUT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_272
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_272
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_UNDERLYING_AT_OUT
                                                                    WS_NEW_UNDERLYING]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_ACTUAL_MINT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_326
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_326
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_MINT
                                                                    WS_EXPECTED_MINT]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam voa_outer_p_289
                                                                    [(lam lookup_fn_309
                                                                    [lookup_fn_309
                                                                    voa_outer_p_289])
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
                                                                    (lam lookup_lst_310
                                                                    [(lam lookup_empty_311
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_311
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_312
                                                                    [(lam lookup_key_313
                                                                    [(lam lookup_match_314
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_314
                                                                    (delay
                                                                    [(lam voa_inner_m_290
                                                                    [(lam voa_inner_p_291
                                                                    [(lam lookup_fn_295
                                                                    [lookup_fn_295
                                                                    voa_inner_p_291])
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
                                                                    (lam lookup_lst_296
                                                                    [(lam lookup_empty_297
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_297
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_298
                                                                    [(lam lookup_key_299
                                                                    [(lam lookup_match_300
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_300
                                                                    (delay
                                                                    [(lam voa_amount_d_292
                                                                    [(builtin unIData)
                                                                    voa_amount_d_292])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_298]])
                                                                    (delay
                                                                    [(lam lookup_tail_301
                                                                    [lookup_self
                                                                    lookup_tail_301])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_296]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_299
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
                                                                    POSITION_DATUM]]]]]]]]]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_298]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_296]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_296]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_290]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_312]])
                                                                    (delay
                                                                    [(lam lookup_tail_315
                                                                    [lookup_self
                                                                    lookup_tail_315])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_310]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_313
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
                                                                    POSITION_DATUM]]]]]]]]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_312]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_310]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_310]]))]])
                                                                    [(lam pair_286
                                                                    [(lam txfields_276
                                                                    [(lam tl_277
                                                                    [(lam tl_278
                                                                    [(lam tl_279
                                                                    [(lam tl_280
                                                                    [(lam vom_mint_d_273
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_273])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_280]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_279]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_278]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_277]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_276]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_286]])
                                                                    [(builtin unConstrData)
                                                                    POSITION_CONTEXT]]]])]))
                                                                    [(lam pair_265
                                                                    [(lam txfields_259
                                                                    [(lam tl_260
                                                                    [(lam tl_261
                                                                    [(lam sov_outs_d_173
                                                                    [(lam sov_outs_l_174
                                                                    [(lam sov_walker_175
                                                                    [sov_walker_175
                                                                    sov_outs_l_174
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
                                                                    (lam sov_self_176
                                                                    (lam sov_lst_177
                                                                    (lam sov_acc_178
                                                                    [(lam sov_empty_197
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_197
                                                                    (delay
                                                                    sov_acc_178)
                                                                    (delay
                                                                    [(lam sov_head_183
                                                                    [(lam pair_254
                                                                    [(lam sov_toflds_184
                                                                    [(lam sov_addr_185
                                                                    [(lam pair_250
                                                                    [(lam sov_aflds_186
                                                                    [(lam sov_cred_187
                                                                    [(lam sov_cpair_188
                                                                    [(lam sov_ctag_189
                                                                    [(lam sov_isscr_198
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_198
                                                                    (delay
                                                                    [(lam sov_cflds_190
                                                                    [(lam sov_ahash_191
                                                                    [(lam sov_hashe_199
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_199
                                                                    (delay
                                                                    [(lam tl_240
                                                                    [(lam sov_val_192
                                                                    [(lam sov_outer_193
                                                                    [(lam sov_amt_194
                                                                    [(lam sov_acc1_195
                                                                    [(lam sov_tail_196
                                                                    [sov_self_176
                                                                    sov_tail_196
                                                                    sov_acc1_195])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_177]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_178
                                                                    sov_amt_194]])
                                                                    [(lam lookup_fn_226
                                                                    [lookup_fn_226
                                                                    sov_outer_193])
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
                                                                    (lam lookup_lst_227
                                                                    [(lam lookup_empty_228
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_228
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_229
                                                                    [(lam lookup_key_230
                                                                    [(lam lookup_match_231
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_231
                                                                    (delay
                                                                    [(lam voa_inner_m_207
                                                                    [(lam voa_inner_p_208
                                                                    [(lam lookup_fn_212
                                                                    [lookup_fn_212
                                                                    voa_inner_p_208])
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
                                                                    (lam lookup_lst_213
                                                                    [(lam lookup_empty_214
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_214
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_215
                                                                    [(lam lookup_key_216
                                                                    [(lam lookup_match_217
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_217
                                                                    (delay
                                                                    [(lam voa_amount_d_209
                                                                    [(builtin unIData)
                                                                    voa_amount_d_209])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_215]])
                                                                    (delay
                                                                    [(lam lookup_tail_218
                                                                    [lookup_self
                                                                    lookup_tail_218])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_213]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_216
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
                                                                    POSITION_DATUM]]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_215]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_213]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_213]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_207]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_229]])
                                                                    (delay
                                                                    [(lam lookup_tail_232
                                                                    [lookup_self
                                                                    lookup_tail_232])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_227]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_230
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_DATUM]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_229]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_227]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_227]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_192]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_240]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_184]])
                                                                    (delay
                                                                    [(lam sov_tail_196
                                                                    [sov_self_176
                                                                    sov_tail_196
                                                                    sov_acc_178])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_177]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_191
                                                                    POSITION_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_190]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_188]])
                                                                    (delay
                                                                    [(lam sov_tail_196
                                                                    [sov_self_176
                                                                    sov_tail_196
                                                                    sov_acc_178])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_177]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_189
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_188]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_187]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_186]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_250]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_185]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_184]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_254]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_183]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_177]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_177]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_173]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_261]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_260]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_259]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_265]])
                                                                    [(builtin unConstrData)
                                                                    POSITION_CONTEXT]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_107
                                                                    adatum_exp_111]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_106]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_105]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_104]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_140]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_139]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_103]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_144]])
                                                                    [(builtin unConstrData)
                                                                    txout_102]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_101]])
                                                                    [(builtin unListData)
                                                                    outputs_d_100]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_151]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_150]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_149]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_155]])
                                                                    [(builtin unConstrData)
                                                                    POSITION_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_135]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_DATUM]]]
                                                                    adatum_l_134]])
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
                                                                    POSITION_DATUM]]]]
                                                                    adatum_l_133]])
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
                                                                    POSITION_DATUM]]]]]
                                                                    adatum_l_132]])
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
                                                                    POSITION_DATUM]]]]]]
                                                                    adatum_l_131]])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_DATUM]]]]]]]
                                                                    adatum_l_130]])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_DATUM]]]]]]]]
                                                                    adatum_l_129]])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_DATUM]]]]]]]]]
                                                                    adatum_l_128]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_121
                                                                    adatum_l_127]])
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
                                                                    POSITION_DATUM]]]]]]]]]]]
                                                                    adatum_l_126]])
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
                                                                    POSITION_DATUM]]]]]]]]]]]]
                                                                    adatum_l_125]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_124
                                                                    adatum_nil_108]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_SUPPLY]])
                                                                    [(builtin iData)
                                                                    WS_NEW_UNDERLYING]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_72
                                                                    POSITION_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_71]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_69]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_70
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_69]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_68]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_67]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_66]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_65]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_64]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_86]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_63]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_62]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_61]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_93]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_92]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_91]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_97]])
                                                                    [(builtin unConstrData)
                                                                    POSITION_CONTEXT]])]))
                                                                    [(lam pair_52
                                                                    [(lam txfields_46
                                                                    [(lam tl_47
                                                                    [(lam tl_48
                                                                    [(lam cto_outs_d_1
                                                                    [(lam cto_outs_l_2
                                                                    [(lam cto_walker_3
                                                                    [cto_walker_3
                                                                    cto_outs_l_2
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
                                                                    (lam cto_self_4
                                                                    (lam cto_lst_5
                                                                    (lam cto_acc_6
                                                                    [(lam cto_empty_20
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_20
                                                                    (delay
                                                                    cto_acc_6)
                                                                    (delay
                                                                    [(lam cto_head_9
                                                                    [(lam pair_41
                                                                    [(lam cto_toflds_10
                                                                    [(lam cto_addr_11
                                                                    [(lam pair_37
                                                                    [(lam cto_aflds_12
                                                                    [(lam cto_cred_13
                                                                    [(lam cto_cpair_14
                                                                    [(lam cto_ctag_15
                                                                    [(lam cto_isscr_21
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_21
                                                                    (delay
                                                                    [(lam cto_cflds_16
                                                                    [(lam cto_hash_17
                                                                    [(lam cto_hashe_22
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_22
                                                                    (delay
                                                                    [(lam cto_acc1_18
                                                                    [(lam cto_tail_19
                                                                    [cto_self_4
                                                                    cto_tail_19
                                                                    cto_acc1_18])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_5]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_6
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_19
                                                                    [cto_self_4
                                                                    cto_tail_19
                                                                    cto_acc_6])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_5]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_17
                                                                    POSITION_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_16]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_14]])
                                                                    (delay
                                                                    [(lam cto_tail_19
                                                                    [cto_self_4
                                                                    cto_tail_19
                                                                    cto_acc_6])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_5]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_15
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_14]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_13]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_12]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_37]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_11]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_10]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_41]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_9]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_5]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_5]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_1]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_48]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_47]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_46]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_52]])
                                                                    [(builtin unConstrData)
                                                                    POSITION_CONTEXT]]])
                                                                    [(lam y_701_int_703
                                                                    [(builtin subtractInteger)
                                                                    (con integer 0)
                                                                    y_701_int_703])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_REDEEMER]]]]]]])
                                                                    [(lam x_692_int_695
                                                                    [(lam y_693_int_696
                                                                    [(builtin subtractInteger)
                                                                    x_692_int_695
                                                                    y_693_int_696])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_REDEEMER]]]]]])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_DATUM]]]]]]]]]]]]]]]])
                                                                    [(lam x_684_int_687
                                                                    [(lam y_685_int_688
                                                                    [(builtin subtractInteger)
                                                                    x_684_int_687
                                                                    y_685_int_688])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_REDEEMER]]]]]])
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
                                                                    POSITION_DATUM]]]]]]]]]]]]])]))
                                                                    [(lam pair_674
                                                                    [(lam txfields_668
                                                                    [(lam tl_669
                                                                    [(lam tl_670
                                                                    [(lam vpp_outs_d_582
                                                                    [(lam vpp_outs_l_583
                                                                    [(lam vpp_walker_584
                                                                    [vpp_walker_584
                                                                    vpp_outs_l_583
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
                                                                    (lam vpp_self_585
                                                                    (lam vpp_lst_586
                                                                    (lam vpp_acc_587
                                                                    [(lam vpp_empty_606
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_empty_606
                                                                    (delay
                                                                    vpp_acc_587)
                                                                    (delay
                                                                    [(lam vpp_head_592
                                                                    [(lam pair_663
                                                                    [(lam vpp_oflds_593
                                                                    [(lam vpp_addr_594
                                                                    [(lam pair_659
                                                                    [(lam vpp_aflds_595
                                                                    [(lam vpp_cred_596
                                                                    [(lam vpp_cpair_597
                                                                    [(lam vpp_ctag_598
                                                                    [(lam vpp_ispk_607
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_ispk_607
                                                                    (delay
                                                                    [(lam vpp_cflds_599
                                                                    [(lam vpp_apkh_600
                                                                    [(lam vpp_match_608
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_match_608
                                                                    (delay
                                                                    [(lam tl_649
                                                                    [(lam vpp_val_601
                                                                    [(lam vpp_outer_602
                                                                    [(lam vpp_amt_603
                                                                    [(lam vpp_acc1_604
                                                                    [(lam vpp_tail_605
                                                                    [vpp_self_585
                                                                    vpp_tail_605
                                                                    vpp_acc1_604])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_586]])
                                                                    [(builtin addInteger)
                                                                    vpp_acc_587
                                                                    vpp_amt_603]])
                                                                    [(lam lookup_fn_635
                                                                    [lookup_fn_635
                                                                    vpp_outer_602])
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
                                                                    (lam lookup_lst_636
                                                                    [(lam lookup_empty_637
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_637
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_638
                                                                    [(lam lookup_key_639
                                                                    [(lam lookup_match_640
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_640
                                                                    (delay
                                                                    [(lam voa_inner_m_616
                                                                    [(lam voa_inner_p_617
                                                                    [(lam lookup_fn_621
                                                                    [lookup_fn_621
                                                                    voa_inner_p_617])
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
                                                                    (lam lookup_lst_622
                                                                    [(lam lookup_empty_623
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_623
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_624
                                                                    [(lam lookup_key_625
                                                                    [(lam lookup_match_626
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_626
                                                                    (delay
                                                                    [(lam voa_amount_d_618
                                                                    [(builtin unIData)
                                                                    voa_amount_d_618])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_624]])
                                                                    (delay
                                                                    [(lam lookup_tail_627
                                                                    [lookup_self
                                                                    lookup_tail_627])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_622]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_625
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
                                                                    POSITION_DATUM]]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_624]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_622]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_622]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_616]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_638]])
                                                                    (delay
                                                                    [(lam lookup_tail_641
                                                                    [lookup_self
                                                                    lookup_tail_641])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_636]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_639
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_DATUM]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_638]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_636]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_636]]))]]])
                                                                    [(builtin unMapData)
                                                                    vpp_val_601]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_649]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_oflds_593]])
                                                                    (delay
                                                                    [(lam vpp_tail_605
                                                                    [vpp_self_585
                                                                    vpp_tail_605
                                                                    vpp_acc_587])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_586]])]))
                                                                    [(builtin equalsData)
                                                                    vpp_apkh_600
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
                                                                    POSITION_REDEEMER]]]]]]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_cflds_599]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vpp_cpair_597]])
                                                                    (delay
                                                                    [(lam vpp_tail_605
                                                                    [vpp_self_585
                                                                    vpp_tail_605
                                                                    vpp_acc_587])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_586]])]))
                                                                    [(builtin equalsInteger)
                                                                    vpp_ctag_598
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    vpp_cpair_597]])
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_596]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_aflds_595]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_659]])
                                                                    [(builtin unConstrData)
                                                                    vpp_addr_594]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_oflds_593]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_663]])
                                                                    [(builtin unConstrData)
                                                                    vpp_head_592]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_lst_586]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    vpp_lst_586]])))]])
                                                                    [(builtin unListData)
                                                                    vpp_outs_d_582]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_670]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_669]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_668]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_674]])
                                                                    [(builtin unConstrData)
                                                                    POSITION_CONTEXT]]])]))
                                                                    [(lam pair_575
                                                                    [(lam txfields_569
                                                                    [(lam tl_570
                                                                    [(lam tl_571
                                                                    [(lam vpp_outs_d_483
                                                                    [(lam vpp_outs_l_484
                                                                    [(lam vpp_walker_485
                                                                    [vpp_walker_485
                                                                    vpp_outs_l_484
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
                                                                    (lam vpp_self_486
                                                                    (lam vpp_lst_487
                                                                    (lam vpp_acc_488
                                                                    [(lam vpp_empty_507
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_empty_507
                                                                    (delay
                                                                    vpp_acc_488)
                                                                    (delay
                                                                    [(lam vpp_head_493
                                                                    [(lam pair_564
                                                                    [(lam vpp_oflds_494
                                                                    [(lam vpp_addr_495
                                                                    [(lam pair_560
                                                                    [(lam vpp_aflds_496
                                                                    [(lam vpp_cred_497
                                                                    [(lam vpp_cpair_498
                                                                    [(lam vpp_ctag_499
                                                                    [(lam vpp_ispk_508
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_ispk_508
                                                                    (delay
                                                                    [(lam vpp_cflds_500
                                                                    [(lam vpp_apkh_501
                                                                    [(lam vpp_match_509
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_match_509
                                                                    (delay
                                                                    [(lam tl_550
                                                                    [(lam vpp_val_502
                                                                    [(lam vpp_outer_503
                                                                    [(lam vpp_amt_504
                                                                    [(lam vpp_acc1_505
                                                                    [(lam vpp_tail_506
                                                                    [vpp_self_486
                                                                    vpp_tail_506
                                                                    vpp_acc1_505])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_487]])
                                                                    [(builtin addInteger)
                                                                    vpp_acc_488
                                                                    vpp_amt_504]])
                                                                    [(lam lookup_fn_536
                                                                    [lookup_fn_536
                                                                    vpp_outer_503])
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
                                                                    (lam lookup_lst_537
                                                                    [(lam lookup_empty_538
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_538
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_539
                                                                    [(lam lookup_key_540
                                                                    [(lam lookup_match_541
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_541
                                                                    (delay
                                                                    [(lam voa_inner_m_517
                                                                    [(lam voa_inner_p_518
                                                                    [(lam lookup_fn_522
                                                                    [lookup_fn_522
                                                                    voa_inner_p_518])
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
                                                                    (lam lookup_lst_523
                                                                    [(lam lookup_empty_524
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_524
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_525
                                                                    [(lam lookup_key_526
                                                                    [(lam lookup_match_527
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_527
                                                                    (delay
                                                                    [(lam voa_amount_d_519
                                                                    [(builtin unIData)
                                                                    voa_amount_d_519])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_525]])
                                                                    (delay
                                                                    [(lam lookup_tail_528
                                                                    [lookup_self
                                                                    lookup_tail_528])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_523]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_526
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
                                                                    POSITION_DATUM]]]]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_525]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_523]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_523]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_517]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_539]])
                                                                    (delay
                                                                    [(lam lookup_tail_542
                                                                    [lookup_self
                                                                    lookup_tail_542])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_537]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_540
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
                                                                    POSITION_DATUM]]]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_539]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_537]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_537]]))]]])
                                                                    [(builtin unMapData)
                                                                    vpp_val_502]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_550]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_oflds_494]])
                                                                    (delay
                                                                    [(lam vpp_tail_506
                                                                    [vpp_self_486
                                                                    vpp_tail_506
                                                                    vpp_acc_488])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_487]])]))
                                                                    [(builtin equalsData)
                                                                    vpp_apkh_501
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_DATUM]]]]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_cflds_500]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vpp_cpair_498]])
                                                                    (delay
                                                                    [(lam vpp_tail_506
                                                                    [vpp_self_486
                                                                    vpp_tail_506
                                                                    vpp_acc_488])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_487]])]))
                                                                    [(builtin equalsInteger)
                                                                    vpp_ctag_499
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    vpp_cpair_498]])
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_497]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_aflds_496]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_560]])
                                                                    [(builtin unConstrData)
                                                                    vpp_addr_495]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_oflds_494]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_564]])
                                                                    [(builtin unConstrData)
                                                                    vpp_head_493]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_lst_487]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    vpp_lst_487]])))]])
                                                                    [(builtin unListData)
                                                                    vpp_outs_d_483]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_571]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_570]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_569]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_575]])
                                                                    [(builtin unConstrData)
                                                                    POSITION_CONTEXT]]])
                                                                    [(lam x_476_int_479
                                                                    [(lam y_477_int_480
                                                                    [(builtin multiplyInteger)
                                                                    x_476_int_479
                                                                    y_477_int_480])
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
                                                                    POSITION_DATUM]]]]]]]]]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_REDEEMER]]]]]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin lessThanInteger)
                                                                    time_range_end
                                                                    expiry_442_int_443]])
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
                                                                    POSITION_DATUM]]]]]]]]]]])
                                                                    [(builtin unIData)
                                                                    time_val_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    time_ext_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_ext_pair]])
                                                                    [(builtin unConstrData)
                                                                    time_ext_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    time_ub_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_ub_pair]])
                                                                    [(builtin unConstrData)
                                                                    time_ub_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    time_ub_tail]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    time_vr_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_vr_pair]])
                                                                    [(builtin unConstrData)
                                                                    time_vr_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_464]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_463]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_462]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_461]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_460]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_459]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_458]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    time_ctx_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_ctx_pair]])
                                                                    [(builtin unConstrData)
                                                                    POSITION_CONTEXT]])]))]))]))
                                                         (delay
                                                           (force
                                                             [(force
                                                                (builtin ifThenElse))
                                                               [(lam cc_unwrapped_875
                                                                  [(builtin equalsInteger)
                                                                    cc_unwrapped_875
                                                                    (con integer 2)])
                                                                 [(builtin unIData)
                                                                   [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_REDEEMER]]]]]
                                                               (delay
                                                                 [(lam time_ctx_pair
                                                                    [(lam time_ctx_fields
                                                                    [(lam tl_720
                                                                    [(lam tl_721
                                                                    [(lam tl_722
                                                                    [(lam tl_723
                                                                    [(lam tl_724
                                                                    [(lam tl_725
                                                                    [(lam tl_726
                                                                    [(lam time_vr_data
                                                                    [(lam time_vr_pair
                                                                    [(lam time_vr_fields
                                                                    [(lam time_lb_data
                                                                    [(lam time_lb_pair
                                                                    [(lam time_lb_fields
                                                                    [(lam time_ext_data
                                                                    [(lam time_ext_pair
                                                                    [(lam time_ext_fields
                                                                    [(lam time_val_data
                                                                    [(lam time_range_start
                                                                    [(lam deadline_705_int_706
                                                                    [(lam time_valid_708
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    time_valid_708
                                                                    (delay
                                                                    [(lam ignore_871
                                                                    [(lam WS_WRITER_RECV_UNDERL
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_866_int_869
                                                                    [(builtin lessThanInteger)
                                                                    WS_WRITER_RECV_UNDERL
                                                                    y_866_int_869])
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
                                                                    POSITION_DATUM]]]]]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam pair_862
                                                                    [(lam txfields_856
                                                                    [(lam tl_857
                                                                    [(lam tl_858
                                                                    [(lam vpp_outs_d_770
                                                                    [(lam vpp_outs_l_771
                                                                    [(lam vpp_walker_772
                                                                    [vpp_walker_772
                                                                    vpp_outs_l_771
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
                                                                    (lam vpp_self_773
                                                                    (lam vpp_lst_774
                                                                    (lam vpp_acc_775
                                                                    [(lam vpp_empty_794
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_empty_794
                                                                    (delay
                                                                    vpp_acc_775)
                                                                    (delay
                                                                    [(lam vpp_head_780
                                                                    [(lam pair_851
                                                                    [(lam vpp_oflds_781
                                                                    [(lam vpp_addr_782
                                                                    [(lam pair_847
                                                                    [(lam vpp_aflds_783
                                                                    [(lam vpp_cred_784
                                                                    [(lam vpp_cpair_785
                                                                    [(lam vpp_ctag_786
                                                                    [(lam vpp_ispk_795
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_ispk_795
                                                                    (delay
                                                                    [(lam vpp_cflds_787
                                                                    [(lam vpp_apkh_788
                                                                    [(lam vpp_match_796
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_match_796
                                                                    (delay
                                                                    [(lam tl_837
                                                                    [(lam vpp_val_789
                                                                    [(lam vpp_outer_790
                                                                    [(lam vpp_amt_791
                                                                    [(lam vpp_acc1_792
                                                                    [(lam vpp_tail_793
                                                                    [vpp_self_773
                                                                    vpp_tail_793
                                                                    vpp_acc1_792])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_774]])
                                                                    [(builtin addInteger)
                                                                    vpp_acc_775
                                                                    vpp_amt_791]])
                                                                    [(lam lookup_fn_823
                                                                    [lookup_fn_823
                                                                    vpp_outer_790])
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
                                                                    (lam lookup_lst_824
                                                                    [(lam lookup_empty_825
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_825
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_826
                                                                    [(lam lookup_key_827
                                                                    [(lam lookup_match_828
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_828
                                                                    (delay
                                                                    [(lam voa_inner_m_804
                                                                    [(lam voa_inner_p_805
                                                                    [(lam lookup_fn_809
                                                                    [lookup_fn_809
                                                                    voa_inner_p_805])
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
                                                                    (lam lookup_lst_810
                                                                    [(lam lookup_empty_811
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_811
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_812
                                                                    [(lam lookup_key_813
                                                                    [(lam lookup_match_814
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_814
                                                                    (delay
                                                                    [(lam voa_amount_d_806
                                                                    [(builtin unIData)
                                                                    voa_amount_d_806])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_812]])
                                                                    (delay
                                                                    [(lam lookup_tail_815
                                                                    [lookup_self
                                                                    lookup_tail_815])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_810]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_813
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
                                                                    POSITION_DATUM]]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_812]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_810]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_810]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_804]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_826]])
                                                                    (delay
                                                                    [(lam lookup_tail_829
                                                                    [lookup_self
                                                                    lookup_tail_829])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_824]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_827
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_DATUM]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_826]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_824]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_824]]))]]])
                                                                    [(builtin unMapData)
                                                                    vpp_val_789]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_837]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_oflds_781]])
                                                                    (delay
                                                                    [(lam vpp_tail_793
                                                                    [vpp_self_773
                                                                    vpp_tail_793
                                                                    vpp_acc_775])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_774]])]))
                                                                    [(builtin equalsData)
                                                                    vpp_apkh_788
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_DATUM]]]]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_cflds_787]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vpp_cpair_785]])
                                                                    (delay
                                                                    [(lam vpp_tail_793
                                                                    [vpp_self_773
                                                                    vpp_tail_793
                                                                    vpp_acc_775])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_774]])]))
                                                                    [(builtin equalsInteger)
                                                                    vpp_ctag_786
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    vpp_cpair_785]])
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_784]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_aflds_783]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_847]])
                                                                    [(builtin unConstrData)
                                                                    vpp_addr_782]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_oflds_781]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_851]])
                                                                    [(builtin unConstrData)
                                                                    vpp_head_780]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_lst_774]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    vpp_lst_774]])))]])
                                                                    [(builtin unListData)
                                                                    vpp_outs_d_770]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_858]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_857]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_856]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_862]])
                                                                    [(builtin unConstrData)
                                                                    POSITION_CONTEXT]]])
                                                                    [(lam pair_767
                                                                    [(lam txfields_749
                                                                    [(lam tl_750
                                                                    [(lam tl_751
                                                                    [(lam tl_752
                                                                    [(lam tl_753
                                                                    [(lam tl_754
                                                                    [(lam tl_755
                                                                    [(lam tl_756
                                                                    [(lam tl_757
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_739
                                                                    [check_sig_739
                                                                    sig_list
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_DATUM]]]])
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
                                                                    (lam sigs_737
                                                                    (lam pkh_738
                                                                    [(lam empty_741
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_741
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_743
                                                                    [(lam match_745
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_745
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_747
                                                                    [self
                                                                    rest_747
                                                                    pkh_738])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_737]])]))
                                                                    [(builtin equalsData)
                                                                    sig_743
                                                                    pkh_738]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_737]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_737]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_757]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_756]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_755]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_754]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_753]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_752]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_751]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_750]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_749]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_767]])
                                                                    [(builtin unConstrData)
                                                                    POSITION_CONTEXT]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin lessThanInteger)
                                                                    deadline_705_int_706
                                                                    time_range_start]])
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
                                                                    POSITION_DATUM]]]]]]]]]]])
                                                                    [(builtin unIData)
                                                                    time_val_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    time_ext_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_ext_pair]])
                                                                    [(builtin unConstrData)
                                                                    time_ext_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    time_lb_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_lb_pair]])
                                                                    [(builtin unConstrData)
                                                                    time_lb_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    time_vr_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_vr_pair]])
                                                                    [(builtin unConstrData)
                                                                    time_vr_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_726]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_725]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_724]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_723]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_722]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_721]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_720]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    time_ctx_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_ctx_pair]])
                                                                   [(builtin unConstrData)
                                                                    POSITION_CONTEXT]])
                                                               (delay (error))]))]))]))
                                              [(builtin bData)
                                                (con bytestring #abababababababababababababababababababababcafe55555555)]])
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