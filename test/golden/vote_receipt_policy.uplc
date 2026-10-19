(program 1.1.0
[(lam f_ifThenElse_9534
   [(lam f_headList_9535
      [(lam f_tailList_9536
         [(lam f_nullList_9537
            [(lam f_fstPair_9538
               [(lam f_sndPair_9539
                  [(lam Z_9528
                     (lam ctx_0
                       (force
                         [f_ifThenElse_9534
                           [(builtin equalsInteger)
                             [(force (builtin chooseData))
                               ctx_0
                               (lam choose_data_case_9365 (con integer 0))
                               (lam choose_data_case_9364 (con integer 1))
                               (lam choose_data_case_9363 (con integer 2))
                               (lam choose_data_case_9362 (con integer 3))
                               (lam choose_data_case_9361 (con integer 4))
                               (lam choose_data_case_9360 (con integer 5))]
                             (con integer 0)]
                           (delay
                             [(lam v3_ctx_pair_9368
                                (force
                                  [f_ifThenElse_9534
                                    [(builtin equalsInteger)
                                      [f_fstPair_9538 v3_ctx_pair_9368]
                                      (con integer 0)]
                                    (delay
                                      [(lam v3_ctx_fields_9371
                                         (force
                                           [f_ifThenElse_9534
                                             [f_nullList_9537
                                               v3_ctx_fields_9371]
                                             (delay (error))
                                             (delay
                                               [(lam v3_shape_tail_205_9373
                                                  [(lam VRP_TRANSACTION_9374
                                                     (force
                                                       [f_ifThenElse_9534
                                                         [f_nullList_9537
                                                           v3_shape_tail_205_9373]
                                                         (delay (error))
                                                         (delay
                                                           [(lam v3_shape_tail_207_9376
                                                              [(lam VRP_REDEEMER_9377
                                                                 (force
                                                                   [f_ifThenElse_9534
                                                                    [f_nullList_9537
                                                                    v3_shape_tail_207_9376]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_209_9379
                                                                    [(lam SCRIPT_INFO_9380
                                                                    (force
                                                                    [f_ifThenElse_9534
                                                                    [f_nullList_9537
                                                                    v3_shape_tail_209_9379]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_9534
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    VRP_TRANSACTION_9374
                                                                    (lam choose_data_case_9387
                                                                    (con integer 0))
                                                                    (lam choose_data_case_9386
                                                                    (con integer 1))
                                                                    (lam choose_data_case_9385
                                                                    (con integer 2))
                                                                    (lam choose_data_case_9384
                                                                    (con integer 3))
                                                                    (lam choose_data_case_9383
                                                                    (con integer 4))
                                                                    (lam choose_data_case_9382
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_9390
                                                                    (force
                                                                    [f_ifThenElse_9534
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_9538
                                                                    v3_txinfo_pair_9390]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_9393
                                                                    (force
                                                                    [f_ifThenElse_9534
                                                                    [f_nullList_9537
                                                                    v3_txinfo_fields_9393]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_130_9395
                                                                    (force
                                                                    [f_ifThenElse_9534
                                                                    [f_nullList_9537
                                                                    v3_shape_tail_130_9395]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_132_9397
                                                                    (force
                                                                    [f_ifThenElse_9534
                                                                    [f_nullList_9537
                                                                    v3_shape_tail_132_9397]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_134_9399
                                                                    (force
                                                                    [f_ifThenElse_9534
                                                                    [f_nullList_9537
                                                                    v3_shape_tail_134_9399]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_136_9401
                                                                    (force
                                                                    [f_ifThenElse_9534
                                                                    [f_nullList_9537
                                                                    v3_shape_tail_136_9401]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_138_9403
                                                                    (force
                                                                    [f_ifThenElse_9534
                                                                    [f_nullList_9537
                                                                    v3_shape_tail_138_9403]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_140_9405
                                                                    (force
                                                                    [f_ifThenElse_9534
                                                                    [f_nullList_9537
                                                                    v3_shape_tail_140_9405]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_142_9407
                                                                    (force
                                                                    [f_ifThenElse_9534
                                                                    [f_nullList_9537
                                                                    v3_shape_tail_142_9407]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_144_9409
                                                                    (force
                                                                    [f_ifThenElse_9534
                                                                    [f_nullList_9537
                                                                    v3_shape_tail_144_9409]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_146_9411
                                                                    (force
                                                                    [f_ifThenElse_9534
                                                                    [f_nullList_9537
                                                                    v3_shape_tail_146_9411]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_148_9413
                                                                    (force
                                                                    [f_ifThenElse_9534
                                                                    [f_nullList_9537
                                                                    v3_shape_tail_148_9413]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_150_9415
                                                                    (force
                                                                    [f_ifThenElse_9534
                                                                    [f_nullList_9537
                                                                    v3_shape_tail_150_9415]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_152_9417
                                                                    (force
                                                                    [f_ifThenElse_9534
                                                                    [f_nullList_9537
                                                                    v3_shape_tail_152_9417]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_154_9419
                                                                    (force
                                                                    [f_ifThenElse_9534
                                                                    [f_nullList_9537
                                                                    v3_shape_tail_154_9419]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_156_9421
                                                                    (force
                                                                    [f_ifThenElse_9534
                                                                    [f_nullList_9537
                                                                    v3_shape_tail_156_9421]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_158_9423
                                                                    (force
                                                                    [f_ifThenElse_9534
                                                                    [f_nullList_9537
                                                                    v3_shape_tail_158_9423]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_9534
                                                                    [f_nullList_9537
                                                                    [f_tailList_9536
                                                                    v3_shape_tail_158_9423]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_9534
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_9380
                                                                    (lam choose_data_case_9432
                                                                    (con integer 0))
                                                                    (lam choose_data_case_9431
                                                                    (con integer 1))
                                                                    (lam choose_data_case_9430
                                                                    (con integer 2))
                                                                    (lam choose_data_case_9429
                                                                    (con integer 3))
                                                                    (lam choose_data_case_9428
                                                                    (con integer 4))
                                                                    (lam choose_data_case_9427
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_mint_pair_9435
                                                                    (force
                                                                    [f_ifThenElse_9534
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_9538
                                                                    v3_mint_pair_9435]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_mint_fields_9438
                                                                    (force
                                                                    [f_ifThenElse_9534
                                                                    [f_nullList_9537
                                                                    v3_mint_fields_9438]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_114_9440
                                                                    [(lam v3_mint_currency_data_9441
                                                                    (force
                                                                    [f_ifThenElse_9534
                                                                    [f_nullList_9537
                                                                    v3_shape_tail_114_9440]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_9534
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_mint_currency_data_9441
                                                                    (lam choose_data_case_9448
                                                                    (con integer 0))
                                                                    (lam choose_data_case_9447
                                                                    (con integer 1))
                                                                    (lam choose_data_case_9446
                                                                    (con integer 2))
                                                                    (lam choose_data_case_9445
                                                                    (con integer 3))
                                                                    (lam choose_data_case_9444
                                                                    (con integer 4))
                                                                    (lam choose_data_case_9443
                                                                    (con integer 5))]
                                                                    (con integer 4)]
                                                                    (delay
                                                                    [(lam v3_mint_currency_bytes_9451
                                                                    (force
                                                                    [f_ifThenElse_9534
                                                                    [(builtin equalsData)
                                                                    v3_mint_currency_data_9441
                                                                    [(builtin bData)
                                                                    v3_mint_currency_bytes_9451]]
                                                                    (delay
                                                                    [(lam link_fields_cached_vrp_redeemer_1_9456
                                                                    (force
                                                                    [f_ifThenElse_9534
                                                                    [Z_9528
                                                                    (lam contains_rec_9470
                                                                    (lam elem_9471
                                                                    (lam lst_9472
                                                                    (force
                                                                    [f_ifThenElse_9534
                                                                    [f_nullList_9537
                                                                    lst_9472]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_9534
                                                                    [(builtin equalsData)
                                                                    elem_9471
                                                                    [f_headList_9535
                                                                    lst_9472]]
                                                                    (delay
                                                                    (con bool True))
                                                                    (delay
                                                                    [contains_rec_9470
                                                                    elem_9471
                                                                    [f_tailList_9536
                                                                    lst_9472]])]))]))))
                                                                    [f_headList_9535
                                                                    [f_tailList_9536
                                                                    link_fields_cached_vrp_redeemer_1_9456]]
                                                                    [(builtin unListData)
                                                                    [f_headList_9535
                                                                    [f_tailList_9536
                                                                    [f_tailList_9536
                                                                    [f_tailList_9536
                                                                    [f_tailList_9536
                                                                    [f_tailList_9536
                                                                    [f_tailList_9536
                                                                    [f_tailList_9536
                                                                    [f_tailList_9536
                                                                    v3_txinfo_fields_9393]]]]]]]]]]]
                                                                    (delay
                                                                    [(lam WS_CONCAT_9485
                                                                    (force
                                                                    [f_ifThenElse_9534
                                                                    [(builtin equalsInteger)
                                                                    [Z_9528
                                                                    (lam lookup_self_89_9495
                                                                    (lam lookup_lst_90_9496
                                                                    (force
                                                                    [f_ifThenElse_9534
                                                                    [f_nullList_9537
                                                                    lookup_lst_90_9496]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_92_9498
                                                                    (force
                                                                    [f_ifThenElse_9534
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_9538
                                                                    lookup_head_p_92_9498]
                                                                    [(builtin bData)
                                                                    v3_mint_currency_bytes_9451]]
                                                                    (delay
                                                                    [Z_9528
                                                                    (lam lookup_self_74_9504
                                                                    (lam lookup_lst_75_9505
                                                                    (force
                                                                    [f_ifThenElse_9534
                                                                    [f_nullList_9537
                                                                    lookup_lst_75_9505]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_77_9507
                                                                    (force
                                                                    [f_ifThenElse_9534
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_9538
                                                                    lookup_head_p_77_9507]
                                                                    [(builtin bData)
                                                                    [(builtin sha2_256)
                                                                    WS_CONCAT_9485]]]
                                                                    (delay
                                                                    [(builtin unIData)
                                                                    [f_sndPair_9539
                                                                    lookup_head_p_77_9507]])
                                                                    (delay
                                                                    [lookup_self_74_9504
                                                                    [f_tailList_9536
                                                                    lookup_lst_75_9505]])]))
                                                                    [f_headList_9535
                                                                    lookup_lst_75_9505]])])))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_9539
                                                                    lookup_head_p_92_9498]]])
                                                                    (delay
                                                                    [lookup_self_89_9495
                                                                    [f_tailList_9536
                                                                    lookup_lst_90_9496]])]))
                                                                    [f_headList_9535
                                                                    lookup_lst_90_9496]])])))
                                                                    [(builtin unMapData)
                                                                    [f_headList_9535
                                                                    [f_tailList_9536
                                                                    [f_tailList_9536
                                                                    [f_tailList_9536
                                                                    [f_tailList_9536
                                                                    v3_txinfo_fields_9393]]]]]]]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin appendByteString)
                                                                    [(builtin unBData)
                                                                    [f_headList_9535
                                                                    link_fields_cached_vrp_redeemer_1_9456]]
                                                                    [(builtin unBData)
                                                                    [f_headList_9535
                                                                    [f_tailList_9536
                                                                    link_fields_cached_vrp_redeemer_1_9456]]]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [f_sndPair_9539
                                                                    [(builtin unConstrData)
                                                                    VRP_REDEEMER_9377]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unBData)
                                                                    v3_mint_currency_data_9441]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_9535
                                                                    v3_mint_fields_9438]])
                                                                    [f_tailList_9536
                                                                    v3_mint_fields_9438]])]))
                                                                    [f_sndPair_9539
                                                                    v3_mint_pair_9435]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_9380]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_9536
                                                                    v3_shape_tail_156_9421]])]))
                                                                    [f_tailList_9536
                                                                    v3_shape_tail_154_9419]])]))
                                                                    [f_tailList_9536
                                                                    v3_shape_tail_152_9417]])]))
                                                                    [f_tailList_9536
                                                                    v3_shape_tail_150_9415]])]))
                                                                    [f_tailList_9536
                                                                    v3_shape_tail_148_9413]])]))
                                                                    [f_tailList_9536
                                                                    v3_shape_tail_146_9411]])]))
                                                                    [f_tailList_9536
                                                                    v3_shape_tail_144_9409]])]))
                                                                    [f_tailList_9536
                                                                    v3_shape_tail_142_9407]])]))
                                                                    [f_tailList_9536
                                                                    v3_shape_tail_140_9405]])]))
                                                                    [f_tailList_9536
                                                                    v3_shape_tail_138_9403]])]))
                                                                    [f_tailList_9536
                                                                    v3_shape_tail_136_9401]])]))
                                                                    [f_tailList_9536
                                                                    v3_shape_tail_134_9399]])]))
                                                                    [f_tailList_9536
                                                                    v3_shape_tail_132_9397]])]))
                                                                    [f_tailList_9536
                                                                    v3_shape_tail_130_9395]])]))
                                                                    [f_tailList_9536
                                                                    v3_txinfo_fields_9393]])]))
                                                                    [f_sndPair_9539
                                                                    v3_txinfo_pair_9390]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    VRP_TRANSACTION_9374]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_9535
                                                                    v3_shape_tail_207_9376]])
                                                                    [f_tailList_9536
                                                                    v3_shape_tail_207_9376]])]))
                                                                [f_headList_9535
                                                                  v3_shape_tail_205_9373]])
                                                             [f_tailList_9536
                                                               v3_shape_tail_205_9373]])]))
                                                    [f_headList_9535
                                                      v3_ctx_fields_9371]])
                                                 [f_tailList_9536
                                                   v3_ctx_fields_9371]])]))
                                        [f_sndPair_9539 v3_ctx_pair_9368]])
                                    (delay (error))]))
                               [(builtin unConstrData) ctx_0]])
                           (delay (error))])))
                    (lam f_9529
                      [(lam x_9530
                         [f_9529 (lam v_9531 [x_9530 x_9530 v_9531])])
                        (lam x_9532
                          [f_9529 (lam v_9533 [x_9532 x_9532 v_9533])])])])
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])