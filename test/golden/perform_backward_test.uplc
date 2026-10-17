(program 1.1.0
[(lam f_ifThenElse_4344
   [(lam f_headList_4345
      [(lam f_tailList_4346
         [(lam f_nullList_4347
            [(lam f_fstPair_4348
               [(lam f_sndPair_4349
                  (lam ctx_0
                    (force
                      [f_ifThenElse_4344
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_4243 (con integer 0))
                            (lam choose_data_case_4242 (con integer 1))
                            (lam choose_data_case_4241 (con integer 2))
                            (lam choose_data_case_4240 (con integer 3))
                            (lam choose_data_case_4239 (con integer 4))
                            (lam choose_data_case_4238 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_4246
                             (force
                               [f_ifThenElse_4344
                                 [(builtin equalsInteger)
                                   [f_fstPair_4348 v3_ctx_pair_4246]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_4249
                                      (force
                                        [f_ifThenElse_4344
                                          [f_nullList_4347 v3_ctx_fields_4249]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_126_4251
                                               [(lam D_TRANSACTION_4252
                                                  (force
                                                    [f_ifThenElse_4344
                                                      [f_nullList_4347
                                                        v3_shape_tail_126_4251]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_128_4254
                                                           [(lam D_REDEEMER_4255
                                                              (force
                                                                [f_ifThenElse_4344
                                                                  [f_nullList_4347
                                                                    v3_shape_tail_128_4254]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_130_4257
                                                                    [(lam SCRIPT_INFO_4258
                                                                    (force
                                                                    [f_ifThenElse_4344
                                                                    [f_nullList_4347
                                                                    v3_shape_tail_130_4257]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4344
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    D_TRANSACTION_4252
                                                                    (lam choose_data_case_4265
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4264
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4263
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4262
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4261
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4260
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_4268
                                                                    (force
                                                                    [f_ifThenElse_4344
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4348
                                                                    v3_txinfo_pair_4268]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_4271
                                                                    (force
                                                                    [f_ifThenElse_4344
                                                                    [f_nullList_4347
                                                                    v3_txinfo_fields_4271]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_51_4273
                                                                    (force
                                                                    [f_ifThenElse_4344
                                                                    [f_nullList_4347
                                                                    v3_shape_tail_51_4273]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_53_4275
                                                                    (force
                                                                    [f_ifThenElse_4344
                                                                    [f_nullList_4347
                                                                    v3_shape_tail_53_4275]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_55_4277
                                                                    (force
                                                                    [f_ifThenElse_4344
                                                                    [f_nullList_4347
                                                                    v3_shape_tail_55_4277]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_57_4279
                                                                    (force
                                                                    [f_ifThenElse_4344
                                                                    [f_nullList_4347
                                                                    v3_shape_tail_57_4279]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_59_4281
                                                                    (force
                                                                    [f_ifThenElse_4344
                                                                    [f_nullList_4347
                                                                    v3_shape_tail_59_4281]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_61_4283
                                                                    (force
                                                                    [f_ifThenElse_4344
                                                                    [f_nullList_4347
                                                                    v3_shape_tail_61_4283]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_63_4285
                                                                    (force
                                                                    [f_ifThenElse_4344
                                                                    [f_nullList_4347
                                                                    v3_shape_tail_63_4285]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_65_4287
                                                                    (force
                                                                    [f_ifThenElse_4344
                                                                    [f_nullList_4347
                                                                    v3_shape_tail_65_4287]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_67_4289
                                                                    (force
                                                                    [f_ifThenElse_4344
                                                                    [f_nullList_4347
                                                                    v3_shape_tail_67_4289]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_69_4291
                                                                    (force
                                                                    [f_ifThenElse_4344
                                                                    [f_nullList_4347
                                                                    v3_shape_tail_69_4291]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_71_4293
                                                                    (force
                                                                    [f_ifThenElse_4344
                                                                    [f_nullList_4347
                                                                    v3_shape_tail_71_4293]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_73_4295
                                                                    (force
                                                                    [f_ifThenElse_4344
                                                                    [f_nullList_4347
                                                                    v3_shape_tail_73_4295]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_75_4297
                                                                    (force
                                                                    [f_ifThenElse_4344
                                                                    [f_nullList_4347
                                                                    v3_shape_tail_75_4297]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_77_4299
                                                                    (force
                                                                    [f_ifThenElse_4344
                                                                    [f_nullList_4347
                                                                    v3_shape_tail_77_4299]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_79_4301
                                                                    (force
                                                                    [f_ifThenElse_4344
                                                                    [f_nullList_4347
                                                                    v3_shape_tail_79_4301]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4344
                                                                    [f_nullList_4347
                                                                    [f_tailList_4346
                                                                    v3_shape_tail_79_4301]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4344
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_4258
                                                                    (lam choose_data_case_4310
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4309
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4308
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4307
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4306
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4305
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_4313
                                                                    (force
                                                                    [f_ifThenElse_4344
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4348
                                                                    v3_si_pair_4313]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_4316
                                                                    (force
                                                                    [f_ifThenElse_4344
                                                                    [f_nullList_4347
                                                                    v3_si_fields_4316]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_30_4318
                                                                    [(lam CURRENT_SPENDING_UTXO_4319
                                                                    (force
                                                                    [f_ifThenElse_4344
                                                                    [f_nullList_4347
                                                                    v3_shape_tail_30_4318]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_32_4321
                                                                    [(lam v3_maybeDatum_4322
                                                                    (force
                                                                    [f_ifThenElse_4344
                                                                    [f_nullList_4347
                                                                    v3_shape_tail_32_4321]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4344
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_4322
                                                                    (lam choose_data_case_4329
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4328
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4327
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4326
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4325
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4324
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_4332
                                                                    (force
                                                                    [f_ifThenElse_4344
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4348
                                                                    v3_md_pair_4332]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_4335
                                                                    (force
                                                                    [f_ifThenElse_4344
                                                                    [f_nullList_4347
                                                                    v3_md_fields_4335]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_14_4337
                                                                    [(lam D_DATUM_4338
                                                                    (force
                                                                    [f_ifThenElse_4344
                                                                    [f_nullList_4347
                                                                    v3_shape_tail_14_4337]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4345
                                                                    v3_md_fields_4335]])
                                                                    [f_tailList_4346
                                                                    v3_md_fields_4335]])]))
                                                                    [f_sndPair_4349
                                                                    v3_md_pair_4332]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_4322]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4345
                                                                    v3_shape_tail_30_4318]])
                                                                    [f_tailList_4346
                                                                    v3_shape_tail_30_4318]])]))
                                                                    [f_headList_4345
                                                                    v3_si_fields_4316]])
                                                                    [f_tailList_4346
                                                                    v3_si_fields_4316]])]))
                                                                    [f_sndPair_4349
                                                                    v3_si_pair_4313]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_4258]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_4346
                                                                    v3_shape_tail_77_4299]])]))
                                                                    [f_tailList_4346
                                                                    v3_shape_tail_75_4297]])]))
                                                                    [f_tailList_4346
                                                                    v3_shape_tail_73_4295]])]))
                                                                    [f_tailList_4346
                                                                    v3_shape_tail_71_4293]])]))
                                                                    [f_tailList_4346
                                                                    v3_shape_tail_69_4291]])]))
                                                                    [f_tailList_4346
                                                                    v3_shape_tail_67_4289]])]))
                                                                    [f_tailList_4346
                                                                    v3_shape_tail_65_4287]])]))
                                                                    [f_tailList_4346
                                                                    v3_shape_tail_63_4285]])]))
                                                                    [f_tailList_4346
                                                                    v3_shape_tail_61_4283]])]))
                                                                    [f_tailList_4346
                                                                    v3_shape_tail_59_4281]])]))
                                                                    [f_tailList_4346
                                                                    v3_shape_tail_57_4279]])]))
                                                                    [f_tailList_4346
                                                                    v3_shape_tail_55_4277]])]))
                                                                    [f_tailList_4346
                                                                    v3_shape_tail_53_4275]])]))
                                                                    [f_tailList_4346
                                                                    v3_shape_tail_51_4273]])]))
                                                                    [f_tailList_4346
                                                                    v3_txinfo_fields_4271]])]))
                                                                    [f_sndPair_4349
                                                                    v3_txinfo_pair_4268]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    D_TRANSACTION_4252]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4345
                                                                    v3_shape_tail_128_4254]])
                                                                    [f_tailList_4346
                                                                    v3_shape_tail_128_4254]])]))
                                                             [f_headList_4345
                                                               v3_shape_tail_126_4251]])
                                                          [f_tailList_4346
                                                            v3_shape_tail_126_4251]])]))
                                                 [f_headList_4345
                                                   v3_ctx_fields_4249]])
                                              [f_tailList_4346
                                                v3_ctx_fields_4249]])]))
                                     [f_sndPair_4349 v3_ctx_pair_4246]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])