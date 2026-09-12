(program 1.1.0
(lam ctx_0
  [(lam v3_ctx_pair_2452
     [(lam v3_ctx_tag_2453
        [(lam v3_shape_tag_equal_115_2454
           (force
             [(force (builtin ifThenElse))
               v3_shape_tag_equal_115_2454
               (delay
                 [(lam v3_ctx_fields_2455
                    [(lam v3_shape_tail_104_2456
                       [(lam BLS_TRANSACTION_2457
                          [(lam v3_shape_tail_105_2458
                             [(lam BLS_REDEEMER_2459
                                [(lam v3_shape_tail_106_2460
                                   [(lam SCRIPT_INFO_2461
                                      [(lam v3_shape_is_null_107_2462
                                         (force
                                           [(force (builtin ifThenElse))
                                             v3_shape_is_null_107_2462
                                             (delay
                                               [(lam v3_txinfo_pair_2463
                                                  [(lam v3_txinfo_tag_2464
                                                     [(lam v3_shape_tag_equal_99_2465
                                                        (force
                                                          [(force
                                                             (builtin ifThenElse))
                                                            v3_shape_tag_equal_99_2465
                                                            (delay
                                                              [(lam v3_txinfo_fields_2466
                                                                 [(lam v3_shape_tail_65_2467
                                                                    [(lam v3_shape_tail_66_2468
                                                                    [(lam v3_shape_tail_67_2469
                                                                    [(lam v3_shape_tail_68_2470
                                                                    [(lam v3_shape_tail_69_2471
                                                                    [(lam v3_shape_tail_70_2472
                                                                    [(lam v3_shape_tail_71_2473
                                                                    [(lam v3_shape_tail_72_2474
                                                                    [(lam v3_shape_tail_73_2475
                                                                    [(lam v3_shape_tail_74_2476
                                                                    [(lam v3_shape_tail_75_2477
                                                                    [(lam v3_shape_tail_76_2478
                                                                    [(lam v3_shape_tail_77_2479
                                                                    [(lam v3_shape_tail_78_2480
                                                                    [(lam v3_shape_tail_79_2481
                                                                    [(lam v3_shape_tail_80_2482
                                                                    [(lam v3_shape_is_null_81_2483
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_is_null_81_2483
                                                                    (delay
                                                                    [(lam v3_si_pair_2484
                                                                    [(lam v3_si_tag_2485
                                                                    [(lam v3_shape_tag_equal_60_2486
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_tag_equal_60_2486
                                                                    (delay
                                                                    [(lam v3_si_fields_2487
                                                                    [(lam v3_shape_tail_52_2488
                                                                    [(lam v3_shape_tail_53_2490
                                                                    [(lam v3_maybeDatum_2491
                                                                    [(lam v3_shape_is_null_54_2492
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_is_null_54_2492
                                                                    (delay
                                                                    [(lam v3_md_pair_2493
                                                                    [(lam v3_md_tag_2494
                                                                    [(lam v3_shape_tag_equal_47_2495
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_tag_equal_47_2495
                                                                    (delay
                                                                    [(lam v3_md_fields_2496
                                                                    [(lam v3_shape_tail_42_2497
                                                                    [(lam v3_shape_is_null_43_2499
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_is_null_43_2499
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam boolneg_41_2525
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    boolneg_41_2525
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(lam fnarg_37_2511
                                                                    [(lam fnarg_38_2523
                                                                    [(builtin bls12_381_finalVerify)
                                                                    fnarg_37_2511
                                                                    fnarg_38_2523])
                                                                    [(lam fnarg_33_2516
                                                                    [(lam fnarg_34_2521
                                                                    [(builtin bls12_381_millerLoop)
                                                                    fnarg_33_2516
                                                                    fnarg_34_2521])
                                                                    [(lam fnarg_uw_28_2517
                                                                    [(lam fnarg_29_2519
                                                                    [(builtin bls12_381_G2_scalarMul)
                                                                    fnarg_uw_28_2517
                                                                    fnarg_29_2519])
                                                                    [(builtin bls12_381_G2_uncompress)
                                                                    (con bytestring #93e02b6052719f607dacd3a088274f65596bd0d09920b61ab5da61bbdc7f5049334cf11213945d57e5ac7d055d042b7e024aa2b2f08f0a91260805272dc51051c6e47ad4fa403b02b4510b647ae3d1770bac0326a805bbefd48056c8c121bdb8)]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BLS_REDEEMER_2459]]]]]])
                                                                    [(lam fnarg_uw_21_2512
                                                                    [(lam fnarg_22_2514
                                                                    [(builtin bls12_381_G1_scalarMul)
                                                                    fnarg_uw_21_2512
                                                                    fnarg_22_2514])
                                                                    [(builtin bls12_381_G1_uncompress)
                                                                    (con bytestring #97f1d3a73197d7942695638c4fa9ac0fc3688c4f9774b905a14e3a3f171bac586c55e83ff97a1aeffb3af00adb22c6bb)]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BLS_REDEEMER_2459]]]]]]]])
                                                                    [(lam fnarg_15_2504
                                                                    [(lam fnarg_16_2509
                                                                    [(builtin bls12_381_millerLoop)
                                                                    fnarg_15_2504
                                                                    fnarg_16_2509])
                                                                    [(lam fnarg_uw_10_2505
                                                                    [(lam fnarg_11_2507
                                                                    [(builtin bls12_381_G2_scalarMul)
                                                                    fnarg_uw_10_2505
                                                                    fnarg_11_2507])
                                                                    [(builtin bls12_381_G2_uncompress)
                                                                    (con bytestring #93e02b6052719f607dacd3a088274f65596bd0d09920b61ab5da61bbdc7f5049334cf11213945d57e5ac7d055d042b7e024aa2b2f08f0a91260805272dc51051c6e47ad4fa403b02b4510b647ae3d1770bac0326a805bbefd48056c8c121bdb8)]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BLS_REDEEMER_2459]]]]]]])
                                                                    [(lam fnarg_uw_3_2500
                                                                    [(lam fnarg_4_2502
                                                                    [(builtin bls12_381_G1_scalarMul)
                                                                    fnarg_uw_3_2500
                                                                    fnarg_4_2502])
                                                                    [(builtin bls12_381_G1_uncompress)
                                                                    (con bytestring #97f1d3a73197d7942695638c4fa9ac0fc3688c4f9774b905a14e3a3f171bac586c55e83ff97a1aeffb3af00adb22c6bb)]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BLS_REDEEMER_2459]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    v3_shape_tail_42_2497]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_md_fields_2496]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    v3_md_pair_2493]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    v3_md_tag_2494
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    v3_md_pair_2493]])
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_2491]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    v3_shape_tail_53_2490]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    v3_shape_tail_52_2488]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_52_2488]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_si_fields_2487]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    v3_si_pair_2484]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    v3_si_tag_2485
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    v3_si_pair_2484]])
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_2461]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    v3_shape_tail_80_2482]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_79_2481]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_78_2480]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_77_2479]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_76_2478]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_75_2477]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_74_2476]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_73_2475]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_72_2474]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_71_2473]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_70_2472]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_69_2471]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_68_2470]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_67_2469]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_66_2468]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_65_2467]])
                                                                   [(force
                                                                    (builtin tailList))
                                                                    v3_txinfo_fields_2466]])
                                                                [(force
                                                                   (force
                                                                    (builtin sndPair)))
                                                                  v3_txinfo_pair_2463]])
                                                            (delay (error))]))
                                                       [(builtin equalsInteger)
                                                         v3_txinfo_tag_2464
                                                         (con integer 0)]])
                                                    [(force
                                                       (force
                                                         (builtin fstPair)))
                                                      v3_txinfo_pair_2463]])
                                                 [(builtin unConstrData)
                                                   BLS_TRANSACTION_2457]])
                                             (delay (error))]))
                                        [(force (builtin nullList))
                                          v3_shape_tail_106_2460]])
                                     [(force (builtin headList))
                                       v3_shape_tail_105_2458]])
                                  [(force (builtin tailList))
                                    v3_shape_tail_105_2458]])
                               [(force (builtin headList))
                                 v3_shape_tail_104_2456]])
                            [(force (builtin tailList)) v3_shape_tail_104_2456]])
                         [(force (builtin headList)) v3_ctx_fields_2455]])
                      [(force (builtin tailList)) v3_ctx_fields_2455]])
                   [(force (force (builtin sndPair))) v3_ctx_pair_2452]])
               (delay (error))]))
          [(builtin equalsInteger) v3_ctx_tag_2453 (con integer 0)]])
       [(force (force (builtin fstPair))) v3_ctx_pair_2452]])
    [(builtin unConstrData) ctx_0]]))