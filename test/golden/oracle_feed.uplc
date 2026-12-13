(program 1.1.0 [(lam f_mkCons_261
  [(lam cse_0_260
    (lam cir_ctx_0
      (case [(builtin unConstrData) cir_ctx_0] (lam pv11_pair_a_258
        (lam pv11_pair_b_259
          (case pv11_pair_a_258 (case pv11_pair_b_259 (lam cir_hd_561_4
            (lam cir_tl_562_5
              (case cir_tl_562_5 (lam cir_hd_563_6
                (lam cir_tl_564_7
                  (case cir_tl_564_7 (lam cir_hd_565_8
                    (lam cir_tl_566_9
                      (case cir_tl_566_9 (error) (case [(builtin unConstrData) cir_hd_561_4] (lam pv11_pair_a_256
                        (lam pv11_pair_b_257
                          (case pv11_pair_a_256 (case [(force (builtin tailList)) [(force (builtin dropList)) (con integer 15) pv11_pair_b_257]] (error) [(lam cir_tx_2_31
                            [(lam cir_lst_510_32
                              (case [(builtin unConstrData) cir_hd_565_8] (lam pv11_pair_a_254
                                (lam pv11_pair_b_255
                                  (case [(builtin equalsInteger) pv11_pair_a_254 (con integer 1)] (error) (case pv11_pair_b_255 (lam cir_hd_478_37
                                    (lam cir_tl_479_38
                                      (case cir_tl_479_38 (lam cir_hd_480_39
                                        (lam cir_tl_481_40
                                          (case cir_tl_481_40 (error) (case [(builtin unConstrData) cir_hd_478_37] (lam pv11_pair_a_252
                                            (lam pv11_pair_b_253
                                              (case pv11_pair_a_252 (case pv11_pair_b_253 (lam cir_hd_500_44
                                                (lam cir_tl_501_45
                                                  (case cir_tl_501_45 (lam cir_hd_502_46
                                                    (lam cir_tl_503_47
                                                      (case cir_tl_503_47 (error) [(lam cir_probe_506_48
                                                        [(lam cir_probe_504_49
                                                          (case pv11_pair_b_255 (lam cir_hd_482_50
                                                            (lam cir_tl_483_51
                                                              (case [(builtin unConstrData) [(force (builtin headList)) cir_tl_483_51]] (lam pv11_pair_a_250
                                                                (lam pv11_pair_b_251
                                                                  (case pv11_pair_a_250 (case pv11_pair_b_251 (lam cir_hd_492_56
                                                                    (lam cir_tl_493_57
                                                                      (case cir_tl_493_57 (error) (case [(builtin unConstrData) cir_hd_492_56] (lam pv11_pair_a_248
                                                                        (lam pv11_pair_b_249
                                                                          (case pv11_pair_a_248 (case [(force (builtin tailList)) [(force (builtin dropList)) (con integer 2) pv11_pair_b_249]] (error) (case [(builtin unConstrData) cir_hd_492_56] (lam pv11_pair_a_246
                                                                            (lam pv11_pair_b_247
                                                                              (case pv11_pair_a_246 (case pv11_pair_b_247 (lam cir_hd_24_67
                                                                                (lam cir_tl_25_68
                                                                                  (case cir_tl_25_68 (lam cir_hd_26_69
                                                                                    (lam cir_tl_27_70
                                                                                      (case cir_tl_27_70 (lam cir_hd_28_71
                                                                                        (lam cir_tl_29_72
                                                                                          (case cir_tl_29_72 (error) (case [(builtin unConstrData) cir_hd_563_6] (lam pv11_pair_a_244
                                                                                            (lam pv11_pair_b_245
                                                                                              (case pv11_pair_a_244 (case [(force (builtin tailList)) [(force (builtin dropList)) (con integer 3) pv11_pair_b_245]] (error) (case [(builtin unConstrData) cir_hd_563_6] (lam pv11_pair_a_242
                                                                                                (lam pv11_pair_b_243
                                                                                                  (case pv11_pair_a_242 (case pv11_pair_b_243 (lam cir_hd_53_83
                                                                                                    (lam cir_tl_54_84
                                                                                                      (case cir_tl_54_84 (lam cir_hd_55_85
                                                                                                        (lam cir_tl_56_86
                                                                                                          (case cir_tl_56_86 (lam cir_hd_57_87
                                                                                                            (lam cir_tl_58_88
                                                                                                              (case cir_tl_58_88 (lam cir_hd_59_89
                                                                                                                (lam cir_tl_60_90
                                                                                                                  (case cir_tl_60_90 (error) [(lam cir_n_106_91
                                                                                                                    [(lam cir_n_114_92
                                                                                                                      [(lam k_cirjoin_k_120_224
                                                                                                                        (case [(builtin equalsInteger) cir_n_106_91 [(builtin addInteger) cir_n_114_92 (con integer 1)]] [k_cirjoin_k_120_224 (con bool True)] [k_cirjoin_k_120_224 (con bool False)]))
                                                                                                                        (lam cir_jx_121_94
                                                                                                                          (force [(force (builtin ifThenElse)) cir_jx_121_94 (delay (error)) (delay [(lam cir_n_133_95
                                                                                                                              [(lam cir_n_140_96
                                                                                                                                [(lam cir_n_147_97
                                                                                                                                  [(lam cir_ok_207_105
                                                                                                                                    [(lam k_cirjoin_k_211_223
                                                                                                                                      (case cir_ok_207_105 [k_cirjoin_k_211_223 (con bool True)] [k_cirjoin_k_211_223 (con bool False)]))
                                                                                                                                      (lam cir_jx_212_106
                                                                                                                                        (force [(force (builtin ifThenElse)) cir_jx_212_106 (delay (error)) (delay (case [(builtin unListData) cir_tx_2_31] (lam cir_hd_226_108
                                                                                                                                            (lam cir_tl_227_109
                                                                                                                                              (case [(builtin unConstrData) cir_hd_226_108] (lam pv11_pair_a_240
                                                                                                                                                (lam pv11_pair_b_241
                                                                                                                                                  (case pv11_pair_a_240 (case pv11_pair_b_241 (lam cir_hd_241_113
                                                                                                                                                    (lam cir_tl_242_114
                                                                                                                                                      (case cir_tl_242_114 (lam cir_hd_243_115
                                                                                                                                                        (lam cir_tl_244_116
                                                                                                                                                          (case cir_tl_244_116 (lam cir_hd_245_117
                                                                                                                                                            (lam cir_tl_246_118
                                                                                                                                                              (case cir_tl_246_118 (lam cir_hd_247_119
                                                                                                                                                                (lam cir_tl_248_120
                                                                                                                                                                  (case cir_tl_248_120 (error) (force [(force (builtin ifThenElse)) (case [(builtin unConstrData) cir_hd_241_113] (lam pv11_pair_a_238
                                                                                                                                                                      (lam pv11_pair_b_239
                                                                                                                                                                        (case pv11_pair_a_238 (case pv11_pair_b_239 (lam cir_hd_452_128
                                                                                                                                                                          (lam cir_tl_453_129
                                                                                                                                                                            (case cir_tl_453_129 (lam cir_hd_454_130
                                                                                                                                                                              (lam cir_tl_455_131
                                                                                                                                                                                (case cir_tl_455_131 (error) (case [(builtin unConstrData) cir_hd_452_128] (lam pv11_pair_a_236
                                                                                                                                                                                  (lam pv11_pair_b_237
                                                                                                                                                                                    (case [(builtin equalsInteger) pv11_pair_a_236 (con integer 1)] (con bool False) (case pv11_pair_b_237 (lam cir_hd_464_136
                                                                                                                                                                                      (lam cir_tl_465_137
                                                                                                                                                                                        (case cir_tl_465_137 (error) [(builtin equalsByteString) [(builtin unBData) cir_hd_464_136] (con bytestring #cdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcd)]))))))))))))))))))) (delay (case [(builtin unListData) cir_tx_2_31] (lam cir_hd_264_144
                                                                                                                                                                      (lam cir_tl_265_145
                                                                                                                                                                        (case [(builtin unConstrData) cir_hd_264_144] (lam pv11_pair_a_234
                                                                                                                                                                          (lam pv11_pair_b_235
                                                                                                                                                                            (case pv11_pair_a_234 (case pv11_pair_b_235 (lam cir_hd_281_149
                                                                                                                                                                              (lam cir_tl_282_150
                                                                                                                                                                                (case cir_tl_282_150 (lam cir_hd_283_151
                                                                                                                                                                                  (lam cir_tl_284_152
                                                                                                                                                                                    (case cir_tl_284_152 (lam cir_hd_285_153
                                                                                                                                                                                      (lam cir_tl_286_154
                                                                                                                                                                                        (case cir_tl_286_154 (lam cir_hd_287_155
                                                                                                                                                                                          (lam cir_tl_288_156
                                                                                                                                                                                            (case cir_tl_288_156 (error) [(lam cir_pair_290_157
                                                                                                                                                                                              [(lam k_cirjoin_k_297_162
                                                                                                                                                                                                (case [(builtin equalsInteger) [(force (force (builtin fstPair))) cir_pair_290_157] (con integer 2)] (case [(builtin unConstrData) cir_hd_264_144] (lam pv11_pair_a_228
                                                                                                                                                                                                  (lam pv11_pair_b_229
                                                                                                                                                                                                    (case pv11_pair_a_228 (case pv11_pair_b_229 (lam cir_hd_309_194
                                                                                                                                                                                                      (lam cir_tl_310_195
                                                                                                                                                                                                        (case cir_tl_310_195 (lam cir_hd_311_196
                                                                                                                                                                                                          (lam cir_tl_312_197
                                                                                                                                                                                                            (case cir_tl_312_197 (lam cir_hd_313_198
                                                                                                                                                                                                              (lam cir_tl_314_199
                                                                                                                                                                                                                (case cir_tl_314_199 (lam cir_hd_315_200
                                                                                                                                                                                                                  (lam cir_tl_316_201
                                                                                                                                                                                                                    (case cir_tl_316_201 (error) (case [(builtin unConstrData) cir_hd_313_198] (lam pv11_pair_a_226
                                                                                                                                                                                                                      (lam pv11_pair_b_227
                                                                                                                                                                                                                        (case [(builtin equalsInteger) pv11_pair_a_226 (con integer 1)] (error) (case pv11_pair_b_227 (lam cir_hd_323_206
                                                                                                                                                                                                                          (lam cir_tl_324_207
                                                                                                                                                                                                                            (case cir_tl_324_207 (error) [(lam cir_bs_325_208
                                                                                                                                                                                                                              (case [(builtin equalsInteger) [(builtin lengthOfByteString) cir_bs_325_208] (con integer 32)] (error) [k_cirjoin_k_297_162 [(builtin equalsData) [(builtin bData) cir_bs_325_208] [(builtin constrData) (con integer 0) [f_mkCons_261 [(builtin iData) cir_n_133_95] [f_mkCons_261 [(builtin iData) cir_n_140_96] [f_mkCons_261 [(builtin iData) cir_n_147_97] [(builtin mkNilData) (con unit ())]]]]]]]))
                                                                                                                                                                                                                              [(builtin unBData) cir_hd_323_206]]))))))))))))))))))))))))) (case [(builtin unConstrData) cir_hd_264_144] (lam pv11_pair_a_232
                                                                                                                                                                                                  (lam pv11_pair_b_233
                                                                                                                                                                                                    (case pv11_pair_a_232 (case pv11_pair_b_233 (lam cir_hd_381_166
                                                                                                                                                                                                      (lam cir_tl_382_167
                                                                                                                                                                                                        (case cir_tl_382_167 (lam cir_hd_383_168
                                                                                                                                                                                                          (lam cir_tl_384_169
                                                                                                                                                                                                            (case cir_tl_384_169 (lam cir_hd_385_170
                                                                                                                                                                                                              (lam cir_tl_386_171
                                                                                                                                                                                                                (case cir_tl_386_171 (lam cir_hd_387_172
                                                                                                                                                                                                                  (lam cir_tl_388_173
                                                                                                                                                                                                                    (case cir_tl_388_173 (error) (case [(builtin unConstrData) cir_hd_385_170] (lam pv11_pair_a_230
                                                                                                                                                                                                                      (lam pv11_pair_b_231
                                                                                                                                                                                                                        (case [(builtin equalsInteger) pv11_pair_a_230 (con integer 2)] (error) (case pv11_pair_b_231 (lam cir_hd_395_178
                                                                                                                                                                                                                          (lam cir_tl_396_179
                                                                                                                                                                                                                            (case cir_tl_396_179 (error) [k_cirjoin_k_297_162 [(builtin equalsData) cir_hd_395_178 [(builtin constrData) (con integer 0) [f_mkCons_261 [(builtin iData) cir_n_133_95] [f_mkCons_261 [(builtin iData) cir_n_140_96] [f_mkCons_261 [(builtin iData) cir_n_147_97] [(builtin mkNilData) (con unit ())]]]]]]])))))))))))))))))))))))))))
                                                                                                                                                                                                (lam cir_jx_298_161
                                                                                                                                                                                                  (force [(force (builtin ifThenElse)) cir_jx_298_161 (delay (con unit ())) (delay (error))]))])
                                                                                                                                                                                              [(builtin unConstrData) cir_hd_285_153]]))))))))))))))))))) (error))) (delay (error))])))))))))))))))))))) (error)))]))])
                                                                                                                                    [(builtin verifyEd25519Signature) (con bytestring #4142434445464748494a4b4c4d4e4f505152535455565758595a303132333435) [(builtin sha2_256) [(builtin appendByteString) [(builtin appendByteString) [cse_0_260 cir_n_133_95] [cse_0_260 cir_n_140_96]] [cse_0_260 cir_n_147_97]]] [(builtin unBData) cir_hd_59_89]]])
                                                                                                                                  [(builtin unIData) cir_hd_57_87]])
                                                                                                                                [(builtin unIData) cir_hd_55_85]])
                                                                                                                              [(builtin unIData) cir_hd_53_83]])]))])
                                                                                                                      [(builtin unIData) cir_hd_24_67]])
                                                                                                                    [(builtin unIData) cir_hd_53_83]])))))))))))))))))))))))))))))))))))))))))))))))))))))
                                                          [(builtin unIData) cir_hd_502_46]])
                                                        [(builtin unBData) cir_hd_500_44]])))))))))))))))))))))))
                              [(builtin unListData) cir_tx_2_31]])
                            [(force (builtin headList)) [(force (builtin tailList)) [(force (builtin tailList)) pv11_pair_b_257]]]])))))))))))))))))))))
    [(builtin integerToByteString) (con bool True) (con integer 8)]])
  (force (builtin mkCons))])