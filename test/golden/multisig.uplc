(program 1.1.0
[(lam f_ifThenElse_8739
   [(lam f_headList_8740
      [(lam f_tailList_8741
         [(lam f_nullList_8742
            [(lam f_fstPair_8743
               [(lam f_sndPair_8744
                  [(lam Z_8733
                     (lam ctx_0
                       (force
                         [f_ifThenElse_8739
                           [(builtin equalsInteger)
                             [(force (builtin chooseData))
                               ctx_0
                               (lam choose_data_case_8581 (con integer 0))
                               (lam choose_data_case_8580 (con integer 1))
                               (lam choose_data_case_8579 (con integer 2))
                               (lam choose_data_case_8578 (con integer 3))
                               (lam choose_data_case_8577 (con integer 4))
                               (lam choose_data_case_8576 (con integer 5))]
                             (con integer 0)]
                           (delay
                             [(lam v3_ctx_pair_8584
                                (force
                                  [f_ifThenElse_8739
                                    [(builtin equalsInteger)
                                      [f_fstPair_8743 v3_ctx_pair_8584]
                                      (con integer 0)]
                                    (delay
                                      [(lam v3_ctx_fields_8587
                                         (force
                                           [f_ifThenElse_8739
                                             [f_nullList_8742
                                               v3_ctx_fields_8587]
                                             (delay (error))
                                             (delay
                                               [(lam v3_shape_tail_184_8589
                                                  [(lam MULTISIG_TRANSACTION_8590
                                                     (force
                                                       [f_ifThenElse_8739
                                                         [f_nullList_8742
                                                           v3_shape_tail_184_8589]
                                                         (delay (error))
                                                         (delay
                                                           [(lam v3_shape_tail_186_8592
                                                              [(lam MULTISIG_REDEEMER_8593
                                                                 (force
                                                                   [f_ifThenElse_8739
                                                                    [f_nullList_8742
                                                                    v3_shape_tail_186_8592]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_188_8595
                                                                    [(lam SCRIPT_INFO_8596
                                                                    (force
                                                                    [f_ifThenElse_8739
                                                                    [f_nullList_8742
                                                                    v3_shape_tail_188_8595]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_8739
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    MULTISIG_TRANSACTION_8590
                                                                    (lam choose_data_case_8603
                                                                    (con integer 0))
                                                                    (lam choose_data_case_8602
                                                                    (con integer 1))
                                                                    (lam choose_data_case_8601
                                                                    (con integer 2))
                                                                    (lam choose_data_case_8600
                                                                    (con integer 3))
                                                                    (lam choose_data_case_8599
                                                                    (con integer 4))
                                                                    (lam choose_data_case_8598
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_8606
                                                                    (force
                                                                    [f_ifThenElse_8739
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_8743
                                                                    v3_txinfo_pair_8606]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_8609
                                                                    (force
                                                                    [f_ifThenElse_8739
                                                                    [f_nullList_8742
                                                                    v3_txinfo_fields_8609]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_109_8611
                                                                    (force
                                                                    [f_ifThenElse_8739
                                                                    [f_nullList_8742
                                                                    v3_shape_tail_109_8611]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_111_8613
                                                                    (force
                                                                    [f_ifThenElse_8739
                                                                    [f_nullList_8742
                                                                    v3_shape_tail_111_8613]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_113_8615
                                                                    (force
                                                                    [f_ifThenElse_8739
                                                                    [f_nullList_8742
                                                                    v3_shape_tail_113_8615]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_115_8617
                                                                    (force
                                                                    [f_ifThenElse_8739
                                                                    [f_nullList_8742
                                                                    v3_shape_tail_115_8617]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_117_8619
                                                                    (force
                                                                    [f_ifThenElse_8739
                                                                    [f_nullList_8742
                                                                    v3_shape_tail_117_8619]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_119_8621
                                                                    (force
                                                                    [f_ifThenElse_8739
                                                                    [f_nullList_8742
                                                                    v3_shape_tail_119_8621]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_121_8623
                                                                    (force
                                                                    [f_ifThenElse_8739
                                                                    [f_nullList_8742
                                                                    v3_shape_tail_121_8623]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_123_8625
                                                                    (force
                                                                    [f_ifThenElse_8739
                                                                    [f_nullList_8742
                                                                    v3_shape_tail_123_8625]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_125_8627
                                                                    (force
                                                                    [f_ifThenElse_8739
                                                                    [f_nullList_8742
                                                                    v3_shape_tail_125_8627]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_127_8629
                                                                    (force
                                                                    [f_ifThenElse_8739
                                                                    [f_nullList_8742
                                                                    v3_shape_tail_127_8629]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_129_8631
                                                                    (force
                                                                    [f_ifThenElse_8739
                                                                    [f_nullList_8742
                                                                    v3_shape_tail_129_8631]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_131_8633
                                                                    (force
                                                                    [f_ifThenElse_8739
                                                                    [f_nullList_8742
                                                                    v3_shape_tail_131_8633]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_133_8635
                                                                    (force
                                                                    [f_ifThenElse_8739
                                                                    [f_nullList_8742
                                                                    v3_shape_tail_133_8635]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_135_8637
                                                                    (force
                                                                    [f_ifThenElse_8739
                                                                    [f_nullList_8742
                                                                    v3_shape_tail_135_8637]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_137_8639
                                                                    (force
                                                                    [f_ifThenElse_8739
                                                                    [f_nullList_8742
                                                                    v3_shape_tail_137_8639]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_8739
                                                                    [f_nullList_8742
                                                                    [f_tailList_8741
                                                                    v3_shape_tail_137_8639]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_8739
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_8596
                                                                    (lam choose_data_case_8648
                                                                    (con integer 0))
                                                                    (lam choose_data_case_8647
                                                                    (con integer 1))
                                                                    (lam choose_data_case_8646
                                                                    (con integer 2))
                                                                    (lam choose_data_case_8645
                                                                    (con integer 3))
                                                                    (lam choose_data_case_8644
                                                                    (con integer 4))
                                                                    (lam choose_data_case_8643
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_8651
                                                                    (force
                                                                    [f_ifThenElse_8739
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_8743
                                                                    v3_si_pair_8651]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_8654
                                                                    (force
                                                                    [f_ifThenElse_8739
                                                                    [f_nullList_8742
                                                                    v3_si_fields_8654]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_88_8656
                                                                    [(lam CURRENT_SPENDING_UTXO_8657
                                                                    (force
                                                                    [f_ifThenElse_8739
                                                                    [f_nullList_8742
                                                                    v3_shape_tail_88_8656]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_90_8659
                                                                    [(lam v3_maybeDatum_8660
                                                                    (force
                                                                    [f_ifThenElse_8739
                                                                    [f_nullList_8742
                                                                    v3_shape_tail_90_8659]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_8739
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_8660
                                                                    (lam choose_data_case_8667
                                                                    (con integer 0))
                                                                    (lam choose_data_case_8666
                                                                    (con integer 1))
                                                                    (lam choose_data_case_8665
                                                                    (con integer 2))
                                                                    (lam choose_data_case_8664
                                                                    (con integer 3))
                                                                    (lam choose_data_case_8663
                                                                    (con integer 4))
                                                                    (lam choose_data_case_8662
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_8670
                                                                    (force
                                                                    [f_ifThenElse_8739
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_8743
                                                                    v3_md_pair_8670]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_8673
                                                                    (force
                                                                    [f_ifThenElse_8739
                                                                    [f_nullList_8742
                                                                    v3_md_fields_8673]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_72_8675
                                                                    [(lam MULTISIG_DATUM_8676
                                                                    (force
                                                                    [f_ifThenElse_8739
                                                                    [f_nullList_8742
                                                                    v3_shape_tail_72_8675]
                                                                    (delay
                                                                    [Z_8733
                                                                    (lam self_6_8678
                                                                    (lam WS_SIGNER_INDEX_8679
                                                                    (lam WS_SIGNATURE_COUNT_8680
                                                                    (force
                                                                    [f_ifThenElse_8739
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 3)
                                                                    WS_SIGNER_INDEX_8679]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_8739
                                                                    [(builtin lessThanInteger)
                                                                    WS_SIGNATURE_COUNT_8680
                                                                    (con integer 2)]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_8739
                                                                    [Z_8733
                                                                    (lam self_30_8696
                                                                    (lam lst_32_8697
                                                                    (lam item_33_8698
                                                                    (force
                                                                    [f_ifThenElse_8739
                                                                    [f_nullList_8742
                                                                    lst_32_8697]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_8739
                                                                    [(builtin equalsData)
                                                                    [f_headList_8740
                                                                    lst_32_8697]
                                                                    item_33_8698]
                                                                    (delay
                                                                    (con bool True))
                                                                    (delay
                                                                    [self_30_8696
                                                                    [f_tailList_8741
                                                                    lst_32_8697]
                                                                    item_33_8698])]))]))))
                                                                    [(builtin unListData)
                                                                    [f_headList_8740
                                                                    [f_tailList_8741
                                                                    [f_tailList_8741
                                                                    [f_tailList_8741
                                                                    [f_tailList_8741
                                                                    [f_tailList_8741
                                                                    [f_tailList_8741
                                                                    [f_tailList_8741
                                                                    [f_tailList_8741
                                                                    v3_txinfo_fields_8609]]]]]]]]]]
                                                                    [Z_8733
                                                                    (lam self_14_8710
                                                                    (lam fnd_lst_15_8711
                                                                    (lam fnd_idx_16_8712
                                                                    (force
                                                                    [f_ifThenElse_8739
                                                                    [(builtin equalsInteger)
                                                                    fnd_idx_16_8712
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [f_headList_8740
                                                                    fnd_lst_15_8711])
                                                                    (delay
                                                                    [self_14_8710
                                                                    [f_tailList_8741
                                                                    fnd_lst_15_8711]
                                                                    [(builtin subtractInteger)
                                                                    fnd_idx_16_8712
                                                                    (con integer 1)]])]))))
                                                                    [(builtin unListData)
                                                                    [f_headList_8740
                                                                    [f_sndPair_8744
                                                                    [(builtin unConstrData)
                                                                    MULTISIG_DATUM_8676]]]]
                                                                    [(builtin subtractInteger)
                                                                    WS_SIGNER_INDEX_8679
                                                                    (con integer 1)]]]
                                                                    (delay
                                                                    [self_6_8678
                                                                    [(builtin addInteger)
                                                                    WS_SIGNER_INDEX_8679
                                                                    (con integer 1)]
                                                                    [(builtin addInteger)
                                                                    WS_SIGNATURE_COUNT_8680
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [self_6_8678
                                                                    [(builtin addInteger)
                                                                    WS_SIGNER_INDEX_8679
                                                                    (con integer 1)]
                                                                    WS_SIGNATURE_COUNT_8680])]))]))))
                                                                    (con integer 1)
                                                                    (con integer 0)])
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_8740
                                                                    v3_md_fields_8673]])
                                                                    [f_tailList_8741
                                                                    v3_md_fields_8673]])]))
                                                                    [f_sndPair_8744
                                                                    v3_md_pair_8670]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_8660]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_8740
                                                                    v3_shape_tail_88_8656]])
                                                                    [f_tailList_8741
                                                                    v3_shape_tail_88_8656]])]))
                                                                    [f_headList_8740
                                                                    v3_si_fields_8654]])
                                                                    [f_tailList_8741
                                                                    v3_si_fields_8654]])]))
                                                                    [f_sndPair_8744
                                                                    v3_si_pair_8651]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_8596]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_8741
                                                                    v3_shape_tail_135_8637]])]))
                                                                    [f_tailList_8741
                                                                    v3_shape_tail_133_8635]])]))
                                                                    [f_tailList_8741
                                                                    v3_shape_tail_131_8633]])]))
                                                                    [f_tailList_8741
                                                                    v3_shape_tail_129_8631]])]))
                                                                    [f_tailList_8741
                                                                    v3_shape_tail_127_8629]])]))
                                                                    [f_tailList_8741
                                                                    v3_shape_tail_125_8627]])]))
                                                                    [f_tailList_8741
                                                                    v3_shape_tail_123_8625]])]))
                                                                    [f_tailList_8741
                                                                    v3_shape_tail_121_8623]])]))
                                                                    [f_tailList_8741
                                                                    v3_shape_tail_119_8621]])]))
                                                                    [f_tailList_8741
                                                                    v3_shape_tail_117_8619]])]))
                                                                    [f_tailList_8741
                                                                    v3_shape_tail_115_8617]])]))
                                                                    [f_tailList_8741
                                                                    v3_shape_tail_113_8615]])]))
                                                                    [f_tailList_8741
                                                                    v3_shape_tail_111_8613]])]))
                                                                    [f_tailList_8741
                                                                    v3_shape_tail_109_8611]])]))
                                                                    [f_tailList_8741
                                                                    v3_txinfo_fields_8609]])]))
                                                                    [f_sndPair_8744
                                                                    v3_txinfo_pair_8606]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    MULTISIG_TRANSACTION_8590]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_8740
                                                                    v3_shape_tail_186_8592]])
                                                                    [f_tailList_8741
                                                                    v3_shape_tail_186_8592]])]))
                                                                [f_headList_8740
                                                                  v3_shape_tail_184_8589]])
                                                             [f_tailList_8741
                                                               v3_shape_tail_184_8589]])]))
                                                    [f_headList_8740
                                                      v3_ctx_fields_8587]])
                                                 [f_tailList_8741
                                                   v3_ctx_fields_8587]])]))
                                        [f_sndPair_8744 v3_ctx_pair_8584]])
                                    (delay (error))]))
                               [(builtin unConstrData) ctx_0]])
                           (delay (error))])))
                    (lam f_8734
                      [(lam x_8735
                         [f_8734 (lam v_8736 [x_8735 x_8735 v_8736])])
                        (lam x_8737
                          [f_8734 (lam v_8738 [x_8737 x_8737 v_8738])])])])
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])