(program 1.1.0
(lam ctx_0
  [(lam v3_ctx_pair_1702
     [(lam v3_ctx_tag_1703
        [(lam v3_shape_tag_equal_104_1704
           (force
             [(force (builtin ifThenElse))
               v3_shape_tag_equal_104_1704
               (delay
                 [(lam v3_ctx_fields_1705
                    [(lam v3_shape_tail_93_1706
                       [(lam D_TRANSACTION_1707
                          [(lam v3_shape_tail_94_1708
                             [(lam v3_shape_tail_95_1710
                                [(lam SCRIPT_INFO_1711
                                   [(lam v3_shape_is_null_96_1712
                                      (force
                                        [(force (builtin ifThenElse))
                                          v3_shape_is_null_96_1712
                                          (delay
                                            [(lam v3_txinfo_pair_1713
                                               [(lam v3_txinfo_tag_1714
                                                  [(lam v3_shape_tag_equal_88_1715
                                                     (force
                                                       [(force
                                                          (builtin ifThenElse))
                                                         v3_shape_tag_equal_88_1715
                                                         (delay
                                                           [(lam v3_txinfo_fields_1716
                                                              [(lam v3_shape_tail_54_1717
                                                                 [(lam v3_shape_tail_55_1718
                                                                    [(lam v3_shape_tail_56_1719
                                                                    [(lam v3_shape_tail_57_1720
                                                                    [(lam v3_shape_tail_58_1721
                                                                    [(lam v3_shape_tail_59_1722
                                                                    [(lam v3_shape_tail_60_1723
                                                                    [(lam v3_shape_tail_61_1724
                                                                    [(lam v3_shape_tail_62_1725
                                                                    [(lam v3_shape_tail_63_1726
                                                                    [(lam v3_shape_tail_64_1727
                                                                    [(lam v3_shape_tail_65_1728
                                                                    [(lam v3_shape_tail_66_1729
                                                                    [(lam v3_shape_tail_67_1730
                                                                    [(lam v3_shape_tail_68_1731
                                                                    [(lam v3_shape_tail_69_1732
                                                                    [(lam v3_shape_is_null_70_1733
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_is_null_70_1733
                                                                    (delay
                                                                    [(lam v3_si_pair_1734
                                                                    [(lam v3_si_tag_1735
                                                                    [(lam v3_shape_tag_equal_49_1736
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_tag_equal_49_1736
                                                                    (delay
                                                                    [(lam v3_si_fields_1737
                                                                    [(lam v3_shape_tail_41_1738
                                                                    [(lam v3_shape_tail_42_1740
                                                                    [(lam v3_maybeDatum_1741
                                                                    [(lam v3_shape_is_null_43_1742
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_is_null_43_1742
                                                                    (delay
                                                                    [(lam v3_md_pair_1743
                                                                    [(lam v3_md_tag_1744
                                                                    [(lam v3_shape_tag_equal_36_1745
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_tag_equal_36_1745
                                                                    (delay
                                                                    [(lam v3_md_fields_1746
                                                                    [(lam v3_shape_tail_31_1747
                                                                    [(lam v3_shape_is_null_32_1749
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_is_null_32_1749
                                                                    (delay
                                                                    [(lam sha256_result_2_1750
                                                                    [(lam sha3_256_result_4_1751
                                                                    [(lam blake2b_256_result_6_1752
                                                                    [(lam blake2b_224_result_8_1753
                                                                    [(lam keccak_256_result_10_1754
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin equalsByteString)
                                                                    sha256_result_2_1750
                                                                    sha256_result_2_1750]
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin equalsByteString)
                                                                    sha3_256_result_4_1751
                                                                    sha3_256_result_4_1751]
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin equalsByteString)
                                                                    blake2b_256_result_6_1752
                                                                    blake2b_256_result_6_1752]
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin equalsByteString)
                                                                    blake2b_224_result_8_1753
                                                                    blake2b_224_result_8_1753]
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin equalsByteString)
                                                                    keccak_256_result_10_1754
                                                                    keccak_256_result_10_1754]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin keccak_256)
                                                                    (con bytestring #68656c6c6f)]])
                                                                    [(builtin blake2b_224)
                                                                    (con bytestring #68656c6c6f)]])
                                                                    [(builtin blake2b_256)
                                                                    (con bytestring #68656c6c6f)]])
                                                                    [(builtin sha3_256)
                                                                    (con bytestring #68656c6c6f)]])
                                                                    [(builtin sha2_256)
                                                                    (con bytestring #68656c6c6f)]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    v3_shape_tail_31_1747]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_md_fields_1746]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    v3_md_pair_1743]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    v3_md_tag_1744
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    v3_md_pair_1743]])
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_1741]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    v3_shape_tail_42_1740]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    v3_shape_tail_41_1738]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_41_1738]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_si_fields_1737]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    v3_si_pair_1734]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    v3_si_tag_1735
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    v3_si_pair_1734]])
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_1711]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    v3_shape_tail_69_1732]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_68_1731]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_67_1730]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_66_1729]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_65_1728]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_64_1727]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_63_1726]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_62_1725]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_61_1724]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_60_1723]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_59_1722]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_58_1721]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_57_1720]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_56_1719]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_55_1718]])
                                                                   [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_54_1717]])
                                                                [(force
                                                                   (builtin tailList))
                                                                  v3_txinfo_fields_1716]])
                                                             [(force
                                                                (force
                                                                  (builtin sndPair)))
                                                               v3_txinfo_pair_1713]])
                                                         (delay (error))]))
                                                    [(builtin equalsInteger)
                                                      v3_txinfo_tag_1714
                                                      (con integer 0)]])
                                                 [(force
                                                    (force (builtin fstPair)))
                                                   v3_txinfo_pair_1713]])
                                              [(builtin unConstrData)
                                                D_TRANSACTION_1707]])
                                          (delay (error))]))
                                     [(force (builtin nullList))
                                       v3_shape_tail_95_1710]])
                                  [(force (builtin headList))
                                    v3_shape_tail_94_1708]])
                               [(force (builtin tailList))
                                 v3_shape_tail_94_1708]])
                            [(force (builtin tailList)) v3_shape_tail_93_1706]])
                         [(force (builtin headList)) v3_ctx_fields_1705]])
                      [(force (builtin tailList)) v3_ctx_fields_1705]])
                   [(force (force (builtin sndPair))) v3_ctx_pair_1702]])
               (delay (error))]))
          [(builtin equalsInteger) v3_ctx_tag_1703 (con integer 0)]])
       [(force (force (builtin fstPair))) v3_ctx_pair_1702]])
    [(builtin unConstrData) ctx_0]]))