(program 1.1.0 (lam ctx
  [(lam ORACLE_SCRIPT
    [(lam script_cred_nil_357
      [(lam script_cred_fields_358
        [(lam selected_script_cred_1
          [(lam v3_ctx_pair
            [(lam v3_ctx_tag
              [(lam v3_shape_tag_equal_351
                (force [(force (builtin ifThenElse)) v3_shape_tag_equal_351 (delay [(lam v3_ctx_fields
                    [(lam v3_shape_tail_340
                      [(lam ORACLE_TRANSACTION
                        [(lam v3_shape_tail_341
                          [(lam ORACLE_REDEEMER
                            [(lam v3_shape_tail_342
                              [(lam SCRIPT_INFO
                                [(lam v3_shape_is_null_343
                                  (force [(force (builtin ifThenElse)) v3_shape_is_null_343 (delay [(lam v3_txinfo_pair
                                      [(lam v3_txinfo_tag
                                        [(lam v3_shape_tag_equal_335
                                          (force [(force (builtin ifThenElse)) v3_shape_tag_equal_335 (delay [(lam v3_txinfo_fields
                                              [(lam v3_shape_tail_301
                                                [(lam v3_shape_tail_302
                                                  [(lam v3_shape_tail_303
                                                    [(lam v3_shape_tail_304
                                                      [(lam v3_shape_tail_305
                                                        [(lam v3_shape_tail_306
                                                          [(lam v3_shape_tail_307
                                                            [(lam v3_shape_tail_308
                                                              [(lam v3_shape_tail_309
                                                                [(lam v3_shape_tail_310
                                                                  [(lam v3_shape_tail_311
                                                                    [(lam v3_shape_tail_312
                                                                      [(lam v3_shape_tail_313
                                                                        [(lam v3_shape_tail_314
                                                                          [(lam v3_shape_tail_315
                                                                            [(lam v3_shape_tail_316
                                                                              [(lam v3_shape_is_null_317
                                                                                (force [(force (builtin ifThenElse)) v3_shape_is_null_317 (delay [(lam v3_si_pair
                                                                                    [(lam v3_si_tag
                                                                                      [(lam v3_shape_tag_equal_296
                                                                                        (force [(force (builtin ifThenElse)) v3_shape_tag_equal_296 (delay [(lam v3_si_fields
                                                                                            [(lam v3_shape_tail_288
                                                                                              [(lam v3_shape_tail_289
                                                                                                [(lam v3_maybeDatum
                                                                                                  [(lam v3_shape_is_null_290
                                                                                                    (force [(force (builtin ifThenElse)) v3_shape_is_null_290 (delay [(lam v3_md_pair
                                                                                                        [(lam v3_md_tag
                                                                                                          [(lam v3_shape_tag_equal_283
                                                                                                            (force [(force (builtin ifThenElse)) v3_shape_tag_equal_283 (delay [(lam v3_md_fields
                                                                                                                [(lam v3_shape_tail_278
                                                                                                                  [(lam ORACLE_DATUM
                                                                                                                    [(lam v3_shape_is_null_279
                                                                                                                      (force [(force (builtin ifThenElse)) v3_shape_is_null_279 (delay (force [(force (builtin ifThenElse)) [(lam cc_var_140
                                                                                                                            [(lam cc_unwrapped_141
                                                                                                                              [(builtin equalsInteger) cc_unwrapped_141 (con integer 0)])
                                                                                                                              [(builtin unIData) cc_var_140]])
                                                                                                                            [(force (builtin headList)) [(force (force (builtin sndPair))) [(builtin unConstrData) ORACLE_REDEEMER]]]] (delay [(lam link_fields_cached_oracle_datum_2
                                                                                                                            [(lam link_fields_cached_oracle_redeemer_7
                                                                                                                              (force [(force (builtin ifThenElse)) [(lam boolneg_52
                                                                                                                                  (force [(force (builtin ifThenElse)) boolneg_52 (delay (con bool False)) (delay (con bool True))]))
                                                                                                                                  [(lam fnarg_48
                                                                                                                                    [(lam fnarg_49
                                                                                                                                      [(builtin bls12_381_finalVerify) fnarg_48 fnarg_49])
                                                                                                                                      [(lam fnarg_44
                                                                                                                                        [(lam fnarg_45
                                                                                                                                          [(builtin bls12_381_millerLoop) fnarg_44 fnarg_45])
                                                                                                                                          [(lam fnarg_uw_40
                                                                                                                                            [(builtin bls12_381_G2_hashToGroup) fnarg_uw_40 (con bytestring #424c535f5349475f424c53313233383147325f584d443a5348412d3235365f535357555f524f5f504f505f)])
                                                                                                                                            [(builtin unBData) [(lam link_record_tail_36
                                                                                                                                                [(force (builtin headList)) link_record_tail_36])
                                                                                                                                                [(force (builtin tailList)) link_fields_cached_oracle_redeemer_7]]]]])
                                                                                                                                        [(lam fnarg_uw_32
                                                                                                                                          [(builtin bls12_381_G1_uncompress) fnarg_uw_32])
                                                                                                                                          [(builtin unBData) [(lam link_record_tail_28
                                                                                                                                              [(force (builtin headList)) link_record_tail_28])
                                                                                                                                              [(force (builtin tailList)) link_fields_cached_oracle_datum_2]]]]]])
                                                                                                                                    [(lam fnarg_24
                                                                                                                                      [(lam fnarg_25
                                                                                                                                        [(builtin bls12_381_millerLoop) fnarg_24 fnarg_25])
                                                                                                                                        [(lam fnarg_uw_20
                                                                                                                                          [(builtin bls12_381_G2_uncompress) fnarg_uw_20])
                                                                                                                                          [(builtin unBData) [(lam link_record_tail_14
                                                                                                                                              [(lam link_record_tail_15
                                                                                                                                                [(force (builtin headList)) link_record_tail_15])
                                                                                                                                                [(force (builtin tailList)) link_record_tail_14]])
                                                                                                                                              [(force (builtin tailList)) link_fields_cached_oracle_redeemer_7]]]]])
                                                                                                                                      [(builtin bls12_381_G1_uncompress) (con bytestring #97f1d3a73197d7942695638c4fa9ac0fc3688c4f9774b905a14e3a3f171bac586c55e83ff97a1aeffb3af00adb22c6bb)]]]] (delay (error)) (delay [(lam WS_EXPECTED_APK_uw_57
                                                                                                                                  [(lam WS_EXPECTED_DIGEST
                                                                                                                                    [(lam WS_EXPECTED_COUNT
                                                                                                                                      [(lam WS_OUT_COUNT
                                                                                                                                        (force [(force (builtin ifThenElse)) [(builtin equalsInteger) WS_OUT_COUNT (con integer 1)] (delay [(lam voa_cached_toflds_201
                                                                                                                                            [(lam ash_addr_222
                                                                                                                                              [(lam ash_addr_pair_223
                                                                                                                                                [(lam ash_addr_fields_224
                                                                                                                                                  [(lam ash_pc_225
                                                                                                                                                    [(lam ash_cred_eq_235
                                                                                                                                                      (force [(force (builtin ifThenElse)) ash_cred_eq_235 (delay [(lam adatum_f_252
                                                                                                                                                          [(lam adatum_f_253
                                                                                                                                                            [(lam adatum_f_254
                                                                                                                                                              [(lam adatum_f_255
                                                                                                                                                                [(lam adatum_nil_246
                                                                                                                                                                  [(lam adatum_l_256
                                                                                                                                                                    [(lam adatum_l_257
                                                                                                                                                                      [(lam adatum_l_258
                                                                                                                                                                        [(lam adatum_l_259
                                                                                                                                                                          [(lam adatum_exp_249
                                                                                                                                                                            [(lam tl_263
                                                                                                                                                                              [(lam tl_264
                                                                                                                                                                                [(lam outdatum_242
                                                                                                                                                                                  [(lam dpair_243
                                                                                                                                                                                    [(lam dfields_244
                                                                                                                                                                                      [(lam adatum_245
                                                                                                                                                                                        [(lam eq_250
                                                                                                                                                                                          (force [(force (builtin ifThenElse)) eq_250 (delay (con unit ())) (delay (error))]))
                                                                                                                                                                                          [(builtin equalsData) adatum_245 adatum_exp_249]])
                                                                                                                                                                                        [(force (builtin headList)) dfields_244]])
                                                                                                                                                                                      [(force (force (builtin sndPair))) dpair_243]])
                                                                                                                                                                                    [(builtin unConstrData) outdatum_242]])
                                                                                                                                                                                  [(force (builtin headList)) tl_264]])
                                                                                                                                                                                [(force (builtin tailList)) tl_263]])
                                                                                                                                                                              [(force (builtin tailList)) voa_cached_toflds_201]])
                                                                                                                                                                            [(builtin constrData) (con integer 0) adatum_l_259]])
                                                                                                                                                                          [(force (builtin mkCons)) adatum_f_252 adatum_l_258]])
                                                                                                                                                                        [(force (builtin mkCons)) adatum_f_253 adatum_l_257]])
                                                                                                                                                                      [(force (builtin mkCons)) adatum_f_254 adatum_l_256]])
                                                                                                                                                                    [(force (builtin mkCons)) adatum_f_255 adatum_nil_246]])
                                                                                                                                                                  [(builtin mkNilData) (con unit ())]])
                                                                                                                                                                [(builtin iData) WS_EXPECTED_COUNT]])
                                                                                                                                                              [(builtin bData) WS_EXPECTED_DIGEST]])
                                                                                                                                                            [(builtin bData) WS_EXPECTED_APK_uw_57]])
                                                                                                                                                          [(force (builtin headList)) [(force (force (builtin sndPair))) [(builtin unConstrData) ORACLE_DATUM]]]]) (delay (error))]))
                                                                                                                                                      [(builtin equalsData) ash_pc_225 selected_script_cred_1]])
                                                                                                                                                    [(force (builtin headList)) ash_addr_fields_224]])
                                                                                                                                                  [(force (force (builtin sndPair))) ash_addr_pair_223]])
                                                                                                                                                [(builtin unConstrData) ash_addr_222]])
                                                                                                                                              [(force (builtin headList)) voa_cached_toflds_201]])
                                                                                                                                            [(lam pair_217
                                                                                                                                              [(lam txfields_211
                                                                                                                                                [(lam tl_212
                                                                                                                                                  [(lam tl_213
                                                                                                                                                    [(lam voa_outs_d_202
                                                                                                                                                      [(lam voa_outs_l_203
                                                                                                                                                        [(lam voa_out_204
                                                                                                                                                          [(lam pair_206
                                                                                                                                                            [(force (force (builtin sndPair))) pair_206])
                                                                                                                                                            [(builtin unConstrData) voa_out_204]])
                                                                                                                                                          [(force (builtin headList)) voa_outs_l_203]])
                                                                                                                                                        [(builtin unListData) voa_outs_d_202]])
                                                                                                                                                      [(force (builtin headList)) tl_213]])
                                                                                                                                                    [(force (builtin tailList)) tl_212]])
                                                                                                                                                  [(force (builtin tailList)) txfields_211]])
                                                                                                                                                [(force (force (builtin sndPair))) pair_217]])
                                                                                                                                              [(builtin unConstrData) ORACLE_TRANSACTION]]]) (delay (error))]))
                                                                                                                                        [(lam pair_194
                                                                                                                                          [(lam txfields_188
                                                                                                                                            [(lam tl_189
                                                                                                                                              [(lam tl_190
                                                                                                                                                [(lam cto_outs_d_143
                                                                                                                                                  [(lam cto_outs_l_144
                                                                                                                                                    [(lam cto_walker_145
                                                                                                                                                      [cto_walker_145 cto_outs_l_144 (con integer 0)])
                                                                                                                                                      [(lam f
                                                                                                                                                        [(lam x
                                                                                                                                                          [f (lam v
                                                                                                                                                              [x x v])])
                                                                                                                                                          (lam x
                                                                                                                                                            [f (lam v
                                                                                                                                                                [x x v])])])
                                                                                                                                                        (lam cto_self_146
                                                                                                                                                          (lam cto_lst_147
                                                                                                                                                            (lam cto_acc_148
                                                                                                                                                              [(lam cto_empty_162
                                                                                                                                                                (force [(force (builtin ifThenElse)) cto_empty_162 (delay cto_acc_148) (delay [(lam cto_head_151
                                                                                                                                                                    [(lam pair_183
                                                                                                                                                                      [(lam cto_toflds_152
                                                                                                                                                                        [(lam cto_addr_153
                                                                                                                                                                          [(lam pair_179
                                                                                                                                                                            [(lam cto_aflds_154
                                                                                                                                                                              [(lam cto_cred_155
                                                                                                                                                                                [(lam cto_cpair_156
                                                                                                                                                                                  [(lam cto_ctag_157
                                                                                                                                                                                    [(lam cto_isscr_163
                                                                                                                                                                                      (force [(force (builtin ifThenElse)) cto_isscr_163 (delay [(lam cto_cflds_158
                                                                                                                                                                                          [(lam cto_hash_159
                                                                                                                                                                                            [(lam cto_hashe_164
                                                                                                                                                                                              (force [(force (builtin ifThenElse)) cto_hashe_164 (delay [(lam cto_acc1_160
                                                                                                                                                                                                  [(lam cto_tail_161
                                                                                                                                                                                                    [cto_self_146 cto_tail_161 cto_acc1_160])
                                                                                                                                                                                                    [(force (builtin tailList)) cto_lst_147]])
                                                                                                                                                                                                  [(builtin addInteger) cto_acc_148 (con integer 1)]]) (delay [(lam cto_tail_161
                                                                                                                                                                                                  [cto_self_146 cto_tail_161 cto_acc_148])
                                                                                                                                                                                                  [(force (builtin tailList)) cto_lst_147]])]))
                                                                                                                                                                                              [(builtin equalsData) cto_hash_159 ORACLE_SCRIPT]])
                                                                                                                                                                                            [(force (builtin headList)) cto_cflds_158]])
                                                                                                                                                                                          [(force (force (builtin sndPair))) cto_cpair_156]]) (delay [(lam cto_tail_161
                                                                                                                                                                                          [cto_self_146 cto_tail_161 cto_acc_148])
                                                                                                                                                                                          [(force (builtin tailList)) cto_lst_147]])]))
                                                                                                                                                                                      [(builtin equalsInteger) cto_ctag_157 (con integer 1)]])
                                                                                                                                                                                    [(force (force (builtin fstPair))) cto_cpair_156]])
                                                                                                                                                                                  [(builtin unConstrData) cto_cred_155]])
                                                                                                                                                                                [(force (builtin headList)) cto_aflds_154]])
                                                                                                                                                                              [(force (force (builtin sndPair))) pair_179]])
                                                                                                                                                                            [(builtin unConstrData) cto_addr_153]])
                                                                                                                                                                          [(force (builtin headList)) cto_toflds_152]])
                                                                                                                                                                        [(force (force (builtin sndPair))) pair_183]])
                                                                                                                                                                      [(builtin unConstrData) cto_head_151]])
                                                                                                                                                                    [(force (builtin headList)) cto_lst_147]])]))
                                                                                                                                                                [(force (builtin nullList)) cto_lst_147]])))]])
                                                                                                                                                    [(builtin unListData) cto_outs_d_143]])
                                                                                                                                                  [(force (builtin headList)) tl_190]])
                                                                                                                                                [(force (builtin tailList)) tl_189]])
                                                                                                                                              [(force (builtin tailList)) txfields_188]])
                                                                                                                                            [(force (force (builtin sndPair))) pair_194]])
                                                                                                                                          [(builtin unConstrData) ORACLE_TRANSACTION]]])
                                                                                                                                      [(lam x_68
                                                                                                                                        [(lam x_68_int_71
                                                                                                                                          [(builtin addInteger) x_68_int_71 (con integer 1)])
                                                                                                                                          [(builtin unIData) x_68]])
                                                                                                                                        [(lam link_record_tail_73
                                                                                                                                          [(lam link_record_tail_74
                                                                                                                                            [(lam link_record_tail_75
                                                                                                                                              [(force (builtin headList)) link_record_tail_75])
                                                                                                                                              [(force (builtin tailList)) link_record_tail_74]])
                                                                                                                                            [(force (builtin tailList)) link_record_tail_73]])
                                                                                                                                          [(force (builtin tailList)) link_fields_cached_oracle_datum_2]]]])
                                                                                                                                    [(lam fnarg_uw_63
                                                                                                                                      [(builtin sha2_256) fnarg_uw_63])
                                                                                                                                      [(builtin unBData) [(lam link_record_tail_59
                                                                                                                                          [(force (builtin headList)) link_record_tail_59])
                                                                                                                                          [(force (builtin tailList)) link_fields_cached_oracle_redeemer_7]]]]])
                                                                                                                                  [(builtin unBData) [(lam link_record_tail_53
                                                                                                                                      [(force (builtin headList)) link_record_tail_53])
                                                                                                                                      [(force (builtin tailList)) link_fields_cached_oracle_datum_2]]]])]))
                                                                                                                              [(lam link_record_pair_8
                                                                                                                                [(force (force (builtin sndPair))) link_record_pair_8])
                                                                                                                                [(builtin unConstrData) ORACLE_REDEEMER]]])
                                                                                                                            [(lam link_record_pair_3
                                                                                                                              [(force (force (builtin sndPair))) link_record_pair_3])
                                                                                                                              [(builtin unConstrData) ORACLE_DATUM]]]) (delay (force [(force (builtin ifThenElse)) [(lam cc_var_135
                                                                                                                              [(lam cc_unwrapped_136
                                                                                                                                [(builtin equalsInteger) cc_unwrapped_136 (con integer 1)])
                                                                                                                                [(builtin unIData) cc_var_135]])
                                                                                                                              [(force (builtin headList)) [(force (force (builtin sndPair))) [(builtin unConstrData) ORACLE_REDEEMER]]]] (delay [(lam link_fields_cached_oracle_datum_81
                                                                                                                              [(lam sig_expected_90
                                                                                                                                [(lam pair_110
                                                                                                                                  [(lam txfields_92
                                                                                                                                    [(lam tl_93
                                                                                                                                      [(lam tl_94
                                                                                                                                        [(lam tl_95
                                                                                                                                          [(lam tl_96
                                                                                                                                            [(lam tl_97
                                                                                                                                              [(lam tl_98
                                                                                                                                                [(lam tl_99
                                                                                                                                                  [(lam tl_100
                                                                                                                                                    [(lam sig_data
                                                                                                                                                      [(lam sig_list
                                                                                                                                                        [(lam sig_present_89
                                                                                                                                                          (force [(force (builtin ifThenElse)) sig_present_89 (delay [(lam WS_EXPECTED_APK_uw_113
                                                                                                                                                              [(lam WS_EXPECTED_DIGEST_uw_121
                                                                                                                                                                [(lam WS_EXPECTED_COUNT_uw_131
                                                                                                                                                                  [(lam WS_OUT_COUNT
                                                                                                                                                                    (force [(force (builtin ifThenElse)) [(builtin equalsInteger) WS_OUT_COUNT (con integer 1)] (delay [(lam voa_cached_toflds_201
                                                                                                                                                                        [(lam ash_addr_222
                                                                                                                                                                          [(lam ash_addr_pair_223
                                                                                                                                                                            [(lam ash_addr_fields_224
                                                                                                                                                                              [(lam ash_pc_225
                                                                                                                                                                                [(lam ash_cred_eq_235
                                                                                                                                                                                  (force [(force (builtin ifThenElse)) ash_cred_eq_235 (delay [(lam adatum_f_252
                                                                                                                                                                                      [(lam adatum_f_253
                                                                                                                                                                                        [(lam adatum_f_254
                                                                                                                                                                                          [(lam adatum_f_255
                                                                                                                                                                                            [(lam adatum_nil_246
                                                                                                                                                                                              [(lam adatum_l_256
                                                                                                                                                                                                [(lam adatum_l_257
                                                                                                                                                                                                  [(lam adatum_l_258
                                                                                                                                                                                                    [(lam adatum_l_259
                                                                                                                                                                                                      [(lam adatum_exp_249
                                                                                                                                                                                                        [(lam tl_263
                                                                                                                                                                                                          [(lam tl_264
                                                                                                                                                                                                            [(lam outdatum_242
                                                                                                                                                                                                              [(lam dpair_243
                                                                                                                                                                                                                [(lam dfields_244
                                                                                                                                                                                                                  [(lam adatum_245
                                                                                                                                                                                                                    [(lam eq_250
                                                                                                                                                                                                                      (force [(force (builtin ifThenElse)) eq_250 (delay (con unit ())) (delay (error))]))
                                                                                                                                                                                                                      [(builtin equalsData) adatum_245 adatum_exp_249]])
                                                                                                                                                                                                                    [(force (builtin headList)) dfields_244]])
                                                                                                                                                                                                                  [(force (force (builtin sndPair))) dpair_243]])
                                                                                                                                                                                                                [(builtin unConstrData) outdatum_242]])
                                                                                                                                                                                                              [(force (builtin headList)) tl_264]])
                                                                                                                                                                                                            [(force (builtin tailList)) tl_263]])
                                                                                                                                                                                                          [(force (builtin tailList)) voa_cached_toflds_201]])
                                                                                                                                                                                                        [(builtin constrData) (con integer 0) adatum_l_259]])
                                                                                                                                                                                                      [(force (builtin mkCons)) adatum_f_252 adatum_l_258]])
                                                                                                                                                                                                    [(force (builtin mkCons)) adatum_f_253 adatum_l_257]])
                                                                                                                                                                                                  [(force (builtin mkCons)) adatum_f_254 adatum_l_256]])
                                                                                                                                                                                                [(force (builtin mkCons)) adatum_f_255 adatum_nil_246]])
                                                                                                                                                                                              [(builtin mkNilData) (con unit ())]])
                                                                                                                                                                                            [(builtin iData) WS_EXPECTED_COUNT_uw_131]])
                                                                                                                                                                                          [(builtin bData) WS_EXPECTED_DIGEST_uw_121]])
                                                                                                                                                                                        [(builtin bData) WS_EXPECTED_APK_uw_113]])
                                                                                                                                                                                      [(force (builtin headList)) [(force (force (builtin sndPair))) [(builtin unConstrData) ORACLE_DATUM]]]]) (delay (error))]))
                                                                                                                                                                                  [(builtin equalsData) ash_pc_225 selected_script_cred_1]])
                                                                                                                                                                                [(force (builtin headList)) ash_addr_fields_224]])
                                                                                                                                                                              [(force (force (builtin sndPair))) ash_addr_pair_223]])
                                                                                                                                                                            [(builtin unConstrData) ash_addr_222]])
                                                                                                                                                                          [(force (builtin headList)) voa_cached_toflds_201]])
                                                                                                                                                                        [(lam pair_217
                                                                                                                                                                          [(lam txfields_211
                                                                                                                                                                            [(lam tl_212
                                                                                                                                                                              [(lam tl_213
                                                                                                                                                                                [(lam voa_outs_d_202
                                                                                                                                                                                  [(lam voa_outs_l_203
                                                                                                                                                                                    [(lam voa_out_204
                                                                                                                                                                                      [(lam pair_206
                                                                                                                                                                                        [(force (force (builtin sndPair))) pair_206])
                                                                                                                                                                                        [(builtin unConstrData) voa_out_204]])
                                                                                                                                                                                      [(force (builtin headList)) voa_outs_l_203]])
                                                                                                                                                                                    [(builtin unListData) voa_outs_d_202]])
                                                                                                                                                                                  [(force (builtin headList)) tl_213]])
                                                                                                                                                                                [(force (builtin tailList)) tl_212]])
                                                                                                                                                                              [(force (builtin tailList)) txfields_211]])
                                                                                                                                                                            [(force (force (builtin sndPair))) pair_217]])
                                                                                                                                                                          [(builtin unConstrData) ORACLE_TRANSACTION]]]) (delay (error))]))
                                                                                                                                                                    [(lam pair_194
                                                                                                                                                                      [(lam txfields_188
                                                                                                                                                                        [(lam tl_189
                                                                                                                                                                          [(lam tl_190
                                                                                                                                                                            [(lam cto_outs_d_143
                                                                                                                                                                              [(lam cto_outs_l_144
                                                                                                                                                                                [(lam cto_walker_145
                                                                                                                                                                                  [cto_walker_145 cto_outs_l_144 (con integer 0)])
                                                                                                                                                                                  [(lam f
                                                                                                                                                                                    [(lam x
                                                                                                                                                                                      [f (lam v
                                                                                                                                                                                          [x x v])])
                                                                                                                                                                                      (lam x
                                                                                                                                                                                        [f (lam v
                                                                                                                                                                                            [x x v])])])
                                                                                                                                                                                    (lam cto_self_146
                                                                                                                                                                                      (lam cto_lst_147
                                                                                                                                                                                        (lam cto_acc_148
                                                                                                                                                                                          [(lam cto_empty_162
                                                                                                                                                                                            (force [(force (builtin ifThenElse)) cto_empty_162 (delay cto_acc_148) (delay [(lam cto_head_151
                                                                                                                                                                                                [(lam pair_183
                                                                                                                                                                                                  [(lam cto_toflds_152
                                                                                                                                                                                                    [(lam cto_addr_153
                                                                                                                                                                                                      [(lam pair_179
                                                                                                                                                                                                        [(lam cto_aflds_154
                                                                                                                                                                                                          [(lam cto_cred_155
                                                                                                                                                                                                            [(lam cto_cpair_156
                                                                                                                                                                                                              [(lam cto_ctag_157
                                                                                                                                                                                                                [(lam cto_isscr_163
                                                                                                                                                                                                                  (force [(force (builtin ifThenElse)) cto_isscr_163 (delay [(lam cto_cflds_158
                                                                                                                                                                                                                      [(lam cto_hash_159
                                                                                                                                                                                                                        [(lam cto_hashe_164
                                                                                                                                                                                                                          (force [(force (builtin ifThenElse)) cto_hashe_164 (delay [(lam cto_acc1_160
                                                                                                                                                                                                                              [(lam cto_tail_161
                                                                                                                                                                                                                                [cto_self_146 cto_tail_161 cto_acc1_160])
                                                                                                                                                                                                                                [(force (builtin tailList)) cto_lst_147]])
                                                                                                                                                                                                                              [(builtin addInteger) cto_acc_148 (con integer 1)]]) (delay [(lam cto_tail_161
                                                                                                                                                                                                                              [cto_self_146 cto_tail_161 cto_acc_148])
                                                                                                                                                                                                                              [(force (builtin tailList)) cto_lst_147]])]))
                                                                                                                                                                                                                          [(builtin equalsData) cto_hash_159 ORACLE_SCRIPT]])
                                                                                                                                                                                                                        [(force (builtin headList)) cto_cflds_158]])
                                                                                                                                                                                                                      [(force (force (builtin sndPair))) cto_cpair_156]]) (delay [(lam cto_tail_161
                                                                                                                                                                                                                      [cto_self_146 cto_tail_161 cto_acc_148])
                                                                                                                                                                                                                      [(force (builtin tailList)) cto_lst_147]])]))
                                                                                                                                                                                                                  [(builtin equalsInteger) cto_ctag_157 (con integer 1)]])
                                                                                                                                                                                                                [(force (force (builtin fstPair))) cto_cpair_156]])
                                                                                                                                                                                                              [(builtin unConstrData) cto_cred_155]])
                                                                                                                                                                                                            [(force (builtin headList)) cto_aflds_154]])
                                                                                                                                                                                                          [(force (force (builtin sndPair))) pair_179]])
                                                                                                                                                                                                        [(builtin unConstrData) cto_addr_153]])
                                                                                                                                                                                                      [(force (builtin headList)) cto_toflds_152]])
                                                                                                                                                                                                    [(force (force (builtin sndPair))) pair_183]])
                                                                                                                                                                                                  [(builtin unConstrData) cto_head_151]])
                                                                                                                                                                                                [(force (builtin headList)) cto_lst_147]])]))
                                                                                                                                                                                            [(force (builtin nullList)) cto_lst_147]])))]])
                                                                                                                                                                                [(builtin unListData) cto_outs_d_143]])
                                                                                                                                                                              [(force (builtin headList)) tl_190]])
                                                                                                                                                                            [(force (builtin tailList)) tl_189]])
                                                                                                                                                                          [(force (builtin tailList)) txfields_188]])
                                                                                                                                                                        [(force (force (builtin sndPair))) pair_194]])
                                                                                                                                                                      [(builtin unConstrData) ORACLE_TRANSACTION]]])
                                                                                                                                                                  [(builtin unIData) [(lam link_record_tail_123
                                                                                                                                                                      [(lam link_record_tail_124
                                                                                                                                                                        [(lam link_record_tail_125
                                                                                                                                                                          [(force (builtin headList)) link_record_tail_125])
                                                                                                                                                                          [(force (builtin tailList)) link_record_tail_124]])
                                                                                                                                                                        [(force (builtin tailList)) link_record_tail_123]])
                                                                                                                                                                      [(force (builtin tailList)) link_fields_cached_oracle_datum_81]]]])
                                                                                                                                                                [(builtin unBData) [(lam link_record_tail_115
                                                                                                                                                                    [(lam link_record_tail_116
                                                                                                                                                                      [(force (builtin headList)) link_record_tail_116])
                                                                                                                                                                      [(force (builtin tailList)) link_record_tail_115]])
                                                                                                                                                                    [(force (builtin tailList)) link_fields_cached_oracle_datum_81]]]])
                                                                                                                                                              [(builtin unBData) [(force (builtin headList)) [(force (builtin tailList)) [(force (builtin tailList)) [(force (builtin tailList)) [(force (force (builtin sndPair))) [(builtin unConstrData) ORACLE_REDEEMER]]]]]]]]) (delay (error))]))
                                                                                                                                                          [(lam f
                                                                                                                                                            [(lam x
                                                                                                                                                              [f (lam v
                                                                                                                                                                  [x x v])])
                                                                                                                                                              (lam x
                                                                                                                                                                [f (lam v
                                                                                                                                                                    [x x v])])])
                                                                                                                                                            (lam contains_rec
                                                                                                                                                              (lam elem
                                                                                                                                                                (lam lst
                                                                                                                                                                  (force [(force (builtin ifThenElse)) [(force (builtin nullList)) lst] (delay (con bool False)) (delay (force [(force (builtin ifThenElse)) [(builtin equalsData) elem [(force (builtin headList)) lst]] (delay (con bool True)) (delay [contains_rec elem [(force (builtin tailList)) lst]])]))]))))
                                                                                                                                                            sig_expected_90
                                                                                                                                                            sig_list]])
                                                                                                                                                        [(builtin unListData) sig_data]])
                                                                                                                                                      [(force (builtin headList)) tl_100]])
                                                                                                                                                    [(force (builtin tailList)) tl_99]])
                                                                                                                                                  [(force (builtin tailList)) tl_98]])
                                                                                                                                                [(force (builtin tailList)) tl_97]])
                                                                                                                                              [(force (builtin tailList)) tl_96]])
                                                                                                                                            [(force (builtin tailList)) tl_95]])
                                                                                                                                          [(force (builtin tailList)) tl_94]])
                                                                                                                                        [(force (builtin tailList)) tl_93]])
                                                                                                                                      [(force (builtin tailList)) txfields_92]])
                                                                                                                                    [(force (force (builtin sndPair))) pair_110]])
                                                                                                                                  [(builtin unConstrData) ORACLE_TRANSACTION]])
                                                                                                                                [(force (builtin headList)) link_fields_cached_oracle_datum_81]])
                                                                                                                              [(lam link_record_pair_82
                                                                                                                                [(force (force (builtin sndPair))) link_record_pair_82])
                                                                                                                                [(builtin unConstrData) ORACLE_DATUM]]]) (delay (error))]))])) (delay (error))]))
                                                                                                                      [(force (builtin nullList)) v3_shape_tail_278]])
                                                                                                                    [(force (builtin headList)) v3_md_fields]])
                                                                                                                  [(force (builtin tailList)) v3_md_fields]])
                                                                                                                [(force (force (builtin sndPair))) v3_md_pair]]) (delay (error))]))
                                                                                                            [(builtin equalsInteger) v3_md_tag (con integer 0)]])
                                                                                                          [(force (force (builtin fstPair))) v3_md_pair]])
                                                                                                        [(builtin unConstrData) v3_maybeDatum]]) (delay (error))]))
                                                                                                    [(force (builtin nullList)) v3_shape_tail_289]])
                                                                                                  [(force (builtin headList)) v3_shape_tail_288]])
                                                                                                [(force (builtin tailList)) v3_shape_tail_288]])
                                                                                              [(force (builtin tailList)) v3_si_fields]])
                                                                                            [(force (force (builtin sndPair))) v3_si_pair]]) (delay (error))]))
                                                                                        [(builtin equalsInteger) v3_si_tag (con integer 1)]])
                                                                                      [(force (force (builtin fstPair))) v3_si_pair]])
                                                                                    [(builtin unConstrData) SCRIPT_INFO]]) (delay (error))]))
                                                                                [(force (builtin nullList)) v3_shape_tail_316]])
                                                                              [(force (builtin tailList)) v3_shape_tail_315]])
                                                                            [(force (builtin tailList)) v3_shape_tail_314]])
                                                                          [(force (builtin tailList)) v3_shape_tail_313]])
                                                                        [(force (builtin tailList)) v3_shape_tail_312]])
                                                                      [(force (builtin tailList)) v3_shape_tail_311]])
                                                                    [(force (builtin tailList)) v3_shape_tail_310]])
                                                                  [(force (builtin tailList)) v3_shape_tail_309]])
                                                                [(force (builtin tailList)) v3_shape_tail_308]])
                                                              [(force (builtin tailList)) v3_shape_tail_307]])
                                                            [(force (builtin tailList)) v3_shape_tail_306]])
                                                          [(force (builtin tailList)) v3_shape_tail_305]])
                                                        [(force (builtin tailList)) v3_shape_tail_304]])
                                                      [(force (builtin tailList)) v3_shape_tail_303]])
                                                    [(force (builtin tailList)) v3_shape_tail_302]])
                                                  [(force (builtin tailList)) v3_shape_tail_301]])
                                                [(force (builtin tailList)) v3_txinfo_fields]])
                                              [(force (force (builtin sndPair))) v3_txinfo_pair]]) (delay (error))]))
                                          [(builtin equalsInteger) v3_txinfo_tag (con integer 0)]])
                                        [(force (force (builtin fstPair))) v3_txinfo_pair]])
                                      [(builtin unConstrData) ORACLE_TRANSACTION]]) (delay (error))]))
                                  [(force (builtin nullList)) v3_shape_tail_342]])
                                [(force (builtin headList)) v3_shape_tail_341]])
                              [(force (builtin tailList)) v3_shape_tail_341]])
                            [(force (builtin headList)) v3_shape_tail_340]])
                          [(force (builtin tailList)) v3_shape_tail_340]])
                        [(force (builtin headList)) v3_ctx_fields]])
                      [(force (builtin tailList)) v3_ctx_fields]])
                    [(force (force (builtin sndPair))) v3_ctx_pair]]) (delay (error))]))
                [(builtin equalsInteger) v3_ctx_tag (con integer 0)]])
              [(force (force (builtin fstPair))) v3_ctx_pair]])
            [(builtin unConstrData) ctx]])
          [(builtin constrData) (con integer 1) script_cred_fields_358]])
        [(force (builtin mkCons)) ORACLE_SCRIPT script_cred_nil_357]])
      [(builtin mkNilData) (con unit ())]])
    [(builtin bData) (con bytestring #abababababababababababababababababababababcafe66666666)]]))