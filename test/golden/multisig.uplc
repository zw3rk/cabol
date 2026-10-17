(program 1.1.0
[(lam f_ifThenElse_9797
   [(lam f_headList_9798
      [(lam f_tailList_9799
         [(lam f_nullList_9800
            [(lam f_fstPair_9801
               [(lam f_sndPair_9802
                  [(lam Z_9791
                     (lam ctx_0
                       (force
                         [f_ifThenElse_9797
                           [(builtin equalsInteger)
                             [(force (builtin chooseData))
                               ctx_0
                               (lam choose_data_case_9628 (con integer 0))
                               (lam choose_data_case_9627 (con integer 1))
                               (lam choose_data_case_9626 (con integer 2))
                               (lam choose_data_case_9625 (con integer 3))
                               (lam choose_data_case_9624 (con integer 4))
                               (lam choose_data_case_9623 (con integer 5))]
                             (con integer 0)]
                           (delay
                             [(lam v3_ctx_pair_9631
                                (force
                                  [f_ifThenElse_9797
                                    [(builtin equalsInteger)
                                      [f_fstPair_9801 v3_ctx_pair_9631]
                                      (con integer 0)]
                                    (delay
                                      [(lam v3_ctx_fields_9634
                                         (force
                                           [f_ifThenElse_9797
                                             [f_nullList_9800
                                               v3_ctx_fields_9634]
                                             (delay (error))
                                             (delay
                                               [(lam v3_shape_tail_185_9636
                                                  [(lam MULTISIG_TRANSACTION_9637
                                                     (force
                                                       [f_ifThenElse_9797
                                                         [f_nullList_9800
                                                           v3_shape_tail_185_9636]
                                                         (delay (error))
                                                         (delay
                                                           [(lam v3_shape_tail_187_9639
                                                              [(lam MULTISIG_REDEEMER_9640
                                                                 (force
                                                                   [f_ifThenElse_9797
                                                                    [f_nullList_9800
                                                                    v3_shape_tail_187_9639]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_189_9642
                                                                    [(lam SCRIPT_INFO_9643
                                                                    (force
                                                                    [f_ifThenElse_9797
                                                                    [f_nullList_9800
                                                                    v3_shape_tail_189_9642]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_9797
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    MULTISIG_TRANSACTION_9637
                                                                    (lam choose_data_case_9650
                                                                    (con integer 0))
                                                                    (lam choose_data_case_9649
                                                                    (con integer 1))
                                                                    (lam choose_data_case_9648
                                                                    (con integer 2))
                                                                    (lam choose_data_case_9647
                                                                    (con integer 3))
                                                                    (lam choose_data_case_9646
                                                                    (con integer 4))
                                                                    (lam choose_data_case_9645
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_9653
                                                                    (force
                                                                    [f_ifThenElse_9797
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_9801
                                                                    v3_txinfo_pair_9653]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_9656
                                                                    (force
                                                                    [f_ifThenElse_9797
                                                                    [f_nullList_9800
                                                                    v3_txinfo_fields_9656]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_110_9658
                                                                    (force
                                                                    [f_ifThenElse_9797
                                                                    [f_nullList_9800
                                                                    v3_shape_tail_110_9658]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_112_9660
                                                                    (force
                                                                    [f_ifThenElse_9797
                                                                    [f_nullList_9800
                                                                    v3_shape_tail_112_9660]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_114_9662
                                                                    (force
                                                                    [f_ifThenElse_9797
                                                                    [f_nullList_9800
                                                                    v3_shape_tail_114_9662]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_116_9664
                                                                    (force
                                                                    [f_ifThenElse_9797
                                                                    [f_nullList_9800
                                                                    v3_shape_tail_116_9664]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_118_9666
                                                                    (force
                                                                    [f_ifThenElse_9797
                                                                    [f_nullList_9800
                                                                    v3_shape_tail_118_9666]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_120_9668
                                                                    (force
                                                                    [f_ifThenElse_9797
                                                                    [f_nullList_9800
                                                                    v3_shape_tail_120_9668]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_122_9670
                                                                    (force
                                                                    [f_ifThenElse_9797
                                                                    [f_nullList_9800
                                                                    v3_shape_tail_122_9670]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_124_9672
                                                                    (force
                                                                    [f_ifThenElse_9797
                                                                    [f_nullList_9800
                                                                    v3_shape_tail_124_9672]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_126_9674
                                                                    (force
                                                                    [f_ifThenElse_9797
                                                                    [f_nullList_9800
                                                                    v3_shape_tail_126_9674]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_128_9676
                                                                    (force
                                                                    [f_ifThenElse_9797
                                                                    [f_nullList_9800
                                                                    v3_shape_tail_128_9676]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_130_9678
                                                                    (force
                                                                    [f_ifThenElse_9797
                                                                    [f_nullList_9800
                                                                    v3_shape_tail_130_9678]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_132_9680
                                                                    (force
                                                                    [f_ifThenElse_9797
                                                                    [f_nullList_9800
                                                                    v3_shape_tail_132_9680]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_134_9682
                                                                    (force
                                                                    [f_ifThenElse_9797
                                                                    [f_nullList_9800
                                                                    v3_shape_tail_134_9682]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_136_9684
                                                                    (force
                                                                    [f_ifThenElse_9797
                                                                    [f_nullList_9800
                                                                    v3_shape_tail_136_9684]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_138_9686
                                                                    (force
                                                                    [f_ifThenElse_9797
                                                                    [f_nullList_9800
                                                                    v3_shape_tail_138_9686]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_9797
                                                                    [f_nullList_9800
                                                                    [f_tailList_9799
                                                                    v3_shape_tail_138_9686]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_9797
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_9643
                                                                    (lam choose_data_case_9695
                                                                    (con integer 0))
                                                                    (lam choose_data_case_9694
                                                                    (con integer 1))
                                                                    (lam choose_data_case_9693
                                                                    (con integer 2))
                                                                    (lam choose_data_case_9692
                                                                    (con integer 3))
                                                                    (lam choose_data_case_9691
                                                                    (con integer 4))
                                                                    (lam choose_data_case_9690
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_9698
                                                                    (force
                                                                    [f_ifThenElse_9797
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_9801
                                                                    v3_si_pair_9698]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_9701
                                                                    (force
                                                                    [f_ifThenElse_9797
                                                                    [f_nullList_9800
                                                                    v3_si_fields_9701]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_89_9703
                                                                    [(lam CURRENT_SPENDING_UTXO_9704
                                                                    (force
                                                                    [f_ifThenElse_9797
                                                                    [f_nullList_9800
                                                                    v3_shape_tail_89_9703]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_91_9706
                                                                    [(lam v3_maybeDatum_9707
                                                                    (force
                                                                    [f_ifThenElse_9797
                                                                    [f_nullList_9800
                                                                    v3_shape_tail_91_9706]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_9797
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_9707
                                                                    (lam choose_data_case_9714
                                                                    (con integer 0))
                                                                    (lam choose_data_case_9713
                                                                    (con integer 1))
                                                                    (lam choose_data_case_9712
                                                                    (con integer 2))
                                                                    (lam choose_data_case_9711
                                                                    (con integer 3))
                                                                    (lam choose_data_case_9710
                                                                    (con integer 4))
                                                                    (lam choose_data_case_9709
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_9717
                                                                    (force
                                                                    [f_ifThenElse_9797
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_9801
                                                                    v3_md_pair_9717]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_9720
                                                                    (force
                                                                    [f_ifThenElse_9797
                                                                    [f_nullList_9800
                                                                    v3_md_fields_9720]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_73_9722
                                                                    [(lam MULTISIG_DATUM_9723
                                                                    (force
                                                                    [f_ifThenElse_9797
                                                                    [f_nullList_9800
                                                                    v3_shape_tail_73_9722]
                                                                    (delay
                                                                    [Z_9791
                                                                    (lam self_6_9725
                                                                    (lam WS_SIGNER_INDEX_9726
                                                                    (lam WS_SIGNATURE_COUNT_9727
                                                                    (force
                                                                    [f_ifThenElse_9797
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 3)
                                                                    WS_SIGNER_INDEX_9726]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_9797
                                                                    [(builtin lessThanInteger)
                                                                    WS_SIGNATURE_COUNT_9727
                                                                    (con integer 2)]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_9797
                                                                    [Z_9791
                                                                    (lam self_30_9745
                                                                    (lam lst_33_9746
                                                                    (lam item_34_9747
                                                                    (force
                                                                    [f_ifThenElse_9797
                                                                    [(builtin equalsInteger)
                                                                    [Z_9791
                                                                    (lam length_rec_9748
                                                                    (lam lst_9749
                                                                    (lam acc_9750
                                                                    (force
                                                                    [f_ifThenElse_9797
                                                                    [f_nullList_9800
                                                                    lst_9749]
                                                                    (delay
                                                                    acc_9750)
                                                                    (delay
                                                                    [length_rec_9748
                                                                    [f_tailList_9799
                                                                    lst_9749]
                                                                    [(builtin addInteger)
                                                                    acc_9750
                                                                    (con integer 1)]])]))))
                                                                    lst_33_9746
                                                                    (con integer 0)]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_9797
                                                                    [(builtin equalsData)
                                                                    [f_headList_9798
                                                                    lst_33_9746]
                                                                    item_34_9747]
                                                                    (delay
                                                                    (con bool True))
                                                                    (delay
                                                                    [self_30_9745
                                                                    [f_tailList_9799
                                                                    lst_33_9746]
                                                                    item_34_9747])]))]))))
                                                                    [(builtin unListData)
                                                                    [f_headList_9798
                                                                    [f_tailList_9799
                                                                    [f_tailList_9799
                                                                    [f_tailList_9799
                                                                    [f_tailList_9799
                                                                    [f_tailList_9799
                                                                    [f_tailList_9799
                                                                    [f_tailList_9799
                                                                    [f_tailList_9799
                                                                    [f_sndPair_9802
                                                                    [(builtin unConstrData)
                                                                    MULTISIG_TRANSACTION_9637]]]]]]]]]]]]
                                                                    [Z_9791
                                                                    (lam self_14_9768
                                                                    (lam fnd_lst_15_9769
                                                                    (lam fnd_idx_16_9770
                                                                    (force
                                                                    [f_ifThenElse_9797
                                                                    [(builtin equalsInteger)
                                                                    fnd_idx_16_9770
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [f_headList_9798
                                                                    fnd_lst_15_9769])
                                                                    (delay
                                                                    [self_14_9768
                                                                    [f_tailList_9799
                                                                    fnd_lst_15_9769]
                                                                    [(builtin subtractInteger)
                                                                    fnd_idx_16_9770
                                                                    (con integer 1)]])]))))
                                                                    [(builtin unListData)
                                                                    [f_headList_9798
                                                                    [f_sndPair_9802
                                                                    [(builtin unConstrData)
                                                                    MULTISIG_DATUM_9723]]]]
                                                                    [(builtin subtractInteger)
                                                                    WS_SIGNER_INDEX_9726
                                                                    (con integer 1)]]]
                                                                    (delay
                                                                    [self_6_9725
                                                                    [(builtin addInteger)
                                                                    WS_SIGNER_INDEX_9726
                                                                    (con integer 1)]
                                                                    [(builtin addInteger)
                                                                    WS_SIGNATURE_COUNT_9727
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [self_6_9725
                                                                    [(builtin addInteger)
                                                                    WS_SIGNER_INDEX_9726
                                                                    (con integer 1)]
                                                                    WS_SIGNATURE_COUNT_9727])]))]))))
                                                                    (con integer 1)
                                                                    (con integer 0)])
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_9798
                                                                    v3_md_fields_9720]])
                                                                    [f_tailList_9799
                                                                    v3_md_fields_9720]])]))
                                                                    [f_sndPair_9802
                                                                    v3_md_pair_9717]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_9707]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_9798
                                                                    v3_shape_tail_89_9703]])
                                                                    [f_tailList_9799
                                                                    v3_shape_tail_89_9703]])]))
                                                                    [f_headList_9798
                                                                    v3_si_fields_9701]])
                                                                    [f_tailList_9799
                                                                    v3_si_fields_9701]])]))
                                                                    [f_sndPair_9802
                                                                    v3_si_pair_9698]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_9643]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_9799
                                                                    v3_shape_tail_136_9684]])]))
                                                                    [f_tailList_9799
                                                                    v3_shape_tail_134_9682]])]))
                                                                    [f_tailList_9799
                                                                    v3_shape_tail_132_9680]])]))
                                                                    [f_tailList_9799
                                                                    v3_shape_tail_130_9678]])]))
                                                                    [f_tailList_9799
                                                                    v3_shape_tail_128_9676]])]))
                                                                    [f_tailList_9799
                                                                    v3_shape_tail_126_9674]])]))
                                                                    [f_tailList_9799
                                                                    v3_shape_tail_124_9672]])]))
                                                                    [f_tailList_9799
                                                                    v3_shape_tail_122_9670]])]))
                                                                    [f_tailList_9799
                                                                    v3_shape_tail_120_9668]])]))
                                                                    [f_tailList_9799
                                                                    v3_shape_tail_118_9666]])]))
                                                                    [f_tailList_9799
                                                                    v3_shape_tail_116_9664]])]))
                                                                    [f_tailList_9799
                                                                    v3_shape_tail_114_9662]])]))
                                                                    [f_tailList_9799
                                                                    v3_shape_tail_112_9660]])]))
                                                                    [f_tailList_9799
                                                                    v3_shape_tail_110_9658]])]))
                                                                    [f_tailList_9799
                                                                    v3_txinfo_fields_9656]])]))
                                                                    [f_sndPair_9802
                                                                    v3_txinfo_pair_9653]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    MULTISIG_TRANSACTION_9637]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_9798
                                                                    v3_shape_tail_187_9639]])
                                                                    [f_tailList_9799
                                                                    v3_shape_tail_187_9639]])]))
                                                                [f_headList_9798
                                                                  v3_shape_tail_185_9636]])
                                                             [f_tailList_9799
                                                               v3_shape_tail_185_9636]])]))
                                                    [f_headList_9798
                                                      v3_ctx_fields_9634]])
                                                 [f_tailList_9799
                                                   v3_ctx_fields_9634]])]))
                                        [f_sndPair_9802 v3_ctx_pair_9631]])
                                    (delay (error))]))
                               [(builtin unConstrData) ctx_0]])
                           (delay (error))])))
                    (lam f_9792
                      [(lam x_9793
                         [f_9792 (lam v_9794 [x_9793 x_9793 v_9794])])
                        (lam x_9795
                          [f_9792 (lam v_9796 [x_9795 x_9795 v_9796])])])])
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])