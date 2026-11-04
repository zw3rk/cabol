(program 1.1.0
[(lam f_headList_20772
   [(lam f_tailList_20773
      [(lam f_chooseData_20774
         [(lam f_sndPair_20775
            [(lam factor_20776
               [(lam Z_20716
                  (lam ctx_0
                    (case
                      [factor_20776 ctx_0]
                      (error)
                      (case
                        [(builtin unConstrData) ctx_0]
                        (lam pv11_pair_a_20730
                          (lam pv11_pair_b_20731
                            (case
                              [(builtin equalsInteger)
                                pv11_pair_a_20730
                                (con integer 0)]
                              (error)
                              (case
                                pv11_pair_b_20731
                                (lam pv11_list_h_20770
                                  (lam pv11_list_t_20771
                                    (case
                                      pv11_list_t_20771
                                      (lam pv11_list_h_20768
                                        (lam pv11_list_t_20769
                                          (case
                                            pv11_list_t_20769
                                            (lam pv11_list_h_20766
                                              (lam pv11_list_t_20767
                                                (case
                                                  pv11_list_t_20767
                                                  (lam pv11_list_h_20764
                                                    (lam pv11_list_t_20765
                                                      (error)))
                                                  (case
                                                    [factor_20776
                                                      pv11_list_h_20770]
                                                    (error)
                                                    (case
                                                      [(builtin unConstrData)
                                                        pv11_list_h_20770]
                                                      (lam pv11_pair_a_20728
                                                        (lam pv11_pair_b_20729
                                                          (case
                                                            [(builtin equalsInteger)
                                                              pv11_pair_a_20728
                                                              (con integer 0)]
                                                            (error)
                                                            (case
                                                              [(force
                                                                 (builtin nullList))
                                                                [f_tailList_20773
                                                                  [(force
                                                                    (builtin dropList))
                                                                    (con integer 15)
                                                                    pv11_pair_b_20729]]]
                                                              (error)
                                                              (case
                                                                [factor_20776
                                                                  pv11_list_h_20766]
                                                                (error)
                                                                (case
                                                                  [(builtin unConstrData)
                                                                    pv11_list_h_20766]
                                                                  (lam pv11_pair_a_20726
                                                                    (lam pv11_pair_b_20727
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_20726
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_20727
                                                                    (lam pv11_list_h_20762
                                                                    (lam pv11_list_t_20763
                                                                    (case
                                                                    pv11_list_t_20763
                                                                    (lam pv11_list_h_20760
                                                                    (lam pv11_list_t_20761
                                                                    (case
                                                                    pv11_list_t_20761
                                                                    (lam pv11_list_h_20758
                                                                    (lam pv11_list_t_20759
                                                                    (error)))
                                                                    (case
                                                                    [factor_20776
                                                                    pv11_list_h_20762]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_20762]
                                                                    (lam pv11_pair_a_20724
                                                                    (lam pv11_pair_b_20725
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_20724
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_295_20508
                                                                    [(lam v3_pay_txid_281_20509
                                                                    [(lam v3_shape_tail_296_20510
                                                                    [(lam v3_pay_idx_282_20511
                                                                    (case
                                                                    v3_shape_tail_296_20510
                                                                    (lam pv11_list_h_20756
                                                                    (lam pv11_list_t_20757
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_20774
                                                                    v3_pay_txid_281_20509
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_20774
                                                                    v3_pay_idx_282_20511
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    (case
                                                                    [factor_20776
                                                                    pv11_list_h_20760]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_20760]
                                                                    (lam pv11_pair_a_20722
                                                                    (lam pv11_pair_b_20723
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_20722
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_20723
                                                                    (lam pv11_list_h_20754
                                                                    (lam pv11_list_t_20755
                                                                    (case
                                                                    pv11_list_t_20755
                                                                    (lam pv11_list_h_20752
                                                                    (lam pv11_list_t_20753
                                                                    (error)))
                                                                    [Z_20716
                                                                    (lam self_229_20545
                                                                    (lam WS_SIGNER_IDX_20546
                                                                    (lam WS_AUTH_COUNT_20547
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 5)
                                                                    WS_SIGNER_IDX_20546]
                                                                    (case
                                                                    [(builtin equalsByteString)
                                                                    [(builtin unBData)
                                                                    [Z_20716
                                                                    (lam self_245_20553
                                                                    (lam fnd_lst_246_20554
                                                                    (lam fnd_idx_247_20555
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    fnd_idx_247_20555
                                                                    (con integer 0)]
                                                                    [self_245_20553
                                                                    [f_tailList_20773
                                                                    fnd_lst_246_20554]
                                                                    [(builtin subtractInteger)
                                                                    fnd_idx_247_20555
                                                                    (con integer 1)]]
                                                                    [f_headList_20772
                                                                    fnd_lst_246_20554]))))
                                                                    [(builtin unListData)
                                                                    [f_headList_20772
                                                                    [f_sndPair_20775
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_20754]]]]
                                                                    [(builtin subtractInteger)
                                                                    WS_SIGNER_IDX_20546
                                                                    (con integer 1)]]]
                                                                    [(builtin unBData)
                                                                    [f_headList_20772
                                                                    [f_tailList_20773
                                                                    [f_tailList_20773
                                                                    [f_sndPair_20775
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_20768]]]]]]]
                                                                    [self_229_20545
                                                                    [(builtin addInteger)
                                                                    WS_SIGNER_IDX_20546
                                                                    (con integer 1)]
                                                                    WS_AUTH_COUNT_20547]
                                                                    [self_229_20545
                                                                    [(builtin addInteger)
                                                                    WS_SIGNER_IDX_20546
                                                                    (con integer 1)]
                                                                    [(builtin addInteger)
                                                                    WS_AUTH_COUNT_20547
                                                                    (con integer 1)]])
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    WS_AUTH_COUNT_20547
                                                                    (con integer 1)]
                                                                    [(lam link_fields_cached_treasury_redeemer_5_20575
                                                                    [(lam sig_expected_18_20579
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    (case
                                                                    [(builtin unListData)
                                                                    [f_headList_20772
                                                                    [f_tailList_20773
                                                                    [(force
                                                                    (builtin dropList))
                                                                    (con integer 7)
                                                                    pv11_pair_b_20729]]]]
                                                                    (lam pv11_list_h_20750
                                                                    (lam pv11_list_t_20751
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    sig_expected_18_20579
                                                                    pv11_list_h_20750]
                                                                    (case
                                                                    pv11_list_t_20751
                                                                    (lam pv11_list_h_20748
                                                                    (lam pv11_list_t_20749
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    sig_expected_18_20579
                                                                    pv11_list_h_20748]
                                                                    (case
                                                                    pv11_list_t_20749
                                                                    (lam pv11_list_h_20746
                                                                    (lam pv11_list_t_20747
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    sig_expected_18_20579
                                                                    pv11_list_h_20746]
                                                                    (case
                                                                    pv11_list_t_20747
                                                                    (lam pv11_list_h_20744
                                                                    (lam pv11_list_t_20745
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    sig_expected_18_20579
                                                                    pv11_list_h_20744]
                                                                    (case
                                                                    pv11_list_t_20745
                                                                    (lam pv11_list_h_20742
                                                                    (lam pv11_list_t_20743
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    sig_expected_18_20579
                                                                    pv11_list_h_20742]
                                                                    (case
                                                                    pv11_list_t_20743
                                                                    (lam pv11_list_h_20740
                                                                    (lam pv11_list_t_20741
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    sig_expected_18_20579
                                                                    pv11_list_h_20740]
                                                                    (case
                                                                    pv11_list_t_20741
                                                                    (lam pv11_list_h_20738
                                                                    (lam pv11_list_t_20739
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    sig_expected_18_20579
                                                                    pv11_list_h_20738]
                                                                    (case
                                                                    pv11_list_t_20739
                                                                    (lam pv11_list_h_20736
                                                                    (lam pv11_list_t_20737
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    sig_expected_18_20579
                                                                    pv11_list_h_20736]
                                                                    (case
                                                                    pv11_list_t_20737
                                                                    (lam pv11_list_h_20734
                                                                    (lam pv11_list_t_20735
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    sig_expected_18_20579
                                                                    pv11_list_h_20734]
                                                                    (case
                                                                    pv11_list_t_20735
                                                                    (lam pv11_list_h_20732
                                                                    (lam pv11_list_t_20733
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    sig_expected_18_20579
                                                                    pv11_list_h_20732]
                                                                    (con bool False)
                                                                    (con bool True))))
                                                                    (con bool False))
                                                                    (con bool True))))
                                                                    (con bool False))
                                                                    (con bool True))))
                                                                    (con bool False))
                                                                    (con bool True))))
                                                                    (con bool False))
                                                                    (con bool True))))
                                                                    (con bool False))
                                                                    (con bool True))))
                                                                    (con bool False))
                                                                    (con bool True))))
                                                                    (con bool False))
                                                                    (con bool True))))
                                                                    (con bool False))
                                                                    (con bool True))))
                                                                    (con bool False))
                                                                    (con bool True))))
                                                                    (con bool False))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_20772
                                                                    link_fields_cached_treasury_redeemer_5_20575]]
                                                                    (con integer 0)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_20772
                                                                    link_fields_cached_treasury_redeemer_5_20575]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    [(lam ignore_221_20687
                                                                    (con unit ()))
                                                                    [Z_20716
                                                                    (lam self_120_20630
                                                                    (lam WS_SIGNER_IDX_20631
                                                                    (lam WS_APPROVAL_COUNT_20632
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 5)
                                                                    WS_SIGNER_IDX_20631]
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [Z_20716
                                                                    (lam self_144_20648
                                                                    (lam lst_146_20649
                                                                    (lam item_147_20650
                                                                    (case
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lst_146_20649]
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_headList_20772
                                                                    lst_146_20649]
                                                                    item_147_20650]
                                                                    [self_144_20648
                                                                    [f_tailList_20773
                                                                    lst_146_20649]
                                                                    item_147_20650]
                                                                    (con bool True))
                                                                    (con bool False)))))
                                                                    [(builtin unListData)
                                                                    [f_headList_20772
                                                                    [f_tailList_20773
                                                                    [(force
                                                                    (builtin dropList))
                                                                    (con integer 7)
                                                                    pv11_pair_b_20729]]]]
                                                                    [Z_20716
                                                                    (lam self_128_20662
                                                                    (lam fnd_lst_129_20663
                                                                    (lam fnd_idx_130_20664
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    fnd_idx_130_20664
                                                                    (con integer 0)]
                                                                    [self_128_20662
                                                                    [f_tailList_20773
                                                                    fnd_lst_129_20663]
                                                                    [(builtin subtractInteger)
                                                                    fnd_idx_130_20664
                                                                    (con integer 1)]]
                                                                    [f_headList_20772
                                                                    fnd_lst_129_20663]))))
                                                                    [(builtin unListData)
                                                                    [f_headList_20772
                                                                    [f_sndPair_20775
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_20754]]]]
                                                                    [(builtin subtractInteger)
                                                                    WS_SIGNER_IDX_20631
                                                                    (con integer 1)]]]
                                                                    (delay
                                                                    [self_120_20630
                                                                    [(builtin addInteger)
                                                                    WS_SIGNER_IDX_20631
                                                                    (con integer 1)]
                                                                    [(builtin addInteger)
                                                                    WS_APPROVAL_COUNT_20632
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [self_120_20630
                                                                    [(builtin addInteger)
                                                                    WS_SIGNER_IDX_20631
                                                                    (con integer 1)]
                                                                    WS_APPROVAL_COUNT_20632])])
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    WS_APPROVAL_COUNT_20632
                                                                    [(builtin unIData)
                                                                    [f_headList_20772
                                                                    [f_tailList_20773
                                                                    [f_tailList_20773
                                                                    [f_sndPair_20775
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_20754]]]]]]]
                                                                    (con unit ())
                                                                    (error))))))
                                                                    (con integer 1)
                                                                    (con integer 0)]])
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_20772
                                                                    [f_tailList_20773
                                                                    link_fields_cached_treasury_redeemer_5_20575]]]
                                                                    (con integer 1)]
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_20772
                                                                    [f_tailList_20773
                                                                    [f_sndPair_20775
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_20754]]]]]
                                                                    [(builtin unIData)
                                                                    [f_headList_20772
                                                                    [f_tailList_20773
                                                                    link_fields_cached_treasury_redeemer_5_20575]]]]
                                                                    (con unit ())
                                                                    (error))
                                                                    (error))))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_20772
                                                                    [f_tailList_20773
                                                                    [f_tailList_20773
                                                                    link_fields_cached_treasury_redeemer_5_20575]]]])
                                                                    [f_sndPair_20775
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_20768]]]
                                                                    (error))))))
                                                                    (con integer 1)
                                                                    (con integer 0)])))
                                                                    (error)))))))))))
                                                                    [f_headList_20772
                                                                    v3_shape_tail_295_20508]])
                                                                    [f_tailList_20773
                                                                    v3_shape_tail_295_20508]])
                                                                    [f_headList_20772
                                                                    pv11_pair_b_20725]])
                                                                    [f_tailList_20773
                                                                    pv11_pair_b_20725]]))))))))
                                                                    (error))))
                                                                    (error))))))))))))))))
                                            (error))))
                                      (error))))
                                (error)))))))))
                 (lam f_20717
                   [(lam x_20718
                      [f_20717 (lam v_20719 [x_20718 x_20718 v_20719])])
                     (lam x_20720
                       [f_20717 (lam v_20721 [x_20720 x_20720 v_20721])])])])
              (lam ctx_20777
                [f_chooseData_20774
                  ctx_20777
                  (con bool True)
                  (con bool False)
                  (con bool False)
                  (con bool False)
                  (con bool False)])])
           (force (force (builtin sndPair)))])
        (force (builtin chooseData))])
     (force (builtin tailList))])
  (force (builtin headList))])