(program 1.1.0
[(lam f_ifThenElse_11512
   [(lam f_headList_11513
      [(lam f_tailList_11514
         [(lam f_nullList_11515
            [(lam f_fstPair_11516
               [(lam f_sndPair_11517
                  [(lam Z_11506
                     (lam ctx_0
                       (force
                         [f_ifThenElse_11512
                           [(builtin equalsInteger)
                             [(force (builtin chooseData))
                               ctx_0
                               (lam choose_data_case_11336 (con integer 0))
                               (lam choose_data_case_11335 (con integer 1))
                               (lam choose_data_case_11334 (con integer 2))
                               (lam choose_data_case_11333 (con integer 3))
                               (lam choose_data_case_11332 (con integer 4))
                               (lam choose_data_case_11331 (con integer 5))]
                             (con integer 0)]
                           (delay
                             [(lam v3_ctx_pair_11339
                                (force
                                  [f_ifThenElse_11512
                                    [(builtin equalsInteger)
                                      [f_fstPair_11516 v3_ctx_pair_11339]
                                      (con integer 0)]
                                    (delay
                                      [(lam v3_ctx_fields_11342
                                         (force
                                           [f_ifThenElse_11512
                                             [f_nullList_11515
                                               v3_ctx_fields_11342]
                                             (delay (error))
                                             (delay
                                               [(lam v3_shape_tail_225_11344
                                                  [(lam LOCK_TRANSACTION_11345
                                                     (force
                                                       [f_ifThenElse_11512
                                                         [f_nullList_11515
                                                           v3_shape_tail_225_11344]
                                                         (delay (error))
                                                         (delay
                                                           [(lam v3_shape_tail_227_11347
                                                              [(lam LOCK_REDEEMER_11348
                                                                 (force
                                                                   [f_ifThenElse_11512
                                                                    [f_nullList_11515
                                                                    v3_shape_tail_227_11347]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_229_11350
                                                                    [(lam SCRIPT_INFO_11351
                                                                    (force
                                                                    [f_ifThenElse_11512
                                                                    [f_nullList_11515
                                                                    v3_shape_tail_229_11350]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_11512
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    LOCK_TRANSACTION_11345
                                                                    (lam choose_data_case_11358
                                                                    (con integer 0))
                                                                    (lam choose_data_case_11357
                                                                    (con integer 1))
                                                                    (lam choose_data_case_11356
                                                                    (con integer 2))
                                                                    (lam choose_data_case_11355
                                                                    (con integer 3))
                                                                    (lam choose_data_case_11354
                                                                    (con integer 4))
                                                                    (lam choose_data_case_11353
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_11361
                                                                    (force
                                                                    [f_ifThenElse_11512
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_11516
                                                                    v3_txinfo_pair_11361]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_11364
                                                                    (force
                                                                    [f_ifThenElse_11512
                                                                    [f_nullList_11515
                                                                    v3_txinfo_fields_11364]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_150_11366
                                                                    (force
                                                                    [f_ifThenElse_11512
                                                                    [f_nullList_11515
                                                                    v3_shape_tail_150_11366]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_152_11368
                                                                    (force
                                                                    [f_ifThenElse_11512
                                                                    [f_nullList_11515
                                                                    v3_shape_tail_152_11368]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_154_11370
                                                                    (force
                                                                    [f_ifThenElse_11512
                                                                    [f_nullList_11515
                                                                    v3_shape_tail_154_11370]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_156_11372
                                                                    (force
                                                                    [f_ifThenElse_11512
                                                                    [f_nullList_11515
                                                                    v3_shape_tail_156_11372]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_158_11374
                                                                    (force
                                                                    [f_ifThenElse_11512
                                                                    [f_nullList_11515
                                                                    v3_shape_tail_158_11374]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_160_11376
                                                                    (force
                                                                    [f_ifThenElse_11512
                                                                    [f_nullList_11515
                                                                    v3_shape_tail_160_11376]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_162_11378
                                                                    (force
                                                                    [f_ifThenElse_11512
                                                                    [f_nullList_11515
                                                                    v3_shape_tail_162_11378]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_164_11380
                                                                    (force
                                                                    [f_ifThenElse_11512
                                                                    [f_nullList_11515
                                                                    v3_shape_tail_164_11380]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_166_11382
                                                                    (force
                                                                    [f_ifThenElse_11512
                                                                    [f_nullList_11515
                                                                    v3_shape_tail_166_11382]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_168_11384
                                                                    (force
                                                                    [f_ifThenElse_11512
                                                                    [f_nullList_11515
                                                                    v3_shape_tail_168_11384]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_170_11386
                                                                    (force
                                                                    [f_ifThenElse_11512
                                                                    [f_nullList_11515
                                                                    v3_shape_tail_170_11386]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_172_11388
                                                                    (force
                                                                    [f_ifThenElse_11512
                                                                    [f_nullList_11515
                                                                    v3_shape_tail_172_11388]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_174_11390
                                                                    (force
                                                                    [f_ifThenElse_11512
                                                                    [f_nullList_11515
                                                                    v3_shape_tail_174_11390]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_176_11392
                                                                    (force
                                                                    [f_ifThenElse_11512
                                                                    [f_nullList_11515
                                                                    v3_shape_tail_176_11392]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_178_11394
                                                                    (force
                                                                    [f_ifThenElse_11512
                                                                    [f_nullList_11515
                                                                    v3_shape_tail_178_11394]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_11512
                                                                    [f_nullList_11515
                                                                    [f_tailList_11514
                                                                    v3_shape_tail_178_11394]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_11512
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_11351
                                                                    (lam choose_data_case_11403
                                                                    (con integer 0))
                                                                    (lam choose_data_case_11402
                                                                    (con integer 1))
                                                                    (lam choose_data_case_11401
                                                                    (con integer 2))
                                                                    (lam choose_data_case_11400
                                                                    (con integer 3))
                                                                    (lam choose_data_case_11399
                                                                    (con integer 4))
                                                                    (lam choose_data_case_11398
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_11406
                                                                    (force
                                                                    [f_ifThenElse_11512
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_11516
                                                                    v3_si_pair_11406]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_11409
                                                                    (force
                                                                    [f_ifThenElse_11512
                                                                    [f_nullList_11515
                                                                    v3_si_fields_11409]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_129_11411
                                                                    [(lam CURRENT_SPENDING_UTXO_11412
                                                                    (force
                                                                    [f_ifThenElse_11512
                                                                    [f_nullList_11515
                                                                    v3_shape_tail_129_11411]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_131_11414
                                                                    [(lam v3_maybeDatum_11415
                                                                    (force
                                                                    [f_ifThenElse_11512
                                                                    [f_nullList_11515
                                                                    v3_shape_tail_131_11414]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_11512
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_11415
                                                                    (lam choose_data_case_11422
                                                                    (con integer 0))
                                                                    (lam choose_data_case_11421
                                                                    (con integer 1))
                                                                    (lam choose_data_case_11420
                                                                    (con integer 2))
                                                                    (lam choose_data_case_11419
                                                                    (con integer 3))
                                                                    (lam choose_data_case_11418
                                                                    (con integer 4))
                                                                    (lam choose_data_case_11417
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_11425
                                                                    (force
                                                                    [f_ifThenElse_11512
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_11516
                                                                    v3_md_pair_11425]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_11428
                                                                    (force
                                                                    [f_ifThenElse_11512
                                                                    [f_nullList_11515
                                                                    v3_md_fields_11428]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_113_11430
                                                                    [(lam LOCK_DATUM_11431
                                                                    (force
                                                                    [f_ifThenElse_11512
                                                                    [f_nullList_11515
                                                                    v3_shape_tail_113_11430]
                                                                    (delay
                                                                    [Z_11506
                                                                    (lam ri_self_48_11436
                                                                    (lam ri_lst_49_11437
                                                                    (force
                                                                    [f_ifThenElse_11512
                                                                    [f_nullList_11515
                                                                    ri_lst_49_11437]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam ri_to_flds_57_11445
                                                                    [(lam ri_cred_pair_61_11450
                                                                    (force
                                                                    [f_ifThenElse_11512
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_11516
                                                                    ri_cred_pair_61_11450]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_11512
                                                                    [(builtin equalsByteString)
                                                                    [(builtin unBData)
                                                                    [f_headList_11513
                                                                    [f_sndPair_11517
                                                                    ri_cred_pair_61_11450]]]
                                                                    (con bytestring #cdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcd)]
                                                                    (delay
                                                                    [(lam ri_dpair_73_11462
                                                                    (force
                                                                    [f_ifThenElse_11512
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_11516
                                                                    ri_dpair_73_11462]
                                                                    (con integer 2)]
                                                                    (delay
                                                                    [(lam PRICE_FEED_11466
                                                                    [(lam link_fields_cached_lock_datum_1_11469
                                                                    (force
                                                                    [f_ifThenElse_11512
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_11513
                                                                    link_fields_cached_lock_datum_1_11469]]
                                                                    [(builtin unIData)
                                                                    [f_headList_11513
                                                                    [f_tailList_11514
                                                                    [f_sndPair_11517
                                                                    [(builtin unConstrData)
                                                                    PRICE_FEED_11466]]]]]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_11512
                                                                    [Z_11506
                                                                    (lam contains_rec_11485
                                                                    (lam elem_11486
                                                                    (lam lst_11487
                                                                    (force
                                                                    [f_ifThenElse_11512
                                                                    [f_nullList_11515
                                                                    lst_11487]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_11512
                                                                    [(builtin equalsData)
                                                                    elem_11486
                                                                    [f_headList_11513
                                                                    lst_11487]]
                                                                    (delay
                                                                    (con bool True))
                                                                    (delay
                                                                    [contains_rec_11485
                                                                    elem_11486
                                                                    [f_tailList_11514
                                                                    lst_11487]])]))]))))
                                                                    [f_headList_11513
                                                                    [f_tailList_11514
                                                                    link_fields_cached_lock_datum_1_11469]]
                                                                    [(builtin unListData)
                                                                    [f_headList_11513
                                                                    [f_tailList_11514
                                                                    [f_tailList_11514
                                                                    [f_tailList_11514
                                                                    [f_tailList_11514
                                                                    [f_tailList_11514
                                                                    [f_tailList_11514
                                                                    [f_tailList_11514
                                                                    [f_tailList_11514
                                                                    [f_sndPair_11517
                                                                    [(builtin unConstrData)
                                                                    LOCK_TRANSACTION_11345]]]]]]]]]]]]]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_sndPair_11517
                                                                    [(builtin unConstrData)
                                                                    LOCK_DATUM_11431]]])
                                                                    [f_headList_11513
                                                                    [f_sndPair_11517
                                                                    ri_dpair_73_11462]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    [f_headList_11513
                                                                    [f_tailList_11514
                                                                    [f_tailList_11514
                                                                    ri_to_flds_57_11445]]]]])
                                                                    (delay
                                                                    [ri_self_48_11436
                                                                    [f_tailList_11514
                                                                    ri_lst_49_11437]])]))
                                                                    (delay
                                                                    [ri_self_48_11436
                                                                    [f_tailList_11514
                                                                    ri_lst_49_11437]])]))
                                                                    [(builtin unConstrData)
                                                                    [f_headList_11513
                                                                    [f_sndPair_11517
                                                                    [(builtin unConstrData)
                                                                    [f_headList_11513
                                                                    ri_to_flds_57_11445]]]]]])
                                                                    [f_sndPair_11517
                                                                    [(builtin unConstrData)
                                                                    [f_headList_11513
                                                                    [f_tailList_11514
                                                                    [f_sndPair_11517
                                                                    [(builtin unConstrData)
                                                                    [f_headList_11513
                                                                    ri_lst_49_11437]]]]]]]])])))
                                                                    [(builtin unListData)
                                                                    [f_headList_11513
                                                                    [f_tailList_11514
                                                                    v3_txinfo_fields_11364]]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_11513
                                                                    v3_md_fields_11428]])
                                                                    [f_tailList_11514
                                                                    v3_md_fields_11428]])]))
                                                                    [f_sndPair_11517
                                                                    v3_md_pair_11425]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_11415]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_11513
                                                                    v3_shape_tail_129_11411]])
                                                                    [f_tailList_11514
                                                                    v3_shape_tail_129_11411]])]))
                                                                    [f_headList_11513
                                                                    v3_si_fields_11409]])
                                                                    [f_tailList_11514
                                                                    v3_si_fields_11409]])]))
                                                                    [f_sndPair_11517
                                                                    v3_si_pair_11406]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_11351]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_11514
                                                                    v3_shape_tail_176_11392]])]))
                                                                    [f_tailList_11514
                                                                    v3_shape_tail_174_11390]])]))
                                                                    [f_tailList_11514
                                                                    v3_shape_tail_172_11388]])]))
                                                                    [f_tailList_11514
                                                                    v3_shape_tail_170_11386]])]))
                                                                    [f_tailList_11514
                                                                    v3_shape_tail_168_11384]])]))
                                                                    [f_tailList_11514
                                                                    v3_shape_tail_166_11382]])]))
                                                                    [f_tailList_11514
                                                                    v3_shape_tail_164_11380]])]))
                                                                    [f_tailList_11514
                                                                    v3_shape_tail_162_11378]])]))
                                                                    [f_tailList_11514
                                                                    v3_shape_tail_160_11376]])]))
                                                                    [f_tailList_11514
                                                                    v3_shape_tail_158_11374]])]))
                                                                    [f_tailList_11514
                                                                    v3_shape_tail_156_11372]])]))
                                                                    [f_tailList_11514
                                                                    v3_shape_tail_154_11370]])]))
                                                                    [f_tailList_11514
                                                                    v3_shape_tail_152_11368]])]))
                                                                    [f_tailList_11514
                                                                    v3_shape_tail_150_11366]])]))
                                                                    [f_tailList_11514
                                                                    v3_txinfo_fields_11364]])]))
                                                                    [f_sndPair_11517
                                                                    v3_txinfo_pair_11361]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    LOCK_TRANSACTION_11345]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_11513
                                                                    v3_shape_tail_227_11347]])
                                                                    [f_tailList_11514
                                                                    v3_shape_tail_227_11347]])]))
                                                                [f_headList_11513
                                                                  v3_shape_tail_225_11344]])
                                                             [f_tailList_11514
                                                               v3_shape_tail_225_11344]])]))
                                                    [f_headList_11513
                                                      v3_ctx_fields_11342]])
                                                 [f_tailList_11514
                                                   v3_ctx_fields_11342]])]))
                                        [f_sndPair_11517 v3_ctx_pair_11339]])
                                    (delay (error))]))
                               [(builtin unConstrData) ctx_0]])
                           (delay (error))])))
                    (lam f_11507
                      [(lam x_11508
                         [f_11507 (lam v_11509 [x_11508 x_11508 v_11509])])
                        (lam x_11510
                          [f_11507 (lam v_11511 [x_11510 x_11510 v_11511])])])])
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])