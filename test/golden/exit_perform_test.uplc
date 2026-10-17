(program 1.1.0
[(lam f_ifThenElse_5447
   [(lam f_headList_5448
      [(lam f_tailList_5449
         [(lam f_nullList_5450
            [(lam f_fstPair_5451
               [(lam f_sndPair_5452
                  (lam ctx_0
                    (force
                      [f_ifThenElse_5447
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_5332 (con integer 0))
                            (lam choose_data_case_5331 (con integer 1))
                            (lam choose_data_case_5330 (con integer 2))
                            (lam choose_data_case_5329 (con integer 3))
                            (lam choose_data_case_5328 (con integer 4))
                            (lam choose_data_case_5327 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_5335
                             (force
                               [f_ifThenElse_5447
                                 [(builtin equalsInteger)
                                   [f_fstPair_5451 v3_ctx_pair_5335]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_5338
                                      (force
                                        [f_ifThenElse_5447
                                          [f_nullList_5450 v3_ctx_fields_5338]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_133_5340
                                               [(lam D_TRANSACTION_5341
                                                  (force
                                                    [f_ifThenElse_5447
                                                      [f_nullList_5450
                                                        v3_shape_tail_133_5340]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_135_5343
                                                           [(lam D_REDEEMER_5344
                                                              (force
                                                                [f_ifThenElse_5447
                                                                  [f_nullList_5450
                                                                    v3_shape_tail_135_5343]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_137_5346
                                                                    [(lam SCRIPT_INFO_5347
                                                                    (force
                                                                    [f_ifThenElse_5447
                                                                    [f_nullList_5450
                                                                    v3_shape_tail_137_5346]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5447
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    D_TRANSACTION_5341
                                                                    (lam choose_data_case_5354
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5353
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5352
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5351
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5350
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5349
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_5357
                                                                    (force
                                                                    [f_ifThenElse_5447
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_5451
                                                                    v3_txinfo_pair_5357]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_5360
                                                                    (force
                                                                    [f_ifThenElse_5447
                                                                    [f_nullList_5450
                                                                    v3_txinfo_fields_5360]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_58_5362
                                                                    (force
                                                                    [f_ifThenElse_5447
                                                                    [f_nullList_5450
                                                                    v3_shape_tail_58_5362]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_60_5364
                                                                    (force
                                                                    [f_ifThenElse_5447
                                                                    [f_nullList_5450
                                                                    v3_shape_tail_60_5364]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_62_5366
                                                                    (force
                                                                    [f_ifThenElse_5447
                                                                    [f_nullList_5450
                                                                    v3_shape_tail_62_5366]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_64_5368
                                                                    (force
                                                                    [f_ifThenElse_5447
                                                                    [f_nullList_5450
                                                                    v3_shape_tail_64_5368]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_66_5370
                                                                    (force
                                                                    [f_ifThenElse_5447
                                                                    [f_nullList_5450
                                                                    v3_shape_tail_66_5370]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_68_5372
                                                                    (force
                                                                    [f_ifThenElse_5447
                                                                    [f_nullList_5450
                                                                    v3_shape_tail_68_5372]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_70_5374
                                                                    (force
                                                                    [f_ifThenElse_5447
                                                                    [f_nullList_5450
                                                                    v3_shape_tail_70_5374]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_72_5376
                                                                    (force
                                                                    [f_ifThenElse_5447
                                                                    [f_nullList_5450
                                                                    v3_shape_tail_72_5376]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_74_5378
                                                                    (force
                                                                    [f_ifThenElse_5447
                                                                    [f_nullList_5450
                                                                    v3_shape_tail_74_5378]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_76_5380
                                                                    (force
                                                                    [f_ifThenElse_5447
                                                                    [f_nullList_5450
                                                                    v3_shape_tail_76_5380]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_78_5382
                                                                    (force
                                                                    [f_ifThenElse_5447
                                                                    [f_nullList_5450
                                                                    v3_shape_tail_78_5382]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_80_5384
                                                                    (force
                                                                    [f_ifThenElse_5447
                                                                    [f_nullList_5450
                                                                    v3_shape_tail_80_5384]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_82_5386
                                                                    (force
                                                                    [f_ifThenElse_5447
                                                                    [f_nullList_5450
                                                                    v3_shape_tail_82_5386]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_84_5388
                                                                    (force
                                                                    [f_ifThenElse_5447
                                                                    [f_nullList_5450
                                                                    v3_shape_tail_84_5388]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_86_5390
                                                                    (force
                                                                    [f_ifThenElse_5447
                                                                    [f_nullList_5450
                                                                    v3_shape_tail_86_5390]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5447
                                                                    [f_nullList_5450
                                                                    [f_tailList_5449
                                                                    v3_shape_tail_86_5390]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5447
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_5347
                                                                    (lam choose_data_case_5399
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5398
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5397
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5396
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5395
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5394
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_5402
                                                                    (force
                                                                    [f_ifThenElse_5447
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_5451
                                                                    v3_si_pair_5402]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_5405
                                                                    (force
                                                                    [f_ifThenElse_5447
                                                                    [f_nullList_5450
                                                                    v3_si_fields_5405]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_37_5407
                                                                    [(lam CURRENT_SPENDING_UTXO_5408
                                                                    (force
                                                                    [f_ifThenElse_5447
                                                                    [f_nullList_5450
                                                                    v3_shape_tail_37_5407]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_39_5410
                                                                    [(lam v3_maybeDatum_5411
                                                                    (force
                                                                    [f_ifThenElse_5447
                                                                    [f_nullList_5450
                                                                    v3_shape_tail_39_5410]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5447
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_5411
                                                                    (lam choose_data_case_5418
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5417
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5416
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5415
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5414
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5413
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_5421
                                                                    (force
                                                                    [f_ifThenElse_5447
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_5451
                                                                    v3_md_pair_5421]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_5424
                                                                    (force
                                                                    [f_ifThenElse_5447
                                                                    [f_nullList_5450
                                                                    v3_md_fields_5424]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_21_5426
                                                                    [(lam D_DATUM_5427
                                                                    (force
                                                                    [f_ifThenElse_5447
                                                                    [f_nullList_5450
                                                                    v3_shape_tail_21_5426]
                                                                    (delay
                                                                    [(lam f_5441
                                                                    [(lam x_5444
                                                                    [f_5441
                                                                    (lam v_5445
                                                                    [x_5444
                                                                    x_5444
                                                                    v_5445])])
                                                                    (lam x_5442
                                                                    [f_5441
                                                                    (lam v_5443
                                                                    [x_5442
                                                                    x_5442
                                                                    v_5443])])])
                                                                    (lam self_2_5429
                                                                    (lam WS_IDX_5430
                                                                    (lam exit_flag_3_5431
                                                                    (force
                                                                    [f_ifThenElse_5447
                                                                    [(builtin equalsInteger)
                                                                    exit_flag_3_5431
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5447
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 10)
                                                                    WS_IDX_5430]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5447
                                                                    [(builtin equalsInteger)
                                                                    WS_IDX_5430
                                                                    (con integer 5)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5447
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 5)
                                                                    WS_IDX_5430]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [self_2_5429
                                                                    [(builtin addInteger)
                                                                    WS_IDX_5430
                                                                    (con integer 1)]
                                                                    (con integer 1)])]))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5447
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 5)
                                                                    WS_IDX_5430]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [self_2_5429
                                                                    [(builtin addInteger)
                                                                    WS_IDX_5430
                                                                    (con integer 1)]
                                                                    exit_flag_3_5431])]))]))]))]))))
                                                                    (con integer 1)
                                                                    (con integer 0)])
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_5448
                                                                    v3_md_fields_5424]])
                                                                    [f_tailList_5449
                                                                    v3_md_fields_5424]])]))
                                                                    [f_sndPair_5452
                                                                    v3_md_pair_5421]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_5411]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_5448
                                                                    v3_shape_tail_37_5407]])
                                                                    [f_tailList_5449
                                                                    v3_shape_tail_37_5407]])]))
                                                                    [f_headList_5448
                                                                    v3_si_fields_5405]])
                                                                    [f_tailList_5449
                                                                    v3_si_fields_5405]])]))
                                                                    [f_sndPair_5452
                                                                    v3_si_pair_5402]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_5347]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_5449
                                                                    v3_shape_tail_84_5388]])]))
                                                                    [f_tailList_5449
                                                                    v3_shape_tail_82_5386]])]))
                                                                    [f_tailList_5449
                                                                    v3_shape_tail_80_5384]])]))
                                                                    [f_tailList_5449
                                                                    v3_shape_tail_78_5382]])]))
                                                                    [f_tailList_5449
                                                                    v3_shape_tail_76_5380]])]))
                                                                    [f_tailList_5449
                                                                    v3_shape_tail_74_5378]])]))
                                                                    [f_tailList_5449
                                                                    v3_shape_tail_72_5376]])]))
                                                                    [f_tailList_5449
                                                                    v3_shape_tail_70_5374]])]))
                                                                    [f_tailList_5449
                                                                    v3_shape_tail_68_5372]])]))
                                                                    [f_tailList_5449
                                                                    v3_shape_tail_66_5370]])]))
                                                                    [f_tailList_5449
                                                                    v3_shape_tail_64_5368]])]))
                                                                    [f_tailList_5449
                                                                    v3_shape_tail_62_5366]])]))
                                                                    [f_tailList_5449
                                                                    v3_shape_tail_60_5364]])]))
                                                                    [f_tailList_5449
                                                                    v3_shape_tail_58_5362]])]))
                                                                    [f_tailList_5449
                                                                    v3_txinfo_fields_5360]])]))
                                                                    [f_sndPair_5452
                                                                    v3_txinfo_pair_5357]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    D_TRANSACTION_5341]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_5448
                                                                    v3_shape_tail_135_5343]])
                                                                    [f_tailList_5449
                                                                    v3_shape_tail_135_5343]])]))
                                                             [f_headList_5448
                                                               v3_shape_tail_133_5340]])
                                                          [f_tailList_5449
                                                            v3_shape_tail_133_5340]])]))
                                                 [f_headList_5448
                                                   v3_ctx_fields_5338]])
                                              [f_tailList_5449
                                                v3_ctx_fields_5338]])]))
                                     [f_sndPair_5452 v3_ctx_pair_5335]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])