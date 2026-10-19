(program 1.1.0
[(lam f_ifThenElse_5354
   [(lam f_headList_5355
      [(lam f_tailList_5356
         [(lam f_nullList_5357
            [(lam f_fstPair_5358
               [(lam f_sndPair_5359
                  (lam ctx_0
                    (force
                      [f_ifThenElse_5354
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_5241 (con integer 0))
                            (lam choose_data_case_5240 (con integer 1))
                            (lam choose_data_case_5239 (con integer 2))
                            (lam choose_data_case_5238 (con integer 3))
                            (lam choose_data_case_5237 (con integer 4))
                            (lam choose_data_case_5236 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_5244
                             (force
                               [f_ifThenElse_5354
                                 [(builtin equalsInteger)
                                   [f_fstPair_5358 v3_ctx_pair_5244]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_5247
                                      (force
                                        [f_ifThenElse_5354
                                          [f_nullList_5357 v3_ctx_fields_5247]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_149_5249
                                               [(lam D_TRANSACTION_5250
                                                  (force
                                                    [f_ifThenElse_5354
                                                      [f_nullList_5357
                                                        v3_shape_tail_149_5249]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_151_5252
                                                           [(lam D_REDEEMER_5253
                                                              (force
                                                                [f_ifThenElse_5354
                                                                  [f_nullList_5357
                                                                    v3_shape_tail_151_5252]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_153_5255
                                                                    [(lam SCRIPT_INFO_5256
                                                                    (force
                                                                    [f_ifThenElse_5354
                                                                    [f_nullList_5357
                                                                    v3_shape_tail_153_5255]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5354
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    D_TRANSACTION_5250
                                                                    (lam choose_data_case_5263
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5262
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5261
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5260
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5259
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5258
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_5266
                                                                    (force
                                                                    [f_ifThenElse_5354
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_5358
                                                                    v3_txinfo_pair_5266]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_5269
                                                                    (force
                                                                    [f_ifThenElse_5354
                                                                    [f_nullList_5357
                                                                    v3_txinfo_fields_5269]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_74_5271
                                                                    (force
                                                                    [f_ifThenElse_5354
                                                                    [f_nullList_5357
                                                                    v3_shape_tail_74_5271]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_76_5273
                                                                    (force
                                                                    [f_ifThenElse_5354
                                                                    [f_nullList_5357
                                                                    v3_shape_tail_76_5273]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_78_5275
                                                                    (force
                                                                    [f_ifThenElse_5354
                                                                    [f_nullList_5357
                                                                    v3_shape_tail_78_5275]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_80_5277
                                                                    (force
                                                                    [f_ifThenElse_5354
                                                                    [f_nullList_5357
                                                                    v3_shape_tail_80_5277]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_82_5279
                                                                    (force
                                                                    [f_ifThenElse_5354
                                                                    [f_nullList_5357
                                                                    v3_shape_tail_82_5279]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_84_5281
                                                                    (force
                                                                    [f_ifThenElse_5354
                                                                    [f_nullList_5357
                                                                    v3_shape_tail_84_5281]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_86_5283
                                                                    (force
                                                                    [f_ifThenElse_5354
                                                                    [f_nullList_5357
                                                                    v3_shape_tail_86_5283]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_88_5285
                                                                    (force
                                                                    [f_ifThenElse_5354
                                                                    [f_nullList_5357
                                                                    v3_shape_tail_88_5285]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_90_5287
                                                                    (force
                                                                    [f_ifThenElse_5354
                                                                    [f_nullList_5357
                                                                    v3_shape_tail_90_5287]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_92_5289
                                                                    (force
                                                                    [f_ifThenElse_5354
                                                                    [f_nullList_5357
                                                                    v3_shape_tail_92_5289]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_94_5291
                                                                    (force
                                                                    [f_ifThenElse_5354
                                                                    [f_nullList_5357
                                                                    v3_shape_tail_94_5291]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_96_5293
                                                                    (force
                                                                    [f_ifThenElse_5354
                                                                    [f_nullList_5357
                                                                    v3_shape_tail_96_5293]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_98_5295
                                                                    (force
                                                                    [f_ifThenElse_5354
                                                                    [f_nullList_5357
                                                                    v3_shape_tail_98_5295]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_100_5297
                                                                    (force
                                                                    [f_ifThenElse_5354
                                                                    [f_nullList_5357
                                                                    v3_shape_tail_100_5297]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_102_5299
                                                                    (force
                                                                    [f_ifThenElse_5354
                                                                    [f_nullList_5357
                                                                    v3_shape_tail_102_5299]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5354
                                                                    [f_nullList_5357
                                                                    [f_tailList_5356
                                                                    v3_shape_tail_102_5299]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5354
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_5256
                                                                    (lam choose_data_case_5308
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5307
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5306
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5305
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5304
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5303
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_5311
                                                                    (force
                                                                    [f_ifThenElse_5354
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_5358
                                                                    v3_si_pair_5311]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_5314
                                                                    (force
                                                                    [f_ifThenElse_5354
                                                                    [f_nullList_5357
                                                                    v3_si_fields_5314]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_53_5316
                                                                    [(lam CURRENT_SPENDING_UTXO_5317
                                                                    (force
                                                                    [f_ifThenElse_5354
                                                                    [f_nullList_5357
                                                                    v3_shape_tail_53_5316]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_55_5319
                                                                    [(lam v3_maybeDatum_5320
                                                                    (force
                                                                    [f_ifThenElse_5354
                                                                    [f_nullList_5357
                                                                    v3_shape_tail_55_5319]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5354
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_5320
                                                                    (lam choose_data_case_5327
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5326
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5325
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5324
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5323
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5322
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_5330
                                                                    (force
                                                                    [f_ifThenElse_5354
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_5358
                                                                    v3_md_pair_5330]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_5333
                                                                    (force
                                                                    [f_ifThenElse_5354
                                                                    [f_nullList_5357
                                                                    v3_md_fields_5333]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_37_5335
                                                                    [(lam D_DATUM_5336
                                                                    (force
                                                                    [f_ifThenElse_5354
                                                                    [f_nullList_5357
                                                                    v3_shape_tail_37_5335]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5354
                                                                    [(builtin equalsData)
                                                                    [f_headList_5355
                                                                    [f_sndPair_5359
                                                                    [(builtin unConstrData)
                                                                    [f_headList_5355
                                                                    [f_tailList_5356
                                                                    [f_tailList_5356
                                                                    [f_sndPair_5359
                                                                    [(builtin unConstrData)
                                                                    [f_headList_5355
                                                                    [(builtin unListData)
                                                                    [f_headList_5355
                                                                    [f_tailList_5356
                                                                    [f_tailList_5356
                                                                    v3_txinfo_fields_5269]]]]]]]]]]]]]
                                                                    [(builtin bData)
                                                                    (con bytestring #6f6b)]]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_5355
                                                                    v3_md_fields_5333]])
                                                                    [f_tailList_5356
                                                                    v3_md_fields_5333]])]))
                                                                    [f_sndPair_5359
                                                                    v3_md_pair_5330]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_5320]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_5355
                                                                    v3_shape_tail_53_5316]])
                                                                    [f_tailList_5356
                                                                    v3_shape_tail_53_5316]])]))
                                                                    [f_headList_5355
                                                                    v3_si_fields_5314]])
                                                                    [f_tailList_5356
                                                                    v3_si_fields_5314]])]))
                                                                    [f_sndPair_5359
                                                                    v3_si_pair_5311]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_5256]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_5356
                                                                    v3_shape_tail_100_5297]])]))
                                                                    [f_tailList_5356
                                                                    v3_shape_tail_98_5295]])]))
                                                                    [f_tailList_5356
                                                                    v3_shape_tail_96_5293]])]))
                                                                    [f_tailList_5356
                                                                    v3_shape_tail_94_5291]])]))
                                                                    [f_tailList_5356
                                                                    v3_shape_tail_92_5289]])]))
                                                                    [f_tailList_5356
                                                                    v3_shape_tail_90_5287]])]))
                                                                    [f_tailList_5356
                                                                    v3_shape_tail_88_5285]])]))
                                                                    [f_tailList_5356
                                                                    v3_shape_tail_86_5283]])]))
                                                                    [f_tailList_5356
                                                                    v3_shape_tail_84_5281]])]))
                                                                    [f_tailList_5356
                                                                    v3_shape_tail_82_5279]])]))
                                                                    [f_tailList_5356
                                                                    v3_shape_tail_80_5277]])]))
                                                                    [f_tailList_5356
                                                                    v3_shape_tail_78_5275]])]))
                                                                    [f_tailList_5356
                                                                    v3_shape_tail_76_5273]])]))
                                                                    [f_tailList_5356
                                                                    v3_shape_tail_74_5271]])]))
                                                                    [f_tailList_5356
                                                                    v3_txinfo_fields_5269]])]))
                                                                    [f_sndPair_5359
                                                                    v3_txinfo_pair_5266]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    D_TRANSACTION_5250]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_5355
                                                                    v3_shape_tail_151_5252]])
                                                                    [f_tailList_5356
                                                                    v3_shape_tail_151_5252]])]))
                                                             [f_headList_5355
                                                               v3_shape_tail_149_5249]])
                                                          [f_tailList_5356
                                                            v3_shape_tail_149_5249]])]))
                                                 [f_headList_5355
                                                   v3_ctx_fields_5247]])
                                              [f_tailList_5356
                                                v3_ctx_fields_5247]])]))
                                     [f_sndPair_5359 v3_ctx_pair_5244]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])