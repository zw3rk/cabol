(program 1.1.0
(lam ctx_0
  [(lam v3_ctx_pair_2344
     [(lam v3_ctx_tag_2345
        [(lam v3_shape_tag_equal_111_2346
           (force
             [(force (builtin ifThenElse))
               v3_shape_tag_equal_111_2346
               (delay
                 [(lam v3_ctx_fields_2347
                    [(lam v3_shape_tail_100_2348
                       [(lam BLS_TRANSACTION_2349
                          [(lam v3_shape_tail_101_2350
                             [(lam BLS_REDEEMER_2351
                                [(lam v3_shape_tail_102_2352
                                   [(lam SCRIPT_INFO_2353
                                      [(lam v3_shape_is_null_103_2354
                                         (force
                                           [(force (builtin ifThenElse))
                                             v3_shape_is_null_103_2354
                                             (delay
                                               [(lam v3_txinfo_pair_2355
                                                  [(lam v3_txinfo_tag_2356
                                                     [(lam v3_shape_tag_equal_95_2357
                                                        (force
                                                          [(force
                                                             (builtin ifThenElse))
                                                            v3_shape_tag_equal_95_2357
                                                            (delay
                                                              [(lam v3_txinfo_fields_2358
                                                                 [(lam v3_shape_tail_61_2359
                                                                    [(lam v3_shape_tail_62_2360
                                                                    [(lam v3_shape_tail_63_2361
                                                                    [(lam v3_shape_tail_64_2362
                                                                    [(lam v3_shape_tail_65_2363
                                                                    [(lam v3_shape_tail_66_2364
                                                                    [(lam v3_shape_tail_67_2365
                                                                    [(lam v3_shape_tail_68_2366
                                                                    [(lam v3_shape_tail_69_2367
                                                                    [(lam v3_shape_tail_70_2368
                                                                    [(lam v3_shape_tail_71_2369
                                                                    [(lam v3_shape_tail_72_2370
                                                                    [(lam v3_shape_tail_73_2371
                                                                    [(lam v3_shape_tail_74_2372
                                                                    [(lam v3_shape_tail_75_2373
                                                                    [(lam v3_shape_tail_76_2374
                                                                    [(lam v3_shape_is_null_77_2375
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_is_null_77_2375
                                                                    (delay
                                                                    [(lam v3_si_pair_2376
                                                                    [(lam v3_si_tag_2377
                                                                    [(lam v3_shape_tag_equal_56_2378
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_tag_equal_56_2378
                                                                    (delay
                                                                    [(lam v3_si_fields_2379
                                                                    [(lam v3_shape_tail_48_2380
                                                                    [(lam v3_shape_tail_49_2382
                                                                    [(lam v3_maybeDatum_2383
                                                                    [(lam v3_shape_is_null_50_2384
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_is_null_50_2384
                                                                    (delay
                                                                    [(lam v3_md_pair_2385
                                                                    [(lam v3_md_tag_2386
                                                                    [(lam v3_shape_tag_equal_43_2387
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_tag_equal_43_2387
                                                                    (delay
                                                                    [(lam v3_md_fields_2388
                                                                    [(lam v3_shape_tail_38_2389
                                                                    [(lam v3_shape_is_null_39_2391
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_is_null_39_2391
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam boolneg_37_2415
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    boolneg_37_2415
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(lam fnarg_33_2398
                                                                    [(lam fnarg_34_2413
                                                                    [(builtin bls12_381_finalVerify)
                                                                    fnarg_33_2398
                                                                    fnarg_34_2413])
                                                                    [(lam fnarg_29_2408
                                                                    [(lam fnarg_30_2411
                                                                    [(builtin bls12_381_millerLoop)
                                                                    fnarg_29_2408
                                                                    fnarg_30_2411])
                                                                    [(lam fnarg_uw_25_2409
                                                                    [(builtin bls12_381_G2_hashToGroup)
                                                                    fnarg_uw_25_2409
                                                                    (con bytestring #424c535f5349475f424c53313233383147325f584d443a5348412d3235365f535357555f524f5f504f505f)])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BLS_REDEEMER_2351]]]]]])
                                                                    [(lam fnarg_21_2404
                                                                    [(lam fnarg_22_2406
                                                                    [(builtin bls12_381_G1_add)
                                                                    fnarg_21_2404
                                                                    fnarg_22_2406])
                                                                    [(builtin bls12_381_G1_uncompress)
                                                                    (con bytestring #b5c232890a833355c7f53d6189ba790c5bf90cc1ba28b5c5e21c83b66dea2581d5c4f28ddd40ef4d57da5fdb8d0e60c4)]])
                                                                    [(lam fnarg_15_2400
                                                                    [(lam fnarg_16_2402
                                                                    [(builtin bls12_381_G1_add)
                                                                    fnarg_15_2400
                                                                    fnarg_16_2402])
                                                                    [(builtin bls12_381_G1_uncompress)
                                                                    (con bytestring #957467ef01661798515186269581fd323fc8fd8fb05215d6944b2f2e742400c92778fe84fd1347b97f4159be4451966b)]])
                                                                    [(builtin bls12_381_G1_uncompress)
                                                                    (con bytestring #9560b19e72ba4cfbfbd70f9f0520266e56b66867cc121e717f9bb7c948d70f4b5ff2f887723c8cfeaad848484ff6a630)]]]]])
                                                                    [(lam fnarg_7_2393
                                                                    [(lam fnarg_8_2396
                                                                    [(builtin bls12_381_millerLoop)
                                                                    fnarg_7_2393
                                                                    fnarg_8_2396])
                                                                    [(lam fnarg_uw_3_2394
                                                                    [(builtin bls12_381_G2_uncompress)
                                                                    fnarg_uw_3_2394])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    BLS_REDEEMER_2351]]]]]]])
                                                                    [(builtin bls12_381_G1_uncompress)
                                                                    (con bytestring #97f1d3a73197d7942695638c4fa9ac0fc3688c4f9774b905a14e3a3f171bac586c55e83ff97a1aeffb3af00adb22c6bb)]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    v3_shape_tail_38_2389]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_md_fields_2388]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    v3_md_pair_2385]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    v3_md_tag_2386
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    v3_md_pair_2385]])
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_2383]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    v3_shape_tail_49_2382]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    v3_shape_tail_48_2380]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_48_2380]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_si_fields_2379]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    v3_si_pair_2376]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    v3_si_tag_2377
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    v3_si_pair_2376]])
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_2353]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    v3_shape_tail_76_2374]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_75_2373]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_74_2372]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_73_2371]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_72_2370]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_71_2369]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_70_2368]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_69_2367]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_68_2366]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_67_2365]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_66_2364]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_65_2363]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_64_2362]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_63_2361]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_62_2360]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_61_2359]])
                                                                   [(force
                                                                    (builtin tailList))
                                                                    v3_txinfo_fields_2358]])
                                                                [(force
                                                                   (force
                                                                    (builtin sndPair)))
                                                                  v3_txinfo_pair_2355]])
                                                            (delay (error))]))
                                                       [(builtin equalsInteger)
                                                         v3_txinfo_tag_2356
                                                         (con integer 0)]])
                                                    [(force
                                                       (force
                                                         (builtin fstPair)))
                                                      v3_txinfo_pair_2355]])
                                                 [(builtin unConstrData)
                                                   BLS_TRANSACTION_2349]])
                                             (delay (error))]))
                                        [(force (builtin nullList))
                                          v3_shape_tail_102_2352]])
                                     [(force (builtin headList))
                                       v3_shape_tail_101_2350]])
                                  [(force (builtin tailList))
                                    v3_shape_tail_101_2350]])
                               [(force (builtin headList))
                                 v3_shape_tail_100_2348]])
                            [(force (builtin tailList)) v3_shape_tail_100_2348]])
                         [(force (builtin headList)) v3_ctx_fields_2347]])
                      [(force (builtin tailList)) v3_ctx_fields_2347]])
                   [(force (force (builtin sndPair))) v3_ctx_pair_2344]])
               (delay (error))]))
          [(builtin equalsInteger) v3_ctx_tag_2345 (con integer 0)]])
       [(force (force (builtin fstPair))) v3_ctx_pair_2344]])
    [(builtin unConstrData) ctx_0]]))