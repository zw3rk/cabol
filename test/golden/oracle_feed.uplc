(program 1.1.0 [(lam f_mkCons_256
  [(lam cse_0_255
    (lam cir_ctx_0
      (case [(builtin unConstrData) cir_ctx_0] (lam pv11_pair_a_253
        (lam pv11_pair_b_254
          (case pv11_pair_a_253 (case pv11_pair_b_254 (lam cir_hd_555_4
            (lam cir_tl_556_5
              (case cir_tl_556_5 (lam cir_hd_557_6
                (lam cir_tl_558_7
                  (case cir_tl_558_7 (lam cir_hd_559_8
                    (lam cir_tl_560_9
                      (case cir_tl_560_9 (error) (case [(builtin unConstrData) cir_hd_555_4] (lam pv11_pair_a_251
                        (lam pv11_pair_b_252
                          (case pv11_pair_a_251 (case [(force (builtin tailList)) [(force (builtin dropList)) (con integer 15) pv11_pair_b_252]] (error) [(lam cir_tx_2_31
                            [(lam cir_lst_504_32
                              (case [(builtin unConstrData) cir_hd_559_8] (lam pv11_pair_a_249
                                (lam pv11_pair_b_250
                                  (case [(builtin equalsInteger) pv11_pair_a_249 (con integer 1)] (error) (case pv11_pair_b_250 (lam cir_hd_472_37
                                    (lam cir_tl_473_38
                                      (case cir_tl_473_38 (lam cir_hd_474_39
                                        (lam cir_tl_475_40
                                          (case cir_tl_475_40 (error) (case [(builtin unConstrData) cir_hd_472_37] (lam pv11_pair_a_247
                                            (lam pv11_pair_b_248
                                              (case pv11_pair_a_247 (case pv11_pair_b_248 (lam cir_hd_494_44
                                                (lam cir_tl_495_45
                                                  (case cir_tl_495_45 (lam cir_hd_496_46
                                                    (lam cir_tl_497_47
                                                      (case cir_tl_497_47 (error) [(lam cir_probe_500_48
                                                        [(lam cir_probe_498_49
                                                          (case pv11_pair_b_250 (lam cir_hd_476_50
                                                            (lam cir_tl_477_51
                                                              (case [(builtin unConstrData) [(force (builtin headList)) cir_tl_477_51]] (lam pv11_pair_a_245
                                                                (lam pv11_pair_b_246
                                                                  (case pv11_pair_a_245 (case pv11_pair_b_246 (lam cir_hd_486_56
                                                                    (lam cir_tl_487_57
                                                                      (case cir_tl_487_57 (error) (case [(builtin unConstrData) cir_hd_486_56] (lam pv11_pair_a_243
                                                                        (lam pv11_pair_b_244
                                                                          (case pv11_pair_a_243 (case [(force (builtin tailList)) [(force (builtin dropList)) (con integer 2) pv11_pair_b_244]] (error) (case [(builtin unConstrData) cir_hd_486_56] (lam pv11_pair_a_241
                                                                            (lam pv11_pair_b_242
                                                                              (case pv11_pair_a_241 (case pv11_pair_b_242 (lam cir_hd_24_67
                                                                                (lam cir_tl_25_68
                                                                                  (case cir_tl_25_68 (lam cir_hd_26_69
                                                                                    (lam cir_tl_27_70
                                                                                      (case cir_tl_27_70 (lam cir_hd_28_71
                                                                                        (lam cir_tl_29_72
                                                                                          (case cir_tl_29_72 (error) (case [(builtin unConstrData) cir_hd_557_6] (lam pv11_pair_a_239
                                                                                            (lam pv11_pair_b_240
                                                                                              (case pv11_pair_a_239 (case [(force (builtin tailList)) [(force (builtin dropList)) (con integer 3) pv11_pair_b_240]] (error) (case [(builtin unConstrData) cir_hd_557_6] (lam pv11_pair_a_237
                                                                                                (lam pv11_pair_b_238
                                                                                                  (case pv11_pair_a_237 (case pv11_pair_b_238 (lam cir_hd_53_83
                                                                                                    (lam cir_tl_54_84
                                                                                                      (case cir_tl_54_84 (lam cir_hd_55_85
                                                                                                        (lam cir_tl_56_86
                                                                                                          (case cir_tl_56_86 (lam cir_hd_57_87
                                                                                                            (lam cir_tl_58_88
                                                                                                              (case cir_tl_58_88 (lam cir_hd_59_89
                                                                                                                (lam cir_tl_60_90
                                                                                                                  (case cir_tl_60_90 (error) [(lam cir_n_106_91
                                                                                                                    [(lam cir_n_114_92
                                                                                                                      [(lam k_cirjoin_k_120_219
                                                                                                                        (case [(builtin equalsInteger) cir_n_106_91 [(builtin addInteger) cir_n_114_92 (con integer 1)]] [k_cirjoin_k_120_219 (con bool True)] [k_cirjoin_k_120_219 (con bool False)]))
                                                                                                                        (lam cir_jx_121_94
                                                                                                                          (force [(force (builtin ifThenElse)) cir_jx_121_94 (delay (error)) (delay [(lam cir_n_133_95
                                                                                                                              [(lam cir_n_140_96
                                                                                                                                [(lam cir_n_147_97
                                                                                                                                  [(lam cir_ok_207_105
                                                                                                                                    [(lam k_cirjoin_k_211_218
                                                                                                                                      (case cir_ok_207_105 [k_cirjoin_k_211_218 (con bool True)] [k_cirjoin_k_211_218 (con bool False)]))
                                                                                                                                      (lam cir_jx_212_106
                                                                                                                                        (force [(force (builtin ifThenElse)) cir_jx_212_106 (delay (error)) (delay (case [(builtin unListData) cir_tx_2_31] (lam cir_hd_226_108
                                                                                                                                            (lam cir_tl_227_109
                                                                                                                                              (case [(builtin unConstrData) cir_hd_226_108] (lam pv11_pair_a_235
                                                                                                                                                (lam pv11_pair_b_236
                                                                                                                                                  (case pv11_pair_a_235 (case pv11_pair_b_236 (lam cir_hd_241_113
                                                                                                                                                    (lam cir_tl_242_114
                                                                                                                                                      (case cir_tl_242_114 (lam cir_hd_243_115
                                                                                                                                                        (lam cir_tl_244_116
                                                                                                                                                          (case cir_tl_244_116 (lam cir_hd_245_117
                                                                                                                                                            (lam cir_tl_246_118
                                                                                                                                                              (case cir_tl_246_118 (lam cir_hd_247_119
                                                                                                                                                                (lam cir_tl_248_120
                                                                                                                                                                  (case cir_tl_248_120 (error) [(lam k_cirjoin_k_251_202
                                                                                                                                                                    (case [(builtin unConstrData) cir_hd_241_113] (lam pv11_pair_a_233
                                                                                                                                                                      (lam pv11_pair_b_234
                                                                                                                                                                        (case pv11_pair_a_233 (case pv11_pair_b_234 (lam cir_hd_259_206
                                                                                                                                                                          (lam cir_tl_260_207
                                                                                                                                                                            (case cir_tl_260_207 (lam cir_hd_261_208
                                                                                                                                                                              (lam cir_tl_262_209
                                                                                                                                                                                (case cir_tl_262_209 (error) (case [(builtin unConstrData) cir_hd_259_206] (lam pv11_pair_a_231
                                                                                                                                                                                  (lam pv11_pair_b_232
                                                                                                                                                                                    (case [(builtin equalsInteger) pv11_pair_a_231 (con integer 1)] [k_cirjoin_k_251_202 (con bool False)] (case pv11_pair_b_232 (lam cir_hd_271_214
                                                                                                                                                                                      (lam cir_tl_272_215
                                                                                                                                                                                        (case cir_tl_272_215 (error) [k_cirjoin_k_251_202 [(builtin equalsByteString) [(builtin unBData) cir_hd_271_214] (con bytestring #cdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcd)]]))))))))))))))))))))
                                                                                                                                                                    (lam cir_jx_252_121
                                                                                                                                                                      (force [(force (builtin ifThenElse)) cir_jx_252_121 (delay (case [(builtin unListData) cir_tx_2_31] (lam cir_hd_291_123
                                                                                                                                                                          (lam cir_tl_292_124
                                                                                                                                                                            (case [(builtin unConstrData) cir_hd_291_123] (lam pv11_pair_a_229
                                                                                                                                                                              (lam pv11_pair_b_230
                                                                                                                                                                                (case pv11_pair_a_229 (case pv11_pair_b_230 (lam cir_hd_308_128
                                                                                                                                                                                  (lam cir_tl_309_129
                                                                                                                                                                                    (case cir_tl_309_129 (lam cir_hd_310_130
                                                                                                                                                                                      (lam cir_tl_311_131
                                                                                                                                                                                        (case cir_tl_311_131 (lam cir_hd_312_132
                                                                                                                                                                                          (lam cir_tl_313_133
                                                                                                                                                                                            (case cir_tl_313_133 (lam cir_hd_314_134
                                                                                                                                                                                              (lam cir_tl_315_135
                                                                                                                                                                                                (case cir_tl_315_135 (error) [(lam cir_pair_317_136
                                                                                                                                                                                                  [(lam k_cirjoin_k_324_141
                                                                                                                                                                                                    (case [(builtin equalsInteger) [(force (force (builtin fstPair))) cir_pair_317_136] (con integer 2)] (case [(builtin unConstrData) cir_hd_291_123] (lam pv11_pair_a_223
                                                                                                                                                                                                      (lam pv11_pair_b_224
                                                                                                                                                                                                        (case pv11_pair_a_223 (case pv11_pair_b_224 (lam cir_hd_336_173
                                                                                                                                                                                                          (lam cir_tl_337_174
                                                                                                                                                                                                            (case cir_tl_337_174 (lam cir_hd_338_175
                                                                                                                                                                                                              (lam cir_tl_339_176
                                                                                                                                                                                                                (case cir_tl_339_176 (lam cir_hd_340_177
                                                                                                                                                                                                                  (lam cir_tl_341_178
                                                                                                                                                                                                                    (case cir_tl_341_178 (lam cir_hd_342_179
                                                                                                                                                                                                                      (lam cir_tl_343_180
                                                                                                                                                                                                                        (case cir_tl_343_180 (error) (case [(builtin unConstrData) cir_hd_340_177] (lam pv11_pair_a_221
                                                                                                                                                                                                                          (lam pv11_pair_b_222
                                                                                                                                                                                                                            (case [(builtin equalsInteger) pv11_pair_a_221 (con integer 1)] (error) (case pv11_pair_b_222 (lam cir_hd_350_185
                                                                                                                                                                                                                              (lam cir_tl_351_186
                                                                                                                                                                                                                                (case cir_tl_351_186 (error) [(lam cir_bs_352_187
                                                                                                                                                                                                                                  (case [(builtin equalsInteger) [(builtin lengthOfByteString) cir_bs_352_187] (con integer 32)] (error) [k_cirjoin_k_324_141 [(builtin equalsData) [(builtin bData) cir_bs_352_187] [(builtin constrData) (con integer 0) [f_mkCons_256 [(builtin iData) cir_n_133_95] [f_mkCons_256 [(builtin iData) cir_n_140_96] [f_mkCons_256 [(builtin iData) cir_n_147_97] [(builtin mkNilData) (con unit ())]]]]]]]))
                                                                                                                                                                                                                                  [(builtin unBData) cir_hd_350_185]]))))))))))))))))))))))))) (case [(builtin unConstrData) cir_hd_291_123] (lam pv11_pair_a_227
                                                                                                                                                                                                      (lam pv11_pair_b_228
                                                                                                                                                                                                        (case pv11_pair_a_227 (case pv11_pair_b_228 (lam cir_hd_408_145
                                                                                                                                                                                                          (lam cir_tl_409_146
                                                                                                                                                                                                            (case cir_tl_409_146 (lam cir_hd_410_147
                                                                                                                                                                                                              (lam cir_tl_411_148
                                                                                                                                                                                                                (case cir_tl_411_148 (lam cir_hd_412_149
                                                                                                                                                                                                                  (lam cir_tl_413_150
                                                                                                                                                                                                                    (case cir_tl_413_150 (lam cir_hd_414_151
                                                                                                                                                                                                                      (lam cir_tl_415_152
                                                                                                                                                                                                                        (case cir_tl_415_152 (error) (case [(builtin unConstrData) cir_hd_412_149] (lam pv11_pair_a_225
                                                                                                                                                                                                                          (lam pv11_pair_b_226
                                                                                                                                                                                                                            (case [(builtin equalsInteger) pv11_pair_a_225 (con integer 2)] (error) (case pv11_pair_b_226 (lam cir_hd_422_157
                                                                                                                                                                                                                              (lam cir_tl_423_158
                                                                                                                                                                                                                                (case cir_tl_423_158 (error) [k_cirjoin_k_324_141 [(builtin equalsData) cir_hd_422_157 [(builtin constrData) (con integer 0) [f_mkCons_256 [(builtin iData) cir_n_133_95] [f_mkCons_256 [(builtin iData) cir_n_140_96] [f_mkCons_256 [(builtin iData) cir_n_147_97] [(builtin mkNilData) (con unit ())]]]]]]])))))))))))))))))))))))))))
                                                                                                                                                                                                    (lam cir_jx_325_140
                                                                                                                                                                                                      (force [(force (builtin ifThenElse)) cir_jx_325_140 (delay (con unit ())) (delay (error))]))])
                                                                                                                                                                                                  [(builtin unConstrData) cir_hd_312_132]]))))))))))))))))))) (error))) (delay (error))]))]))))))))))))))))))) (error)))]))])
                                                                                                                                    [(builtin verifyEd25519Signature) (con bytestring #4142434445464748494a4b4c4d4e4f505152535455565758595a303132333435) [(builtin sha2_256) [(builtin appendByteString) [(builtin appendByteString) [cse_0_255 cir_n_133_95] [cse_0_255 cir_n_140_96]] [cse_0_255 cir_n_147_97]]] [(builtin unBData) cir_hd_59_89]]])
                                                                                                                                  [(builtin unIData) cir_hd_57_87]])
                                                                                                                                [(builtin unIData) cir_hd_55_85]])
                                                                                                                              [(builtin unIData) cir_hd_53_83]])]))])
                                                                                                                      [(builtin unIData) cir_hd_24_67]])
                                                                                                                    [(builtin unIData) cir_hd_53_83]])))))))))))))))))))))))))))))))))))))))))))))))))))))
                                                          [(builtin unIData) cir_hd_496_46]])
                                                        [(builtin unBData) cir_hd_494_44]])))))))))))))))))))))))
                              [(builtin unListData) cir_tx_2_31]])
                            [(force (builtin headList)) [(force (builtin tailList)) [(force (builtin tailList)) pv11_pair_b_252]]]])))))))))))))))))))))
    [(builtin integerToByteString) (con bool True) (con integer 8)]])
  (force (builtin mkCons))])