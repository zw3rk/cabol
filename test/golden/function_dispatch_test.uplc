(program 1.1.0
(lam ctx_0
  [(lam v3_ctx_pair_1573
     [(lam v3_ctx_tag_1574
        [(lam v3_shape_tag_equal_89_1575
           (force
             [(force (builtin ifThenElse))
               v3_shape_tag_equal_89_1575
               (delay
                 [(lam v3_ctx_fields_1576
                    [(lam v3_shape_tail_78_1577
                       [(lam D_TRANSACTION_1578
                          [(lam v3_shape_tail_79_1579
                             [(lam v3_shape_tail_80_1581
                                [(lam SCRIPT_INFO_1582
                                   [(lam v3_shape_is_null_81_1583
                                      (force
                                        [(force (builtin ifThenElse))
                                          v3_shape_is_null_81_1583
                                          (delay
                                            [(lam v3_txinfo_pair_1584
                                               [(lam v3_txinfo_tag_1585
                                                  [(lam v3_shape_tag_equal_73_1586
                                                     (force
                                                       [(force
                                                          (builtin ifThenElse))
                                                         v3_shape_tag_equal_73_1586
                                                         (delay
                                                           [(lam v3_txinfo_fields_1587
                                                              [(lam v3_shape_tail_39_1588
                                                                 [(lam v3_shape_tail_40_1589
                                                                    [(lam v3_shape_tail_41_1590
                                                                    [(lam v3_shape_tail_42_1591
                                                                    [(lam v3_shape_tail_43_1592
                                                                    [(lam v3_shape_tail_44_1593
                                                                    [(lam v3_shape_tail_45_1594
                                                                    [(lam v3_shape_tail_46_1595
                                                                    [(lam v3_shape_tail_47_1596
                                                                    [(lam v3_shape_tail_48_1597
                                                                    [(lam v3_shape_tail_49_1598
                                                                    [(lam v3_shape_tail_50_1599
                                                                    [(lam v3_shape_tail_51_1600
                                                                    [(lam v3_shape_tail_52_1601
                                                                    [(lam v3_shape_tail_53_1602
                                                                    [(lam v3_shape_tail_54_1603
                                                                    [(lam v3_shape_is_null_55_1604
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_is_null_55_1604
                                                                    (delay
                                                                    [(lam v3_si_pair_1605
                                                                    [(lam v3_si_tag_1606
                                                                    [(lam v3_shape_tag_equal_34_1607
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_tag_equal_34_1607
                                                                    (delay
                                                                    [(lam v3_si_fields_1608
                                                                    [(lam v3_shape_tail_26_1609
                                                                    [(lam v3_shape_tail_27_1611
                                                                    [(lam v3_maybeDatum_1612
                                                                    [(lam v3_shape_is_null_28_1613
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_is_null_28_1613
                                                                    (delay
                                                                    [(lam v3_md_pair_1614
                                                                    [(lam v3_md_tag_1615
                                                                    [(lam v3_shape_tag_equal_21_1616
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_tag_equal_21_1616
                                                                    (delay
                                                                    [(lam v3_md_fields_1617
                                                                    [(lam v3_shape_tail_16_1618
                                                                    [(lam v3_shape_is_null_17_1620
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_is_null_17_1620
                                                                    (delay
                                                                    [(lam sha256_result_2_1621
                                                                    [(lam WS_HASH_B_1623
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin equalsByteString)
                                                                    sha256_result_2_1621
                                                                    WS_HASH_B_1623]
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_9_1625
                                                                    [(lam eq_result_13_1627
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_13_1627
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    x_9_1625
                                                                    (con integer 5)]])
                                                                    [(builtin lengthOfByteString)
                                                                    (con bytestring #68656c6c6f)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin sha2_256)
                                                                    (con bytestring #68656c6c6f)]])
                                                                    [(builtin sha2_256)
                                                                    (con bytestring #68656c6c6f)]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    v3_shape_tail_16_1618]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_md_fields_1617]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    v3_md_pair_1614]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    v3_md_tag_1615
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    v3_md_pair_1614]])
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_1612]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    v3_shape_tail_27_1611]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    v3_shape_tail_26_1609]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_26_1609]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_si_fields_1608]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    v3_si_pair_1605]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    v3_si_tag_1606
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    v3_si_pair_1605]])
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_1582]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    v3_shape_tail_54_1603]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_53_1602]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_52_1601]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_51_1600]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_50_1599]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_49_1598]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_48_1597]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_47_1596]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_46_1595]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_45_1594]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_44_1593]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_43_1592]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_42_1591]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_41_1590]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_40_1589]])
                                                                   [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_39_1588]])
                                                                [(force
                                                                   (builtin tailList))
                                                                  v3_txinfo_fields_1587]])
                                                             [(force
                                                                (force
                                                                  (builtin sndPair)))
                                                               v3_txinfo_pair_1584]])
                                                         (delay (error))]))
                                                    [(builtin equalsInteger)
                                                      v3_txinfo_tag_1585
                                                      (con integer 0)]])
                                                 [(force
                                                    (force (builtin fstPair)))
                                                   v3_txinfo_pair_1584]])
                                              [(builtin unConstrData)
                                                D_TRANSACTION_1578]])
                                          (delay (error))]))
                                     [(force (builtin nullList))
                                       v3_shape_tail_80_1581]])
                                  [(force (builtin headList))
                                    v3_shape_tail_79_1579]])
                               [(force (builtin tailList))
                                 v3_shape_tail_79_1579]])
                            [(force (builtin tailList)) v3_shape_tail_78_1577]])
                         [(force (builtin headList)) v3_ctx_fields_1576]])
                      [(force (builtin tailList)) v3_ctx_fields_1576]])
                   [(force (force (builtin sndPair))) v3_ctx_pair_1573]])
               (delay (error))]))
          [(builtin equalsInteger) v3_ctx_tag_1574 (con integer 0)]])
       [(force (force (builtin fstPair))) v3_ctx_pair_1573]])
    [(builtin unConstrData) ctx_0]]))