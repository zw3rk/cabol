(program 1.1.0
[(lam f_ifThenElse_8724
   [(lam f_headList_8725
      [(lam f_tailList_8726
         [(lam f_nullList_8727
            [(lam f_fstPair_8728
               [(lam f_sndPair_8729
                  (lam ctx_0
                    (force
                      [f_ifThenElse_8724
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_8578 (con integer 0))
                            (lam choose_data_case_8577 (con integer 1))
                            (lam choose_data_case_8576 (con integer 2))
                            (lam choose_data_case_8575 (con integer 3))
                            (lam choose_data_case_8574 (con integer 4))
                            (lam choose_data_case_8573 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_8581
                             (force
                               [f_ifThenElse_8724
                                 [(builtin equalsInteger)
                                   [f_fstPair_8728 v3_ctx_pair_8581]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_8584
                                      (force
                                        [f_ifThenElse_8724
                                          [f_nullList_8727 v3_ctx_fields_8584]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_197_8586
                                               [(lam D_TRANSACTION_8587
                                                  (force
                                                    [f_ifThenElse_8724
                                                      [f_nullList_8727
                                                        v3_shape_tail_197_8586]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_199_8589
                                                           [(lam D_REDEEMER_8590
                                                              (force
                                                                [f_ifThenElse_8724
                                                                  [f_nullList_8727
                                                                    v3_shape_tail_199_8589]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_201_8592
                                                                    [(lam SCRIPT_INFO_8593
                                                                    (force
                                                                    [f_ifThenElse_8724
                                                                    [f_nullList_8727
                                                                    v3_shape_tail_201_8592]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_8724
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    D_TRANSACTION_8587
                                                                    (lam choose_data_case_8600
                                                                    (con integer 0))
                                                                    (lam choose_data_case_8599
                                                                    (con integer 1))
                                                                    (lam choose_data_case_8598
                                                                    (con integer 2))
                                                                    (lam choose_data_case_8597
                                                                    (con integer 3))
                                                                    (lam choose_data_case_8596
                                                                    (con integer 4))
                                                                    (lam choose_data_case_8595
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_8603
                                                                    (force
                                                                    [f_ifThenElse_8724
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_8728
                                                                    v3_txinfo_pair_8603]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_8606
                                                                    (force
                                                                    [f_ifThenElse_8724
                                                                    [f_nullList_8727
                                                                    v3_txinfo_fields_8606]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_122_8608
                                                                    (force
                                                                    [f_ifThenElse_8724
                                                                    [f_nullList_8727
                                                                    v3_shape_tail_122_8608]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_124_8610
                                                                    (force
                                                                    [f_ifThenElse_8724
                                                                    [f_nullList_8727
                                                                    v3_shape_tail_124_8610]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_126_8612
                                                                    (force
                                                                    [f_ifThenElse_8724
                                                                    [f_nullList_8727
                                                                    v3_shape_tail_126_8612]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_128_8614
                                                                    (force
                                                                    [f_ifThenElse_8724
                                                                    [f_nullList_8727
                                                                    v3_shape_tail_128_8614]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_130_8616
                                                                    (force
                                                                    [f_ifThenElse_8724
                                                                    [f_nullList_8727
                                                                    v3_shape_tail_130_8616]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_132_8618
                                                                    (force
                                                                    [f_ifThenElse_8724
                                                                    [f_nullList_8727
                                                                    v3_shape_tail_132_8618]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_134_8620
                                                                    (force
                                                                    [f_ifThenElse_8724
                                                                    [f_nullList_8727
                                                                    v3_shape_tail_134_8620]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_136_8622
                                                                    (force
                                                                    [f_ifThenElse_8724
                                                                    [f_nullList_8727
                                                                    v3_shape_tail_136_8622]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_138_8624
                                                                    (force
                                                                    [f_ifThenElse_8724
                                                                    [f_nullList_8727
                                                                    v3_shape_tail_138_8624]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_140_8626
                                                                    (force
                                                                    [f_ifThenElse_8724
                                                                    [f_nullList_8727
                                                                    v3_shape_tail_140_8626]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_142_8628
                                                                    (force
                                                                    [f_ifThenElse_8724
                                                                    [f_nullList_8727
                                                                    v3_shape_tail_142_8628]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_144_8630
                                                                    (force
                                                                    [f_ifThenElse_8724
                                                                    [f_nullList_8727
                                                                    v3_shape_tail_144_8630]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_146_8632
                                                                    (force
                                                                    [f_ifThenElse_8724
                                                                    [f_nullList_8727
                                                                    v3_shape_tail_146_8632]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_148_8634
                                                                    (force
                                                                    [f_ifThenElse_8724
                                                                    [f_nullList_8727
                                                                    v3_shape_tail_148_8634]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_150_8636
                                                                    (force
                                                                    [f_ifThenElse_8724
                                                                    [f_nullList_8727
                                                                    v3_shape_tail_150_8636]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_8724
                                                                    [f_nullList_8727
                                                                    [f_tailList_8726
                                                                    v3_shape_tail_150_8636]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_8724
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_8593
                                                                    (lam choose_data_case_8645
                                                                    (con integer 0))
                                                                    (lam choose_data_case_8644
                                                                    (con integer 1))
                                                                    (lam choose_data_case_8643
                                                                    (con integer 2))
                                                                    (lam choose_data_case_8642
                                                                    (con integer 3))
                                                                    (lam choose_data_case_8641
                                                                    (con integer 4))
                                                                    (lam choose_data_case_8640
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_8648
                                                                    (force
                                                                    [f_ifThenElse_8724
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_8728
                                                                    v3_si_pair_8648]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_8651
                                                                    (force
                                                                    [f_ifThenElse_8724
                                                                    [f_nullList_8727
                                                                    v3_si_fields_8651]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_101_8653
                                                                    [(lam CURRENT_SPENDING_UTXO_8654
                                                                    (force
                                                                    [f_ifThenElse_8724
                                                                    [f_nullList_8727
                                                                    v3_shape_tail_101_8653]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_103_8656
                                                                    [(lam v3_maybeDatum_8657
                                                                    (force
                                                                    [f_ifThenElse_8724
                                                                    [f_nullList_8727
                                                                    v3_shape_tail_103_8656]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_8724
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_8657
                                                                    (lam choose_data_case_8664
                                                                    (con integer 0))
                                                                    (lam choose_data_case_8663
                                                                    (con integer 1))
                                                                    (lam choose_data_case_8662
                                                                    (con integer 2))
                                                                    (lam choose_data_case_8661
                                                                    (con integer 3))
                                                                    (lam choose_data_case_8660
                                                                    (con integer 4))
                                                                    (lam choose_data_case_8659
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_8667
                                                                    (force
                                                                    [f_ifThenElse_8724
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_8728
                                                                    v3_md_pair_8667]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_8670
                                                                    (force
                                                                    [f_ifThenElse_8724
                                                                    [f_nullList_8727
                                                                    v3_md_fields_8670]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_85_8672
                                                                    [(lam D_DATUM_8673
                                                                    (force
                                                                    [f_ifThenElse_8724
                                                                    [f_nullList_8727
                                                                    v3_shape_tail_85_8672]
                                                                    (delay
                                                                    [(lam f_8718
                                                                    [(lam x_8721
                                                                    [f_8718
                                                                    (lam v_8722
                                                                    [x_8721
                                                                    x_8721
                                                                    v_8722])])
                                                                    (lam x_8719
                                                                    [f_8718
                                                                    (lam v_8720
                                                                    [x_8719
                                                                    x_8719
                                                                    v_8720])])])
                                                                    (lam ri_self_10_8678
                                                                    (lam ri_lst_11_8679
                                                                    (force
                                                                    [f_ifThenElse_8724
                                                                    [f_nullList_8727
                                                                    ri_lst_11_8679]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam ri_to_flds_19_8687
                                                                    [(lam ri_cred_pair_23_8692
                                                                    (force
                                                                    [f_ifThenElse_8724
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_8728
                                                                    ri_cred_pair_23_8692]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_8724
                                                                    [(builtin equalsByteString)
                                                                    [(builtin unBData)
                                                                    [f_headList_8725
                                                                    [f_sndPair_8729
                                                                    ri_cred_pair_23_8692]]]
                                                                    (con bytestring #abababababababababababababababababababababababababababab)]
                                                                    (delay
                                                                    [(lam ri_dpair_35_8704
                                                                    (force
                                                                    [f_ifThenElse_8724
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_8728
                                                                    ri_dpair_35_8704]
                                                                    (con integer 2)]
                                                                    (delay
                                                                    [(lam PRICE_FEED_8708
                                                                    (force
                                                                    [f_ifThenElse_8724
                                                                    [(builtin equalsData)
                                                                    [f_headList_8725
                                                                    [f_sndPair_8729
                                                                    [(builtin unConstrData)
                                                                    PRICE_FEED_8708]]]
                                                                    [(builtin iData)
                                                                    (con integer 1)]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_8724
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    [(builtin unIData)
                                                                    [f_headList_8725
                                                                    [f_tailList_8726
                                                                    [f_sndPair_8729
                                                                    [(builtin unConstrData)
                                                                    PRICE_FEED_8708]]]]]]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    [ri_self_10_8678
                                                                    [f_tailList_8726
                                                                    ri_lst_11_8679]])]))
                                                                    [f_headList_8725
                                                                    [f_sndPair_8729
                                                                    ri_dpair_35_8704]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    [f_headList_8725
                                                                    [f_tailList_8726
                                                                    [f_tailList_8726
                                                                    ri_to_flds_19_8687]]]]])
                                                                    (delay
                                                                    [ri_self_10_8678
                                                                    [f_tailList_8726
                                                                    ri_lst_11_8679]])]))
                                                                    (delay
                                                                    [ri_self_10_8678
                                                                    [f_tailList_8726
                                                                    ri_lst_11_8679]])]))
                                                                    [(builtin unConstrData)
                                                                    [f_headList_8725
                                                                    [f_sndPair_8729
                                                                    [(builtin unConstrData)
                                                                    [f_headList_8725
                                                                    ri_to_flds_19_8687]]]]]])
                                                                    [f_sndPair_8729
                                                                    [(builtin unConstrData)
                                                                    [f_headList_8725
                                                                    [f_tailList_8726
                                                                    [f_sndPair_8729
                                                                    [(builtin unConstrData)
                                                                    [f_headList_8725
                                                                    ri_lst_11_8679]]]]]]]])])))
                                                                    [(builtin unListData)
                                                                    [f_headList_8725
                                                                    [f_tailList_8726
                                                                    v3_txinfo_fields_8606]]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_8725
                                                                    v3_md_fields_8670]])
                                                                    [f_tailList_8726
                                                                    v3_md_fields_8670]])]))
                                                                    [f_sndPair_8729
                                                                    v3_md_pair_8667]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_8657]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_8725
                                                                    v3_shape_tail_101_8653]])
                                                                    [f_tailList_8726
                                                                    v3_shape_tail_101_8653]])]))
                                                                    [f_headList_8725
                                                                    v3_si_fields_8651]])
                                                                    [f_tailList_8726
                                                                    v3_si_fields_8651]])]))
                                                                    [f_sndPair_8729
                                                                    v3_si_pair_8648]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_8593]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_8726
                                                                    v3_shape_tail_148_8634]])]))
                                                                    [f_tailList_8726
                                                                    v3_shape_tail_146_8632]])]))
                                                                    [f_tailList_8726
                                                                    v3_shape_tail_144_8630]])]))
                                                                    [f_tailList_8726
                                                                    v3_shape_tail_142_8628]])]))
                                                                    [f_tailList_8726
                                                                    v3_shape_tail_140_8626]])]))
                                                                    [f_tailList_8726
                                                                    v3_shape_tail_138_8624]])]))
                                                                    [f_tailList_8726
                                                                    v3_shape_tail_136_8622]])]))
                                                                    [f_tailList_8726
                                                                    v3_shape_tail_134_8620]])]))
                                                                    [f_tailList_8726
                                                                    v3_shape_tail_132_8618]])]))
                                                                    [f_tailList_8726
                                                                    v3_shape_tail_130_8616]])]))
                                                                    [f_tailList_8726
                                                                    v3_shape_tail_128_8614]])]))
                                                                    [f_tailList_8726
                                                                    v3_shape_tail_126_8612]])]))
                                                                    [f_tailList_8726
                                                                    v3_shape_tail_124_8610]])]))
                                                                    [f_tailList_8726
                                                                    v3_shape_tail_122_8608]])]))
                                                                    [f_tailList_8726
                                                                    v3_txinfo_fields_8606]])]))
                                                                    [f_sndPair_8729
                                                                    v3_txinfo_pair_8603]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    D_TRANSACTION_8587]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_8725
                                                                    v3_shape_tail_199_8589]])
                                                                    [f_tailList_8726
                                                                    v3_shape_tail_199_8589]])]))
                                                             [f_headList_8725
                                                               v3_shape_tail_197_8586]])
                                                          [f_tailList_8726
                                                            v3_shape_tail_197_8586]])]))
                                                 [f_headList_8725
                                                   v3_ctx_fields_8584]])
                                              [f_tailList_8726
                                                v3_ctx_fields_8584]])]))
                                     [f_sndPair_8729 v3_ctx_pair_8581]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])