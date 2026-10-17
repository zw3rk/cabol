(program 1.1.0
[(lam f_ifThenElse_5795
   [(lam f_headList_5796
      [(lam f_tailList_5797
         [(lam f_nullList_5798
            [(lam f_fstPair_5799
               [(lam f_sndPair_5800
                  (lam ctx_0
                    (force
                      [f_ifThenElse_5795
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_5676 (con integer 0))
                            (lam choose_data_case_5675 (con integer 1))
                            (lam choose_data_case_5674 (con integer 2))
                            (lam choose_data_case_5673 (con integer 3))
                            (lam choose_data_case_5672 (con integer 4))
                            (lam choose_data_case_5671 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_5679
                             (force
                               [f_ifThenElse_5795
                                 [(builtin equalsInteger)
                                   [f_fstPair_5799 v3_ctx_pair_5679]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_5682
                                      (force
                                        [f_ifThenElse_5795
                                          [f_nullList_5798 v3_ctx_fields_5682]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_156_5684
                                               [(lam D_TRANSACTION_5685
                                                  (force
                                                    [f_ifThenElse_5795
                                                      [f_nullList_5798
                                                        v3_shape_tail_156_5684]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_158_5687
                                                           [(lam D_REDEEMER_5688
                                                              (force
                                                                [f_ifThenElse_5795
                                                                  [f_nullList_5798
                                                                    v3_shape_tail_158_5687]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_160_5690
                                                                    [(lam SCRIPT_INFO_5691
                                                                    (force
                                                                    [f_ifThenElse_5795
                                                                    [f_nullList_5798
                                                                    v3_shape_tail_160_5690]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5795
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    D_TRANSACTION_5685
                                                                    (lam choose_data_case_5698
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5697
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5696
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5695
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5694
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5693
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_5701
                                                                    (force
                                                                    [f_ifThenElse_5795
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_5799
                                                                    v3_txinfo_pair_5701]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_5704
                                                                    (force
                                                                    [f_ifThenElse_5795
                                                                    [f_nullList_5798
                                                                    v3_txinfo_fields_5704]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_81_5706
                                                                    (force
                                                                    [f_ifThenElse_5795
                                                                    [f_nullList_5798
                                                                    v3_shape_tail_81_5706]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_83_5708
                                                                    (force
                                                                    [f_ifThenElse_5795
                                                                    [f_nullList_5798
                                                                    v3_shape_tail_83_5708]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_85_5710
                                                                    (force
                                                                    [f_ifThenElse_5795
                                                                    [f_nullList_5798
                                                                    v3_shape_tail_85_5710]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_87_5712
                                                                    (force
                                                                    [f_ifThenElse_5795
                                                                    [f_nullList_5798
                                                                    v3_shape_tail_87_5712]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_89_5714
                                                                    (force
                                                                    [f_ifThenElse_5795
                                                                    [f_nullList_5798
                                                                    v3_shape_tail_89_5714]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_91_5716
                                                                    (force
                                                                    [f_ifThenElse_5795
                                                                    [f_nullList_5798
                                                                    v3_shape_tail_91_5716]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_93_5718
                                                                    (force
                                                                    [f_ifThenElse_5795
                                                                    [f_nullList_5798
                                                                    v3_shape_tail_93_5718]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_95_5720
                                                                    (force
                                                                    [f_ifThenElse_5795
                                                                    [f_nullList_5798
                                                                    v3_shape_tail_95_5720]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_97_5722
                                                                    (force
                                                                    [f_ifThenElse_5795
                                                                    [f_nullList_5798
                                                                    v3_shape_tail_97_5722]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_99_5724
                                                                    (force
                                                                    [f_ifThenElse_5795
                                                                    [f_nullList_5798
                                                                    v3_shape_tail_99_5724]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_101_5726
                                                                    (force
                                                                    [f_ifThenElse_5795
                                                                    [f_nullList_5798
                                                                    v3_shape_tail_101_5726]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_103_5728
                                                                    (force
                                                                    [f_ifThenElse_5795
                                                                    [f_nullList_5798
                                                                    v3_shape_tail_103_5728]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_105_5730
                                                                    (force
                                                                    [f_ifThenElse_5795
                                                                    [f_nullList_5798
                                                                    v3_shape_tail_105_5730]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_107_5732
                                                                    (force
                                                                    [f_ifThenElse_5795
                                                                    [f_nullList_5798
                                                                    v3_shape_tail_107_5732]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_109_5734
                                                                    (force
                                                                    [f_ifThenElse_5795
                                                                    [f_nullList_5798
                                                                    v3_shape_tail_109_5734]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5795
                                                                    [f_nullList_5798
                                                                    [f_tailList_5797
                                                                    v3_shape_tail_109_5734]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5795
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_5691
                                                                    (lam choose_data_case_5743
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5742
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5741
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5740
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5739
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5738
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_5746
                                                                    (force
                                                                    [f_ifThenElse_5795
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_5799
                                                                    v3_si_pair_5746]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_5749
                                                                    (force
                                                                    [f_ifThenElse_5795
                                                                    [f_nullList_5798
                                                                    v3_si_fields_5749]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_60_5751
                                                                    [(lam CURRENT_SPENDING_UTXO_5752
                                                                    (force
                                                                    [f_ifThenElse_5795
                                                                    [f_nullList_5798
                                                                    v3_shape_tail_60_5751]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_62_5754
                                                                    [(lam v3_maybeDatum_5755
                                                                    (force
                                                                    [f_ifThenElse_5795
                                                                    [f_nullList_5798
                                                                    v3_shape_tail_62_5754]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5795
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_5755
                                                                    (lam choose_data_case_5762
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5761
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5760
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5759
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5758
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5757
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_5765
                                                                    (force
                                                                    [f_ifThenElse_5795
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_5799
                                                                    v3_md_pair_5765]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_5768
                                                                    (force
                                                                    [f_ifThenElse_5795
                                                                    [f_nullList_5798
                                                                    v3_md_fields_5768]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_44_5770
                                                                    [(lam D_DATUM_5771
                                                                    (force
                                                                    [f_ifThenElse_5795
                                                                    [f_nullList_5798
                                                                    v3_shape_tail_44_5770]
                                                                    (delay
                                                                    [(lam link_fields_cached_d_redeemer_1_5775
                                                                    (force
                                                                    [f_ifThenElse_5795
                                                                    [(builtin verifyEd25519Signature)
                                                                    (con bytestring #677a74d964e4a84ffa5025a8b5537b5c4a37ad6d146e854783ac734684a207c4)
                                                                    [(builtin unBData)
                                                                    [f_headList_5796
                                                                    link_fields_cached_d_redeemer_1_5775]]
                                                                    [(builtin unBData)
                                                                    [f_headList_5796
                                                                    [f_tailList_5797
                                                                    link_fields_cached_d_redeemer_1_5775]]]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5795
                                                                    [(builtin verifyEd25519Signature)
                                                                    (con bytestring #677a74d964e4a84ffa5025a8b5537b5c4a37ad6d146e854783ac734684a207c4)
                                                                    [(builtin unBData)
                                                                    [f_headList_5796
                                                                    link_fields_cached_d_redeemer_1_5775]]
                                                                    [(builtin unBData)
                                                                    [f_headList_5796
                                                                    [f_tailList_5797
                                                                    link_fields_cached_d_redeemer_1_5775]]]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5795
                                                                    (force
                                                                    [f_ifThenElse_5795
                                                                    [(builtin verifyEd25519Signature)
                                                                    (con bytestring #677a74d964e4a84ffa5025a8b5537b5c4a37ad6d146e854783ac734684a207c4)
                                                                    [(builtin unBData)
                                                                    [f_headList_5796
                                                                    link_fields_cached_d_redeemer_1_5775]]
                                                                    [(builtin unBData)
                                                                    [f_headList_5796
                                                                    [f_tailList_5797
                                                                    link_fields_cached_d_redeemer_1_5775]]]]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))])
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_sndPair_5800
                                                                    [(builtin unConstrData)
                                                                    D_REDEEMER_5688]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_5796
                                                                    v3_md_fields_5768]])
                                                                    [f_tailList_5797
                                                                    v3_md_fields_5768]])]))
                                                                    [f_sndPair_5800
                                                                    v3_md_pair_5765]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_5755]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_5796
                                                                    v3_shape_tail_60_5751]])
                                                                    [f_tailList_5797
                                                                    v3_shape_tail_60_5751]])]))
                                                                    [f_headList_5796
                                                                    v3_si_fields_5749]])
                                                                    [f_tailList_5797
                                                                    v3_si_fields_5749]])]))
                                                                    [f_sndPair_5800
                                                                    v3_si_pair_5746]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_5691]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_5797
                                                                    v3_shape_tail_107_5732]])]))
                                                                    [f_tailList_5797
                                                                    v3_shape_tail_105_5730]])]))
                                                                    [f_tailList_5797
                                                                    v3_shape_tail_103_5728]])]))
                                                                    [f_tailList_5797
                                                                    v3_shape_tail_101_5726]])]))
                                                                    [f_tailList_5797
                                                                    v3_shape_tail_99_5724]])]))
                                                                    [f_tailList_5797
                                                                    v3_shape_tail_97_5722]])]))
                                                                    [f_tailList_5797
                                                                    v3_shape_tail_95_5720]])]))
                                                                    [f_tailList_5797
                                                                    v3_shape_tail_93_5718]])]))
                                                                    [f_tailList_5797
                                                                    v3_shape_tail_91_5716]])]))
                                                                    [f_tailList_5797
                                                                    v3_shape_tail_89_5714]])]))
                                                                    [f_tailList_5797
                                                                    v3_shape_tail_87_5712]])]))
                                                                    [f_tailList_5797
                                                                    v3_shape_tail_85_5710]])]))
                                                                    [f_tailList_5797
                                                                    v3_shape_tail_83_5708]])]))
                                                                    [f_tailList_5797
                                                                    v3_shape_tail_81_5706]])]))
                                                                    [f_tailList_5797
                                                                    v3_txinfo_fields_5704]])]))
                                                                    [f_sndPair_5800
                                                                    v3_txinfo_pair_5701]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    D_TRANSACTION_5685]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_5796
                                                                    v3_shape_tail_158_5687]])
                                                                    [f_tailList_5797
                                                                    v3_shape_tail_158_5687]])]))
                                                             [f_headList_5796
                                                               v3_shape_tail_156_5684]])
                                                          [f_tailList_5797
                                                            v3_shape_tail_156_5684]])]))
                                                 [f_headList_5796
                                                   v3_ctx_fields_5682]])
                                              [f_tailList_5797
                                                v3_ctx_fields_5682]])]))
                                     [f_sndPair_5800 v3_ctx_pair_5679]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])