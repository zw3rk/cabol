(program 1.1.0 (lam ctx_0
  [(lam v3_ctx_pair_4243
    [(lam v3_ctx_tag_4244
      [(lam v3_shape_tag_equal_131_4245
        (force [(force (builtin ifThenElse)) v3_shape_tag_equal_131_4245 (delay [(lam v3_ctx_fields_4246
            [(lam v3_shape_tail_120_4247
              [(lam MULTISIG_TRANSACTION_4248
                [(lam v3_shape_tail_121_4249
                  [(lam MULTISIG_REDEEMER_4250
                    [(lam v3_shape_tail_122_4251
                      [(lam SCRIPT_INFO_4252
                        [(lam v3_shape_is_null_123_4253
                          (force [(force (builtin ifThenElse)) v3_shape_is_null_123_4253 (delay [(lam v3_txinfo_pair_4254
                              [(lam v3_txinfo_tag_4255
                                [(lam v3_shape_tag_equal_115_4256
                                  (force [(force (builtin ifThenElse)) v3_shape_tag_equal_115_4256 (delay [(lam v3_txinfo_fields_4257
                                      [(lam v3_shape_tail_81_4258
                                        [(lam v3_shape_tail_82_4259
                                          [(lam v3_shape_tail_83_4260
                                            [(lam v3_shape_tail_84_4261
                                              [(lam v3_shape_tail_85_4262
                                                [(lam v3_shape_tail_86_4263
                                                  [(lam v3_shape_tail_87_4264
                                                    [(lam v3_shape_tail_88_4265
                                                      [(lam v3_shape_tail_89_4266
                                                        [(lam v3_shape_tail_90_4267
                                                          [(lam v3_shape_tail_91_4268
                                                            [(lam v3_shape_tail_92_4269
                                                              [(lam v3_shape_tail_93_4270
                                                                [(lam v3_shape_tail_94_4271
                                                                  [(lam v3_shape_tail_95_4272
                                                                    [(lam v3_shape_tail_96_4273
                                                                      [(lam v3_shape_is_null_97_4274
                                                                        (force [(force (builtin ifThenElse)) v3_shape_is_null_97_4274 (delay [(lam v3_si_pair_4275
                                                                            [(lam v3_si_tag_4276
                                                                              [(lam v3_shape_tag_equal_76_4277
                                                                                (force [(force (builtin ifThenElse)) v3_shape_tag_equal_76_4277 (delay [(lam v3_si_fields_4278
                                                                                    [(lam v3_shape_tail_68_4279
                                                                                      [(lam CURRENT_SPENDING_UTXO_4280
                                                                                        [(lam v3_shape_tail_69_4281
                                                                                          [(lam v3_maybeDatum_4282
                                                                                            [(lam v3_shape_is_null_70_4283
                                                                                              (force [(force (builtin ifThenElse)) v3_shape_is_null_70_4283 (delay [(lam v3_md_pair_4284
                                                                                                  [(lam v3_md_tag_4285
                                                                                                    [(lam v3_shape_tag_equal_63_4286
                                                                                                      (force [(force (builtin ifThenElse)) v3_shape_tag_equal_63_4286 (delay [(lam v3_md_fields_4287
                                                                                                          [(lam v3_shape_tail_58_4288
                                                                                                            [(lam MULTISIG_DATUM_4289
                                                                                                              [(lam v3_shape_is_null_59_4290
                                                                                                                (force [(force (builtin ifThenElse)) v3_shape_is_null_59_4290 (delay [(lam loop_5_4345
                                                                                                                    [loop_5_4345 (con integer 1) (con integer 0)])
                                                                                                                    [(lam f_4340
                                                                                                                      [(lam x_4343
                                                                                                                        [f_4340 (lam v_4344
                                                                                                                            [x_4343 x_4343 v_4344])])
                                                                                                                        (lam x_4341
                                                                                                                          [f_4340 (lam v_4342
                                                                                                                              [x_4341 x_4341 v_4342])])])
                                                                                                                      (lam self_4291
                                                                                                                        (lam WS_SIGNER_INDEX_4292
                                                                                                                          (lam WS_SIGNATURE_COUNT_4293
                                                                                                                            (force [(force (builtin ifThenElse)) [(builtin lessThanInteger) (con integer 3) WS_SIGNER_INDEX_4292] (delay (force [(force (builtin ifThenElse)) [(builtin lessThanInteger) WS_SIGNATURE_COUNT_4293 (con integer 2)] (delay (error)) (delay (con unit ()))])) (delay (force [(force (builtin ifThenElse)) [(lam pair_51_4299
                                                                                                                                  [(lam txfields_33_4300
                                                                                                                                    [(lam tl_34_4301
                                                                                                                                      [(lam tl_35_4302
                                                                                                                                        [(lam tl_36_4303
                                                                                                                                          [(lam tl_37_4304
                                                                                                                                            [(lam tl_38_4305
                                                                                                                                              [(lam tl_39_4306
                                                                                                                                                [(lam tl_40_4307
                                                                                                                                                  [(lam tl_41_4308
                                                                                                                                                    [(lam fld_30_4309
                                                                                                                                                      [(lam fld_list_31_4310
                                                                                                                                                        [(lam check_contains_18_4333
                                                                                                                                                          [check_contains_18_4333 fld_list_31_4310 [(lam elem_11_4334
                                                                                                                                                              [(lam epair_12_4335
                                                                                                                                                                [(lam efields_13_4336
                                                                                                                                                                  [(force (builtin headList)) efields_13_4336])
                                                                                                                                                                  [(force (force (builtin sndPair))) epair_12_4335]])
                                                                                                                                                                [(builtin unConstrData) elem_11_4334]])
                                                                                                                                                              [(force (builtin headList)) [(force (builtin headList)) [(force (force (builtin sndPair))) [(builtin unConstrData) MULTISIG_DATUM_4289]]]]]])
                                                                                                                                                          [(lam f_4328
                                                                                                                                                            [(lam x_4331
                                                                                                                                                              [f_4328 (lam v_4332
                                                                                                                                                                  [x_4331 x_4331 v_4332])])
                                                                                                                                                              (lam x_4329
                                                                                                                                                                [f_4328 (lam v_4330
                                                                                                                                                                    [x_4329 x_4329 v_4330])])])
                                                                                                                                                            (lam self_4311
                                                                                                                                                              (lam lst_19_4312
                                                                                                                                                                (lam item_20_4313
                                                                                                                                                                  [(lam is_null_26_4323
                                                                                                                                                                    (force [(force (builtin ifThenElse)) [(builtin equalsInteger) is_null_26_4323 (con integer 0)] (delay (con bool False)) (delay [(lam head_27_4324
                                                                                                                                                                        [(lam is_eq_28_4325
                                                                                                                                                                          (force [(force (builtin ifThenElse)) is_eq_28_4325 (delay (con bool True)) (delay [(lam tail_29_4326
                                                                                                                                                                              [self_4311 tail_29_4326 item_20_4313])
                                                                                                                                                                              [(force (builtin tailList)) lst_19_4312]])]))
                                                                                                                                                                          [(builtin equalsData) head_27_4324 item_20_4313]])
                                                                                                                                                                        [(force (builtin headList)) lst_19_4312]])]))
                                                                                                                                                                    [(lam f_4317
                                                                                                                                                                      [(lam x_4320
                                                                                                                                                                        [f_4317 (lam v_4321
                                                                                                                                                                            [x_4320 x_4320 v_4321])])
                                                                                                                                                                        (lam x_4318
                                                                                                                                                                          [f_4317 (lam v_4319
                                                                                                                                                                              [x_4318 x_4318 v_4319])])])
                                                                                                                                                                      (lam length_rec_4314
                                                                                                                                                                        (lam lst_4315
                                                                                                                                                                          (lam acc_4316
                                                                                                                                                                            (force [(force (builtin ifThenElse)) [(force (builtin nullList)) lst_4315] (delay acc_4316) (delay [length_rec_4314 [(force (builtin tailList)) lst_4315] [(builtin addInteger) acc_4316 (con integer 1)]])]))))
                                                                                                                                                                      lst_19_4312
                                                                                                                                                                      (con integer 0)]])))]])
                                                                                                                                                        [(builtin unListData) fld_30_4309]])
                                                                                                                                                      [(force (builtin headList)) tl_41_4308]])
                                                                                                                                                    [(force (builtin tailList)) tl_40_4307]])
                                                                                                                                                  [(force (builtin tailList)) tl_39_4306]])
                                                                                                                                                [(force (builtin tailList)) tl_38_4305]])
                                                                                                                                              [(force (builtin tailList)) tl_37_4304]])
                                                                                                                                            [(force (builtin tailList)) tl_36_4303]])
                                                                                                                                          [(force (builtin tailList)) tl_35_4302]])
                                                                                                                                        [(force (builtin tailList)) tl_34_4301]])
                                                                                                                                      [(force (builtin tailList)) txfields_33_4300]])
                                                                                                                                    [(force (force (builtin sndPair))) pair_51_4299]])
                                                                                                                                  [(builtin unConstrData) MULTISIG_TRANSACTION_4248]] (delay [(lam add_result_55_4296
                                                                                                                                  [(lam WS_SIGNER_INDEX_4298
                                                                                                                                    [self_4291 WS_SIGNER_INDEX_4298 add_result_55_4296])
                                                                                                                                    [(builtin addInteger) WS_SIGNER_INDEX_4292 (con integer 1)]])
                                                                                                                                  [(builtin addInteger) WS_SIGNATURE_COUNT_4293 (con integer 1)]]) (delay [(lam WS_SIGNER_INDEX_4295
                                                                                                                                  [self_4291 WS_SIGNER_INDEX_4295 WS_SIGNATURE_COUNT_4293])
                                                                                                                                  [(builtin addInteger) WS_SIGNER_INDEX_4292 (con integer 1)]])]))]))))]]) (delay (error))]))
                                                                                                                [(force (builtin nullList)) v3_shape_tail_58_4288]])
                                                                                                              [(force (builtin headList)) v3_md_fields_4287]])
                                                                                                            [(force (builtin tailList)) v3_md_fields_4287]])
                                                                                                          [(force (force (builtin sndPair))) v3_md_pair_4284]]) (delay (error))]))
                                                                                                      [(builtin equalsInteger) v3_md_tag_4285 (con integer 0)]])
                                                                                                    [(force (force (builtin fstPair))) v3_md_pair_4284]])
                                                                                                  [(builtin unConstrData) v3_maybeDatum_4282]]) (delay (error))]))
                                                                                              [(force (builtin nullList)) v3_shape_tail_69_4281]])
                                                                                            [(force (builtin headList)) v3_shape_tail_68_4279]])
                                                                                          [(force (builtin tailList)) v3_shape_tail_68_4279]])
                                                                                        [(force (builtin headList)) v3_si_fields_4278]])
                                                                                      [(force (builtin tailList)) v3_si_fields_4278]])
                                                                                    [(force (force (builtin sndPair))) v3_si_pair_4275]]) (delay (error))]))
                                                                                [(builtin equalsInteger) v3_si_tag_4276 (con integer 1)]])
                                                                              [(force (force (builtin fstPair))) v3_si_pair_4275]])
                                                                            [(builtin unConstrData) SCRIPT_INFO_4252]]) (delay (error))]))
                                                                        [(force (builtin nullList)) v3_shape_tail_96_4273]])
                                                                      [(force (builtin tailList)) v3_shape_tail_95_4272]])
                                                                    [(force (builtin tailList)) v3_shape_tail_94_4271]])
                                                                  [(force (builtin tailList)) v3_shape_tail_93_4270]])
                                                                [(force (builtin tailList)) v3_shape_tail_92_4269]])
                                                              [(force (builtin tailList)) v3_shape_tail_91_4268]])
                                                            [(force (builtin tailList)) v3_shape_tail_90_4267]])
                                                          [(force (builtin tailList)) v3_shape_tail_89_4266]])
                                                        [(force (builtin tailList)) v3_shape_tail_88_4265]])
                                                      [(force (builtin tailList)) v3_shape_tail_87_4264]])
                                                    [(force (builtin tailList)) v3_shape_tail_86_4263]])
                                                  [(force (builtin tailList)) v3_shape_tail_85_4262]])
                                                [(force (builtin tailList)) v3_shape_tail_84_4261]])
                                              [(force (builtin tailList)) v3_shape_tail_83_4260]])
                                            [(force (builtin tailList)) v3_shape_tail_82_4259]])
                                          [(force (builtin tailList)) v3_shape_tail_81_4258]])
                                        [(force (builtin tailList)) v3_txinfo_fields_4257]])
                                      [(force (force (builtin sndPair))) v3_txinfo_pair_4254]]) (delay (error))]))
                                  [(builtin equalsInteger) v3_txinfo_tag_4255 (con integer 0)]])
                                [(force (force (builtin fstPair))) v3_txinfo_pair_4254]])
                              [(builtin unConstrData) MULTISIG_TRANSACTION_4248]]) (delay (error))]))
                          [(force (builtin nullList)) v3_shape_tail_122_4251]])
                        [(force (builtin headList)) v3_shape_tail_121_4249]])
                      [(force (builtin tailList)) v3_shape_tail_121_4249]])
                    [(force (builtin headList)) v3_shape_tail_120_4247]])
                  [(force (builtin tailList)) v3_shape_tail_120_4247]])
                [(force (builtin headList)) v3_ctx_fields_4246]])
              [(force (builtin tailList)) v3_ctx_fields_4246]])
            [(force (force (builtin sndPair))) v3_ctx_pair_4243]]) (delay (error))]))
        [(builtin equalsInteger) v3_ctx_tag_4244 (con integer 0)]])
      [(force (force (builtin fstPair))) v3_ctx_pair_4243]])
    [(builtin unConstrData) ctx_0]]))