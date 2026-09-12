(program 1.1.0
(lam ctx_0
  [(lam v3_ctx_pair_1375
     [(lam v3_ctx_tag_1376
        [(lam v3_shape_tag_equal_81_1377
           (force
             [(force (builtin ifThenElse))
               v3_shape_tag_equal_81_1377
               (delay
                 [(lam v3_ctx_fields_1378
                    [(lam v3_shape_tail_70_1379
                       [(lam D_TRANSACTION_1380
                          [(lam v3_shape_tail_71_1381
                             [(lam D_REDEEMER_1382
                                [(lam v3_shape_tail_72_1383
                                   [(lam SCRIPT_INFO_1384
                                      [(lam v3_shape_is_null_73_1385
                                         (force
                                           [(force (builtin ifThenElse))
                                             v3_shape_is_null_73_1385
                                             (delay
                                               [(lam v3_txinfo_pair_1386
                                                  [(lam v3_txinfo_tag_1387
                                                     [(lam v3_shape_tag_equal_65_1388
                                                        (force
                                                          [(force
                                                             (builtin ifThenElse))
                                                            v3_shape_tag_equal_65_1388
                                                            (delay
                                                              [(lam v3_txinfo_fields_1389
                                                                 [(lam v3_shape_tail_31_1390
                                                                    [(lam v3_shape_tail_32_1391
                                                                    [(lam v3_shape_tail_33_1392
                                                                    [(lam v3_shape_tail_34_1393
                                                                    [(lam v3_shape_tail_35_1394
                                                                    [(lam v3_shape_tail_36_1395
                                                                    [(lam v3_shape_tail_37_1396
                                                                    [(lam v3_shape_tail_38_1397
                                                                    [(lam v3_shape_tail_39_1398
                                                                    [(lam v3_shape_tail_40_1399
                                                                    [(lam v3_shape_tail_41_1400
                                                                    [(lam v3_shape_tail_42_1401
                                                                    [(lam v3_shape_tail_43_1402
                                                                    [(lam v3_shape_tail_44_1403
                                                                    [(lam v3_shape_tail_45_1404
                                                                    [(lam v3_shape_tail_46_1405
                                                                    [(lam v3_shape_is_null_47_1406
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_is_null_47_1406
                                                                    (delay
                                                                    [(lam v3_si_pair_1407
                                                                    [(lam v3_si_tag_1408
                                                                    [(lam v3_shape_tag_equal_26_1409
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_tag_equal_26_1409
                                                                    (delay
                                                                    [(lam v3_si_fields_1410
                                                                    [(lam v3_shape_tail_18_1411
                                                                    [(lam v3_shape_tail_19_1413
                                                                    [(lam v3_maybeDatum_1414
                                                                    [(lam v3_shape_is_null_20_1415
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_is_null_20_1415
                                                                    (delay
                                                                    [(lam v3_md_pair_1416
                                                                    [(lam v3_md_tag_1417
                                                                    [(lam v3_shape_tag_equal_13_1418
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_tag_equal_13_1418
                                                                    (delay
                                                                    [(lam v3_md_fields_1419
                                                                    [(lam v3_shape_tail_8_1420
                                                                    [(lam v3_shape_is_null_9_1422
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_is_null_9_1422
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam boolneg_7_1426
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    boolneg_7_1426
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(lam fnarg_uw_1_1423
                                                                    [(lam fnarg_uw_2_1424
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #031b84c5567b126440995d3ed5aaba0565d71e1834604819ff9c17f5e9d5dd078f)
                                                                    fnarg_uw_1_1423
                                                                    fnarg_uw_2_1424])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    D_REDEEMER_1382]]]]]])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    D_REDEEMER_1382]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    v3_shape_tail_8_1420]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_md_fields_1419]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    v3_md_pair_1416]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    v3_md_tag_1417
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    v3_md_pair_1416]])
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_1414]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    v3_shape_tail_19_1413]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    v3_shape_tail_18_1411]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_18_1411]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_si_fields_1410]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    v3_si_pair_1407]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    v3_si_tag_1408
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    v3_si_pair_1407]])
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_1384]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    v3_shape_tail_46_1405]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_45_1404]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_44_1403]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_43_1402]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_42_1401]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_41_1400]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_40_1399]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_39_1398]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_38_1397]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_37_1396]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_36_1395]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_35_1394]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_34_1393]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_33_1392]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_32_1391]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_31_1390]])
                                                                   [(force
                                                                    (builtin tailList))
                                                                    v3_txinfo_fields_1389]])
                                                                [(force
                                                                   (force
                                                                    (builtin sndPair)))
                                                                  v3_txinfo_pair_1386]])
                                                            (delay (error))]))
                                                       [(builtin equalsInteger)
                                                         v3_txinfo_tag_1387
                                                         (con integer 0)]])
                                                    [(force
                                                       (force
                                                         (builtin fstPair)))
                                                      v3_txinfo_pair_1386]])
                                                 [(builtin unConstrData)
                                                   D_TRANSACTION_1380]])
                                             (delay (error))]))
                                        [(force (builtin nullList))
                                          v3_shape_tail_72_1383]])
                                     [(force (builtin headList))
                                       v3_shape_tail_71_1381]])
                                  [(force (builtin tailList))
                                    v3_shape_tail_71_1381]])
                               [(force (builtin headList))
                                 v3_shape_tail_70_1379]])
                            [(force (builtin tailList)) v3_shape_tail_70_1379]])
                         [(force (builtin headList)) v3_ctx_fields_1378]])
                      [(force (builtin tailList)) v3_ctx_fields_1378]])
                   [(force (force (builtin sndPair))) v3_ctx_pair_1375]])
               (delay (error))]))
          [(builtin equalsInteger) v3_ctx_tag_1376 (con integer 0)]])
       [(force (force (builtin fstPair))) v3_ctx_pair_1375]])
    [(builtin unConstrData) ctx_0]]))