(program 1.1.0
(lam ctx_0
  [(lam v3_ctx_pair_2423
     [(lam v3_ctx_tag_2424
        [(lam v3_shape_tag_equal_113_2425
           (force
             [(force (builtin ifThenElse))
               v3_shape_tag_equal_113_2425
               (delay
                 [(lam v3_ctx_fields_2426
                    [(lam v3_shape_tail_102_2427
                       [(lam D_TRANSACTION_2428
                          [(lam v3_shape_tail_103_2429
                             [(lam v3_shape_tail_104_2431
                                [(lam SCRIPT_INFO_2432
                                   [(lam v3_shape_is_null_105_2433
                                      (force
                                        [(force (builtin ifThenElse))
                                          v3_shape_is_null_105_2433
                                          (delay
                                            [(lam v3_txinfo_pair_2434
                                               [(lam v3_txinfo_tag_2435
                                                  [(lam v3_shape_tag_equal_97_2436
                                                     (force
                                                       [(force
                                                          (builtin ifThenElse))
                                                         v3_shape_tag_equal_97_2436
                                                         (delay
                                                           [(lam v3_txinfo_fields_2437
                                                              [(lam v3_shape_tail_63_2438
                                                                 [(lam v3_shape_tail_64_2439
                                                                    [(lam v3_shape_tail_65_2440
                                                                    [(lam v3_shape_tail_66_2441
                                                                    [(lam v3_shape_tail_67_2442
                                                                    [(lam v3_shape_tail_68_2443
                                                                    [(lam v3_shape_tail_69_2444
                                                                    [(lam v3_shape_tail_70_2445
                                                                    [(lam v3_shape_tail_71_2446
                                                                    [(lam v3_shape_tail_72_2447
                                                                    [(lam v3_shape_tail_73_2448
                                                                    [(lam v3_shape_tail_74_2449
                                                                    [(lam v3_shape_tail_75_2450
                                                                    [(lam v3_shape_tail_76_2451
                                                                    [(lam v3_shape_tail_77_2452
                                                                    [(lam v3_shape_tail_78_2453
                                                                    [(lam v3_shape_is_null_79_2454
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_is_null_79_2454
                                                                    (delay
                                                                    [(lam v3_si_pair_2455
                                                                    [(lam v3_si_tag_2456
                                                                    [(lam v3_shape_tag_equal_58_2457
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_tag_equal_58_2457
                                                                    (delay
                                                                    [(lam v3_si_fields_2458
                                                                    [(lam v3_shape_tail_50_2459
                                                                    [(lam v3_shape_tail_51_2461
                                                                    [(lam v3_maybeDatum_2462
                                                                    [(lam v3_shape_is_null_52_2463
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_is_null_52_2463
                                                                    (delay
                                                                    [(lam v3_md_pair_2464
                                                                    [(lam v3_md_tag_2465
                                                                    [(lam v3_shape_tag_equal_45_2466
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_tag_equal_45_2466
                                                                    (delay
                                                                    [(lam v3_md_fields_2467
                                                                    [(lam v3_shape_tail_40_2468
                                                                    [(lam v3_shape_is_null_41_2470
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_is_null_41_2470
                                                                    (delay
                                                                    [(lam src_len_4_2471
                                                                    [(lam pat_len_5_2472
                                                                    [(lam replace_1_2492
                                                                    [(lam WS_MSG_2493
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin equalsByteString)
                                                                    WS_MSG_2493
                                                                    (con bytestring #58424358424358424358)]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [replace_1_2492
                                                                    (con integer 0)
                                                                    (con bytestring #)]])
                                                                    [(lam f_2487
                                                                    [(lam x_2490
                                                                    [f_2487
                                                                    (lam v_2491
                                                                    [x_2490
                                                                    x_2490
                                                                    v_2491])])
                                                                    (lam x_2488
                                                                    [f_2487
                                                                    (lam v_2489
                                                                    [x_2488
                                                                    x_2488
                                                                    v_2489])])])
                                                                    (lam self_2473
                                                                    (lam pos_2_2474
                                                                    (lam result_3_2475
                                                                    [(lam remaining_8_2476
                                                                    [(lam enough_10_2477
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    enough_10_2477
                                                                    (delay
                                                                    [(lam rest_26_2485
                                                                    [(builtin appendByteString)
                                                                    result_3_2475
                                                                    rest_26_2485])
                                                                    [(builtin sliceByteString)
                                                                    pos_2_2474
                                                                    remaining_8_2476
                                                                    (con bytestring #41424341424341424341)]])
                                                                    (delay
                                                                    [(lam window_12_2478
                                                                    [(lam is_match_14_2479
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    is_match_14_2479
                                                                    (delay
                                                                    [(lam new_result_m_16_2483
                                                                    [(lam new_pos_m_18_2484
                                                                    [self_2473
                                                                    new_pos_m_18_2484
                                                                    new_result_m_16_2483])
                                                                    [(builtin addInteger)
                                                                    pos_2_2474
                                                                    pat_len_5_2472]])
                                                                    [(builtin appendByteString)
                                                                    result_3_2475
                                                                    (con bytestring #58)]])
                                                                    (delay
                                                                    [(lam cur_byte_20_2480
                                                                    [(lam new_result_nm_22_2481
                                                                    [(lam new_pos_nm_24_2482
                                                                    [self_2473
                                                                    new_pos_nm_24_2482
                                                                    new_result_nm_22_2481])
                                                                    [(builtin addInteger)
                                                                    pos_2_2474
                                                                    (con integer 1)]])
                                                                    [(builtin appendByteString)
                                                                    result_3_2475
                                                                    cur_byte_20_2480]])
                                                                    [(builtin sliceByteString)
                                                                    pos_2_2474
                                                                    (con integer 1)
                                                                    (con bytestring #41424341424341424341)]])]))
                                                                    [(builtin equalsByteString)
                                                                    window_12_2478
                                                                    (con bytestring #41)]])
                                                                    [(builtin sliceByteString)
                                                                    pos_2_2474
                                                                    pat_len_5_2472
                                                                    (con bytestring #41424341424341424341)]])]))
                                                                    [(builtin lessThanInteger)
                                                                    remaining_8_2476
                                                                    pat_len_5_2472]])
                                                                    [(builtin subtractInteger)
                                                                    src_len_4_2471
                                                                    pos_2_2474]])))]])
                                                                    [(builtin lengthOfByteString)
                                                                    (con bytestring #41)]])
                                                                    [(builtin lengthOfByteString)
                                                                    (con bytestring #41424341424341424341)]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    v3_shape_tail_40_2468]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_md_fields_2467]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    v3_md_pair_2464]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    v3_md_tag_2465
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    v3_md_pair_2464]])
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_2462]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    v3_shape_tail_51_2461]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    v3_shape_tail_50_2459]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_50_2459]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_si_fields_2458]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    v3_si_pair_2455]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    v3_si_tag_2456
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    v3_si_pair_2455]])
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_2432]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    v3_shape_tail_78_2453]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_77_2452]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_76_2451]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_75_2450]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_74_2449]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_73_2448]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_72_2447]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_71_2446]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_70_2445]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_69_2444]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_68_2443]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_67_2442]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_66_2441]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_65_2440]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_64_2439]])
                                                                   [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_63_2438]])
                                                                [(force
                                                                   (builtin tailList))
                                                                  v3_txinfo_fields_2437]])
                                                             [(force
                                                                (force
                                                                  (builtin sndPair)))
                                                               v3_txinfo_pair_2434]])
                                                         (delay (error))]))
                                                    [(builtin equalsInteger)
                                                      v3_txinfo_tag_2435
                                                      (con integer 0)]])
                                                 [(force
                                                    (force (builtin fstPair)))
                                                   v3_txinfo_pair_2434]])
                                              [(builtin unConstrData)
                                                D_TRANSACTION_2428]])
                                          (delay (error))]))
                                     [(force (builtin nullList))
                                       v3_shape_tail_104_2431]])
                                  [(force (builtin headList))
                                    v3_shape_tail_103_2429]])
                               [(force (builtin tailList))
                                 v3_shape_tail_103_2429]])
                            [(force (builtin tailList)) v3_shape_tail_102_2427]])
                         [(force (builtin headList)) v3_ctx_fields_2426]])
                      [(force (builtin tailList)) v3_ctx_fields_2426]])
                   [(force (force (builtin sndPair))) v3_ctx_pair_2423]])
               (delay (error))]))
          [(builtin equalsInteger) v3_ctx_tag_2424 (con integer 0)]])
       [(force (force (builtin fstPair))) v3_ctx_pair_2423]])
    [(builtin unConstrData) ctx_0]]))