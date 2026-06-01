(program 1.1.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam ORACLE_CONTEXT
           [(lam v3_ctx_tail1
              [(lam ORACLE_REDEEMER
                 [(lam v3_ctx_tail2
                    [(lam v3_scriptInfo
                       [(lam v3_si_pair
                          [(lam v3_si_fields
                             [(lam v3_si_tail
                                [(lam v3_maybeDatum
                                   [(lam v3_md_pair
                                      [(lam v3_md_fields
                                         [(lam ORACLE_DATUM
                                            [(lam ORACLE_SCRIPT
                                               (force
                                                 [(force (builtin ifThenElse))
                                                   [(lam cc_unwrapped_88
                                                      [(builtin equalsInteger)
                                                        cc_unwrapped_88
                                                        (con integer 0)])
                                                     [(builtin unIData)
                                                       [(force
                                                          (builtin headList))
                                                         [(force
                                                            (force
                                                              (builtin sndPair)))
                                                           [(builtin unConstrData)
                                                             ORACLE_REDEEMER]]]]]
                                                   (delay
                                                     (force
                                                       [(force
                                                          (builtin ifThenElse))
                                                         [(lam boolneg_27
                                                            (force
                                                              [(force
                                                                 (builtin ifThenElse))
                                                                boolneg_27
                                                                (delay
                                                                  (con bool False))
                                                                (delay
                                                                  (con bool True))]))
                                                           [(lam fnarg_23
                                                              [(lam fnarg_24
                                                                 [(builtin bls12_381_finalVerify)
                                                                   fnarg_23
                                                                   fnarg_24])
                                                                [(lam fnarg_19
                                                                   [(lam fnarg_20
                                                                    [(builtin bls12_381_millerLoop)
                                                                    fnarg_19
                                                                    fnarg_20])
                                                                    [(lam fnarg_uw_15
                                                                    [(builtin bls12_381_G2_hashToGroup)
                                                                    fnarg_uw_15
                                                                    (con bytestring #424c535f5349475f424c53313233383147325f584d443a5348412d3235365f535357555f524f5f504f505f)])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    ORACLE_REDEEMER]]]]]]])
                                                                  [(lam fnarg_uw_11
                                                                    [(builtin bls12_381_G1_uncompress)
                                                                    fnarg_uw_11])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    ORACLE_DATUM]]]]]]]])
                                                             [(lam fnarg_7
                                                                [(lam fnarg_8
                                                                   [(builtin bls12_381_millerLoop)
                                                                    fnarg_7
                                                                    fnarg_8])
                                                                  [(lam fnarg_uw_3
                                                                    [(builtin bls12_381_G2_uncompress)
                                                                    fnarg_uw_3])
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
                                                                    ORACLE_REDEEMER]]]]]]]])
                                                               [(builtin bls12_381_G1_uncompress)
                                                                 (con bytestring #97f1d3a73197d7942695638c4fa9ac0fc3688c4f9774b905a14e3a3f171bac586c55e83ff97a1aeffb3af00adb22c6bb)]]]]
                                                         (delay (error))
                                                         (delay
                                                           [(lam WS_EXPECTED_APK_uw_28
                                                              [(lam WS_EXPECTED_DIGEST
                                                                 [(lam WS_EXPECTED_COUNT
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_148
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_148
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
                                                                    [(lam pair_186
                                                                    [(lam txfields_180
                                                                    [(lam tl_181
                                                                    [(lam tl_182
                                                                    [(lam ash_outs_d_150
                                                                    [(lam ash_outs_l_151
                                                                    [(lam ash_out_152
                                                                    [(lam pair_175
                                                                    [(lam ash_out_fields_153
                                                                    [(lam ash_addr_154
                                                                    [(lam ash_addr_pair_155
                                                                    [(lam ash_addr_fields_156
                                                                    [(lam ash_pc_157
                                                                    [(lam ash_pc_pair_158
                                                                    [(lam ash_pc_tag_159
                                                                    [(lam ash_is_script_162
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_162
                                                                    (delay
                                                                    [(lam ash_pc_fields_160
                                                                    [(lam ash_hash_161
                                                                    [(lam ash_hash_eq_163
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_163
                                                                    (delay
                                                                    [(lam adatum_f_204
                                                                    [(lam adatum_f_205
                                                                    [(lam adatum_f_206
                                                                    [(lam adatum_nil_197
                                                                    [(lam adatum_l_207
                                                                    [(lam adatum_l_208
                                                                    [(lam adatum_l_209
                                                                    [(lam adatum_l_210
                                                                    [(lam adatum_exp_200
                                                                    [(lam pair_230
                                                                    [(lam txfields_224
                                                                    [(lam tl_225
                                                                    [(lam tl_226
                                                                    [(lam outputs_d_189
                                                                    [(lam outputs_l_190
                                                                    [(lam txout_191
                                                                    [(lam pair_219
                                                                    [(lam outfields_192
                                                                    [(lam tl_214
                                                                    [(lam tl_215
                                                                    [(lam outdatum_193
                                                                    [(lam dpair_194
                                                                    [(lam dfields_195
                                                                    [(lam adatum_196
                                                                    [(lam eq_201
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_201
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_196
                                                                    adatum_exp_200]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_195]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_194]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_193]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_215]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_214]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_192]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_219]])
                                                                    [(builtin unConstrData)
                                                                    txout_191]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_190]])
                                                                    [(builtin unListData)
                                                                    outputs_d_189]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_226]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_225]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_224]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_230]])
                                                                    [(builtin unConstrData)
                                                                    ORACLE_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_210]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    ORACLE_DATUM]]]
                                                                    adatum_l_209]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_204
                                                                    adatum_l_208]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_205
                                                                    adatum_l_207]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_206
                                                                    adatum_nil_197]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_EXPECTED_COUNT]])
                                                                    [(builtin bData)
                                                                    WS_EXPECTED_DIGEST]])
                                                                    [(builtin bData)
                                                                    WS_EXPECTED_APK_uw_28]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_161
                                                                    ORACLE_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_160]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_158]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_159
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_158]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_157]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_156]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_155]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_154]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_153]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_175]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_152]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_151]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_150]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_182]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_181]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_180]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_186]])
                                                                    [(builtin unConstrData)
                                                                    ORACLE_CONTEXT]])]))
                                                                    [(lam pair_141
                                                                    [(lam txfields_135
                                                                    [(lam tl_136
                                                                    [(lam tl_137
                                                                    [(lam cto_outs_d_90
                                                                    [(lam cto_outs_l_91
                                                                    [(lam cto_walker_92
                                                                    [cto_walker_92
                                                                    cto_outs_l_91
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
                                                                    (lam cto_self_93
                                                                    (lam cto_lst_94
                                                                    (lam cto_acc_95
                                                                    [(lam cto_empty_109
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_109
                                                                    (delay
                                                                    cto_acc_95)
                                                                    (delay
                                                                    [(lam cto_head_98
                                                                    [(lam pair_130
                                                                    [(lam cto_toflds_99
                                                                    [(lam cto_addr_100
                                                                    [(lam pair_126
                                                                    [(lam cto_aflds_101
                                                                    [(lam cto_cred_102
                                                                    [(lam cto_cpair_103
                                                                    [(lam cto_ctag_104
                                                                    [(lam cto_isscr_110
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_110
                                                                    (delay
                                                                    [(lam cto_cflds_105
                                                                    [(lam cto_hash_106
                                                                    [(lam cto_hashe_111
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_111
                                                                    (delay
                                                                    [(lam cto_acc1_107
                                                                    [(lam cto_tail_108
                                                                    [cto_self_93
                                                                    cto_tail_108
                                                                    cto_acc1_107])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_94]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_95
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_108
                                                                    [cto_self_93
                                                                    cto_tail_108
                                                                    cto_acc_95])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_94]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_106
                                                                    ORACLE_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_105]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_103]])
                                                                    (delay
                                                                    [(lam cto_tail_108
                                                                    [cto_self_93
                                                                    cto_tail_108
                                                                    cto_acc_95])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_94]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_104
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_103]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_102]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_101]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_126]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_100]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_99]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_130]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_98]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_94]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_94]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_90]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_137]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_136]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_135]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_141]])
                                                                    [(builtin unConstrData)
                                                                    ORACLE_CONTEXT]]])
                                                                   [(lam x_35_int_38
                                                                    [(builtin addInteger)
                                                                    x_35_int_38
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
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    ORACLE_DATUM]]]]]]]]])
                                                                [(lam fnarg_uw_30
                                                                   [(builtin sha2_256)
                                                                    fnarg_uw_30])
                                                                  [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    ORACLE_REDEEMER]]]]]]])
                                                             [(builtin unBData)
                                                               [(force
                                                                  (builtin headList))
                                                                 [(force
                                                                    (builtin tailList))
                                                                   [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    ORACLE_DATUM]]]]]])]))
                                                   (delay
                                                     (force
                                                       [(force
                                                          (builtin ifThenElse))
                                                         [(lam cc_unwrapped_83
                                                            [(builtin equalsInteger)
                                                              cc_unwrapped_83
                                                              (con integer 1)])
                                                           [(builtin unIData)
                                                             [(force
                                                                (builtin headList))
                                                               [(force
                                                                  (force
                                                                    (builtin sndPair)))
                                                                 [(builtin unConstrData)
                                                                   ORACLE_REDEEMER]]]]]
                                                         (delay
                                                           [(lam ignore_79
                                                              [(lam WS_EXPECTED_APK_uw_73
                                                                 [(lam WS_EXPECTED_DIGEST_uw_75
                                                                    [(lam WS_EXPECTED_COUNT_uw_77
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_148
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_148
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
                                                                    [(lam pair_186
                                                                    [(lam txfields_180
                                                                    [(lam tl_181
                                                                    [(lam tl_182
                                                                    [(lam ash_outs_d_150
                                                                    [(lam ash_outs_l_151
                                                                    [(lam ash_out_152
                                                                    [(lam pair_175
                                                                    [(lam ash_out_fields_153
                                                                    [(lam ash_addr_154
                                                                    [(lam ash_addr_pair_155
                                                                    [(lam ash_addr_fields_156
                                                                    [(lam ash_pc_157
                                                                    [(lam ash_pc_pair_158
                                                                    [(lam ash_pc_tag_159
                                                                    [(lam ash_is_script_162
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_162
                                                                    (delay
                                                                    [(lam ash_pc_fields_160
                                                                    [(lam ash_hash_161
                                                                    [(lam ash_hash_eq_163
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_163
                                                                    (delay
                                                                    [(lam adatum_f_204
                                                                    [(lam adatum_f_205
                                                                    [(lam adatum_f_206
                                                                    [(lam adatum_nil_197
                                                                    [(lam adatum_l_207
                                                                    [(lam adatum_l_208
                                                                    [(lam adatum_l_209
                                                                    [(lam adatum_l_210
                                                                    [(lam adatum_exp_200
                                                                    [(lam pair_230
                                                                    [(lam txfields_224
                                                                    [(lam tl_225
                                                                    [(lam tl_226
                                                                    [(lam outputs_d_189
                                                                    [(lam outputs_l_190
                                                                    [(lam txout_191
                                                                    [(lam pair_219
                                                                    [(lam outfields_192
                                                                    [(lam tl_214
                                                                    [(lam tl_215
                                                                    [(lam outdatum_193
                                                                    [(lam dpair_194
                                                                    [(lam dfields_195
                                                                    [(lam adatum_196
                                                                    [(lam eq_201
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_201
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_196
                                                                    adatum_exp_200]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_195]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_194]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_193]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_215]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_214]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_192]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_219]])
                                                                    [(builtin unConstrData)
                                                                    txout_191]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_190]])
                                                                    [(builtin unListData)
                                                                    outputs_d_189]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_226]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_225]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_224]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_230]])
                                                                    [(builtin unConstrData)
                                                                    ORACLE_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_210]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    ORACLE_DATUM]]]
                                                                    adatum_l_209]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_204
                                                                    adatum_l_208]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_205
                                                                    adatum_l_207]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_206
                                                                    adatum_nil_197]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_EXPECTED_COUNT_uw_77]])
                                                                    [(builtin bData)
                                                                    WS_EXPECTED_DIGEST_uw_75]])
                                                                    [(builtin bData)
                                                                    WS_EXPECTED_APK_uw_73]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_161
                                                                    ORACLE_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_160]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_158]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_159
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_158]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_157]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_156]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_155]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_154]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_153]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_175]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_152]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_151]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_150]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_182]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_181]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_180]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_186]])
                                                                    [(builtin unConstrData)
                                                                    ORACLE_CONTEXT]])]))
                                                                    [(lam pair_141
                                                                    [(lam txfields_135
                                                                    [(lam tl_136
                                                                    [(lam tl_137
                                                                    [(lam cto_outs_d_90
                                                                    [(lam cto_outs_l_91
                                                                    [(lam cto_walker_92
                                                                    [cto_walker_92
                                                                    cto_outs_l_91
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
                                                                    (lam cto_self_93
                                                                    (lam cto_lst_94
                                                                    (lam cto_acc_95
                                                                    [(lam cto_empty_109
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_109
                                                                    (delay
                                                                    cto_acc_95)
                                                                    (delay
                                                                    [(lam cto_head_98
                                                                    [(lam pair_130
                                                                    [(lam cto_toflds_99
                                                                    [(lam cto_addr_100
                                                                    [(lam pair_126
                                                                    [(lam cto_aflds_101
                                                                    [(lam cto_cred_102
                                                                    [(lam cto_cpair_103
                                                                    [(lam cto_ctag_104
                                                                    [(lam cto_isscr_110
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_110
                                                                    (delay
                                                                    [(lam cto_cflds_105
                                                                    [(lam cto_hash_106
                                                                    [(lam cto_hashe_111
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_111
                                                                    (delay
                                                                    [(lam cto_acc1_107
                                                                    [(lam cto_tail_108
                                                                    [cto_self_93
                                                                    cto_tail_108
                                                                    cto_acc1_107])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_94]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_95
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_108
                                                                    [cto_self_93
                                                                    cto_tail_108
                                                                    cto_acc_95])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_94]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_106
                                                                    ORACLE_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_105]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_103]])
                                                                    (delay
                                                                    [(lam cto_tail_108
                                                                    [cto_self_93
                                                                    cto_tail_108
                                                                    cto_acc_95])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_94]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_104
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_103]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_102]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_101]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_126]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_100]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_99]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_130]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_98]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_94]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_94]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_90]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_137]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_136]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_135]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_141]])
                                                                    [(builtin unConstrData)
                                                                    ORACLE_CONTEXT]]])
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
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    ORACLE_DATUM]]]]]]]])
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
                                                                    ORACLE_DATUM]]]]]]])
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
                                                                    ORACLE_REDEEMER]]]]]]]])
                                                             [(lam pair_70
                                                                [(lam txfields_52
                                                                   [(lam tl_53
                                                                    [(lam tl_54
                                                                    [(lam tl_55
                                                                    [(lam tl_56
                                                                    [(lam tl_57
                                                                    [(lam tl_58
                                                                    [(lam tl_59
                                                                    [(lam tl_60
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_42
                                                                    [check_sig_42
                                                                    sig_list
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    ORACLE_DATUM]]]])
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
                                                                    (lam sigs_40
                                                                    (lam pkh_41
                                                                    [(lam empty_44
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_44
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_46
                                                                    [(lam match_48
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_48
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_50
                                                                    [self
                                                                    rest_50
                                                                    pkh_41])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_40]])]))
                                                                    [(builtin equalsData)
                                                                    sig_46
                                                                    pkh_41]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_40]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_40]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_60]])
                                                                    [(force
                                                                    (builtin tailList))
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
                                                                    txfields_52]])
                                                                  [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_70]])
                                                               [(builtin unConstrData)
                                                                 ORACLE_CONTEXT]]])
                                                         (delay (error))]))]))
                                              [(builtin bData)
                                                (con bytestring #abababababababababababababababababababababcafe66666666)]])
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