(program 1.1.0
[(lam f_ifThenElse_4340
   [(lam f_headList_4341
      [(lam f_tailList_4342
         [(lam f_nullList_4343
            [(lam f_fstPair_4344
               [(lam f_sndPair_4345
                  (lam ctx_0
                    (force
                      [f_ifThenElse_4340
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_4239 (con integer 0))
                            (lam choose_data_case_4238 (con integer 1))
                            (lam choose_data_case_4237 (con integer 2))
                            (lam choose_data_case_4236 (con integer 3))
                            (lam choose_data_case_4235 (con integer 4))
                            (lam choose_data_case_4234 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_4242
                             (force
                               [f_ifThenElse_4340
                                 [(builtin equalsInteger)
                                   [f_fstPair_4344 v3_ctx_pair_4242]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_4245
                                      (force
                                        [f_ifThenElse_4340
                                          [f_nullList_4343 v3_ctx_fields_4245]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_126_4247
                                               [(lam SCRIPT_TRANSACTION_RECORD_4248
                                                  (force
                                                    [f_ifThenElse_4340
                                                      [f_nullList_4343
                                                        v3_shape_tail_126_4247]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_128_4250
                                                           [(lam REDEEMER_RECORD_4251
                                                              (force
                                                                [f_ifThenElse_4340
                                                                  [f_nullList_4343
                                                                    v3_shape_tail_128_4250]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_130_4253
                                                                    [(lam SCRIPT_INFO_4254
                                                                    (force
                                                                    [f_ifThenElse_4340
                                                                    [f_nullList_4343
                                                                    v3_shape_tail_130_4253]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4340
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_TRANSACTION_RECORD_4248
                                                                    (lam choose_data_case_4261
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4260
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4259
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4258
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4257
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4256
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_4264
                                                                    (force
                                                                    [f_ifThenElse_4340
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4344
                                                                    v3_txinfo_pair_4264]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_4267
                                                                    (force
                                                                    [f_ifThenElse_4340
                                                                    [f_nullList_4343
                                                                    v3_txinfo_fields_4267]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_51_4269
                                                                    (force
                                                                    [f_ifThenElse_4340
                                                                    [f_nullList_4343
                                                                    v3_shape_tail_51_4269]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_53_4271
                                                                    (force
                                                                    [f_ifThenElse_4340
                                                                    [f_nullList_4343
                                                                    v3_shape_tail_53_4271]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_55_4273
                                                                    (force
                                                                    [f_ifThenElse_4340
                                                                    [f_nullList_4343
                                                                    v3_shape_tail_55_4273]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_57_4275
                                                                    (force
                                                                    [f_ifThenElse_4340
                                                                    [f_nullList_4343
                                                                    v3_shape_tail_57_4275]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_59_4277
                                                                    (force
                                                                    [f_ifThenElse_4340
                                                                    [f_nullList_4343
                                                                    v3_shape_tail_59_4277]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_61_4279
                                                                    (force
                                                                    [f_ifThenElse_4340
                                                                    [f_nullList_4343
                                                                    v3_shape_tail_61_4279]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_63_4281
                                                                    (force
                                                                    [f_ifThenElse_4340
                                                                    [f_nullList_4343
                                                                    v3_shape_tail_63_4281]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_65_4283
                                                                    (force
                                                                    [f_ifThenElse_4340
                                                                    [f_nullList_4343
                                                                    v3_shape_tail_65_4283]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_67_4285
                                                                    (force
                                                                    [f_ifThenElse_4340
                                                                    [f_nullList_4343
                                                                    v3_shape_tail_67_4285]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_69_4287
                                                                    (force
                                                                    [f_ifThenElse_4340
                                                                    [f_nullList_4343
                                                                    v3_shape_tail_69_4287]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_71_4289
                                                                    (force
                                                                    [f_ifThenElse_4340
                                                                    [f_nullList_4343
                                                                    v3_shape_tail_71_4289]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_73_4291
                                                                    (force
                                                                    [f_ifThenElse_4340
                                                                    [f_nullList_4343
                                                                    v3_shape_tail_73_4291]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_75_4293
                                                                    (force
                                                                    [f_ifThenElse_4340
                                                                    [f_nullList_4343
                                                                    v3_shape_tail_75_4293]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_77_4295
                                                                    (force
                                                                    [f_ifThenElse_4340
                                                                    [f_nullList_4343
                                                                    v3_shape_tail_77_4295]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_79_4297
                                                                    (force
                                                                    [f_ifThenElse_4340
                                                                    [f_nullList_4343
                                                                    v3_shape_tail_79_4297]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4340
                                                                    [f_nullList_4343
                                                                    [f_tailList_4342
                                                                    v3_shape_tail_79_4297]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4340
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_4254
                                                                    (lam choose_data_case_4306
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4305
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4304
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4303
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4302
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4301
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_4309
                                                                    (force
                                                                    [f_ifThenElse_4340
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4344
                                                                    v3_si_pair_4309]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_4312
                                                                    (force
                                                                    [f_ifThenElse_4340
                                                                    [f_nullList_4343
                                                                    v3_si_fields_4312]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_30_4314
                                                                    [(lam CURRENT_SPENDING_UTXO_4315
                                                                    (force
                                                                    [f_ifThenElse_4340
                                                                    [f_nullList_4343
                                                                    v3_shape_tail_30_4314]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_32_4317
                                                                    [(lam v3_maybeDatum_4318
                                                                    (force
                                                                    [f_ifThenElse_4340
                                                                    [f_nullList_4343
                                                                    v3_shape_tail_32_4317]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4340
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_4318
                                                                    (lam choose_data_case_4325
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4324
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4323
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4322
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4321
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4320
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_4328
                                                                    (force
                                                                    [f_ifThenElse_4340
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4344
                                                                    v3_md_pair_4328]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_4331
                                                                    (force
                                                                    [f_ifThenElse_4340
                                                                    [f_nullList_4343
                                                                    v3_md_fields_4331]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_14_4333
                                                                    [(lam DATUM_RECORD_4334
                                                                    (force
                                                                    [f_ifThenElse_4340
                                                                    [f_nullList_4343
                                                                    v3_shape_tail_14_4333]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4341
                                                                    v3_md_fields_4331]])
                                                                    [f_tailList_4342
                                                                    v3_md_fields_4331]])]))
                                                                    [f_sndPair_4345
                                                                    v3_md_pair_4328]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_4318]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4341
                                                                    v3_shape_tail_30_4314]])
                                                                    [f_tailList_4342
                                                                    v3_shape_tail_30_4314]])]))
                                                                    [f_headList_4341
                                                                    v3_si_fields_4312]])
                                                                    [f_tailList_4342
                                                                    v3_si_fields_4312]])]))
                                                                    [f_sndPair_4345
                                                                    v3_si_pair_4309]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_4254]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_4342
                                                                    v3_shape_tail_77_4295]])]))
                                                                    [f_tailList_4342
                                                                    v3_shape_tail_75_4293]])]))
                                                                    [f_tailList_4342
                                                                    v3_shape_tail_73_4291]])]))
                                                                    [f_tailList_4342
                                                                    v3_shape_tail_71_4289]])]))
                                                                    [f_tailList_4342
                                                                    v3_shape_tail_69_4287]])]))
                                                                    [f_tailList_4342
                                                                    v3_shape_tail_67_4285]])]))
                                                                    [f_tailList_4342
                                                                    v3_shape_tail_65_4283]])]))
                                                                    [f_tailList_4342
                                                                    v3_shape_tail_63_4281]])]))
                                                                    [f_tailList_4342
                                                                    v3_shape_tail_61_4279]])]))
                                                                    [f_tailList_4342
                                                                    v3_shape_tail_59_4277]])]))
                                                                    [f_tailList_4342
                                                                    v3_shape_tail_57_4275]])]))
                                                                    [f_tailList_4342
                                                                    v3_shape_tail_55_4273]])]))
                                                                    [f_tailList_4342
                                                                    v3_shape_tail_53_4271]])]))
                                                                    [f_tailList_4342
                                                                    v3_shape_tail_51_4269]])]))
                                                                    [f_tailList_4342
                                                                    v3_txinfo_fields_4267]])]))
                                                                    [f_sndPair_4345
                                                                    v3_txinfo_pair_4264]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_TRANSACTION_RECORD_4248]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4341
                                                                    v3_shape_tail_128_4250]])
                                                                    [f_tailList_4342
                                                                    v3_shape_tail_128_4250]])]))
                                                             [f_headList_4341
                                                               v3_shape_tail_126_4247]])
                                                          [f_tailList_4342
                                                            v3_shape_tail_126_4247]])]))
                                                 [f_headList_4341
                                                   v3_ctx_fields_4245]])
                                              [f_tailList_4342
                                                v3_ctx_fields_4245]])]))
                                     [f_sndPair_4345 v3_ctx_pair_4242]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])