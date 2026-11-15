(program 1.1.0
[(lam f_chooseData_6754
   [(lam factor_6755
      (lam ctx_0
        (case
          [factor_6755 ctx_0]
          (error)
          (case
            [(builtin unConstrData) ctx_0]
            (lam pv11_pair_a_6734
              (lam pv11_pair_b_6735
                (case
                  [(builtin equalsInteger) pv11_pair_a_6734 (con integer 0)]
                  (error)
                  (case
                    pv11_pair_b_6735
                    (lam pv11_list_h_6752
                      (lam pv11_list_t_6753
                        (case
                          pv11_list_t_6753
                          (lam pv11_list_h_6750
                            (lam pv11_list_t_6751
                              [(lam D_REDEEMER_6599
                                 (case
                                   pv11_list_t_6751
                                   (lam pv11_list_h_6748
                                     (lam pv11_list_t_6749
                                       (case
                                         pv11_list_t_6749
                                         (lam pv11_list_h_6746
                                           (lam pv11_list_t_6747 (error)))
                                         (case
                                           [factor_6755 pv11_list_h_6752]
                                           (error)
                                           (case
                                             [(builtin unConstrData)
                                               pv11_list_h_6752]
                                             (lam pv11_pair_a_6732
                                               (lam pv11_pair_b_6733
                                                 (case
                                                   [(builtin equalsInteger)
                                                     pv11_pair_a_6732
                                                     (con integer 0)]
                                                   (error)
                                                   (case
                                                     [(force
                                                        (builtin nullList))
                                                       [(force
                                                          (builtin tailList))
                                                         [(force
                                                            (builtin dropList))
                                                           (con integer 15)
                                                           pv11_pair_b_6733]]]
                                                     (error)
                                                     (case
                                                       [factor_6755
                                                         pv11_list_h_6748]
                                                       (error)
                                                       (case
                                                         [(builtin unConstrData)
                                                           pv11_list_h_6748]
                                                         (lam pv11_pair_a_6730
                                                           (lam pv11_pair_b_6731
                                                             (case
                                                               [(builtin equalsInteger)
                                                                 pv11_pair_a_6730
                                                                 (con integer 1)]
                                                               (error)
                                                               (case
                                                                 pv11_pair_b_6731
                                                                 (lam pv11_list_h_6744
                                                                   (lam pv11_list_t_6745
                                                                    (case
                                                                    pv11_list_t_6745
                                                                    (lam pv11_list_h_6742
                                                                    (lam pv11_list_t_6743
                                                                    (case
                                                                    pv11_list_t_6743
                                                                    (lam pv11_list_h_6740
                                                                    (lam pv11_list_t_6741
                                                                    (error)))
                                                                    (case
                                                                    [factor_6755
                                                                    pv11_list_h_6744]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_6744]
                                                                    (lam pv11_pair_a_6728
                                                                    (lam pv11_pair_b_6729
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_6728
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_73_6664
                                                                    [(lam v3_pay_txid_59_6665
                                                                    [(lam v3_shape_tail_74_6666
                                                                    [(lam v3_pay_idx_60_6667
                                                                    (case
                                                                    v3_shape_tail_74_6666
                                                                    (lam pv11_list_h_6738
                                                                    (lam pv11_list_t_6739
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_6754
                                                                    v3_pay_txid_59_6665
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_6754
                                                                    v3_pay_idx_60_6667
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    [(lam v3_maybe_ignore_unit_41_6701
                                                                    [(lam pat_len_6_6703
                                                                    (case
                                                                    [(builtin equalsByteString)
                                                                    [(lam f_6718
                                                                    [(lam x_6721
                                                                    [f_6718
                                                                    (lam v_6722
                                                                    [x_6721
                                                                    x_6721
                                                                    v_6722])])
                                                                    (lam x_6719
                                                                    [f_6718
                                                                    (lam v_6720
                                                                    [x_6719
                                                                    x_6719
                                                                    v_6720])])])
                                                                    (lam self_1_6704
                                                                    (lam pos_3_6705
                                                                    (lam result_4_6706
                                                                    [(lam remaining_9_6707
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    remaining_9_6707
                                                                    pat_len_6_6703]
                                                                    (case
                                                                    [(builtin equalsByteString)
                                                                    [(builtin sliceByteString)
                                                                    pos_3_6705
                                                                    pat_len_6_6703
                                                                    (con bytestring #41424341424341424341)]
                                                                    (con bytestring #41)]
                                                                    [self_1_6704
                                                                    [(builtin addInteger)
                                                                    pos_3_6705
                                                                    (con integer 1)]
                                                                    [(builtin appendByteString)
                                                                    result_4_6706
                                                                    [(builtin sliceByteString)
                                                                    pos_3_6705
                                                                    (con integer 1)
                                                                    (con bytestring #41424341424341424341)]]]
                                                                    [self_1_6704
                                                                    [(builtin addInteger)
                                                                    pos_3_6705
                                                                    pat_len_6_6703]
                                                                    [(builtin appendByteString)
                                                                    result_4_6706
                                                                    (con bytestring #58)]])
                                                                    [(builtin appendByteString)
                                                                    result_4_6706
                                                                    [(builtin sliceByteString)
                                                                    pos_3_6705
                                                                    remaining_9_6707
                                                                    (con bytestring #41424341424341424341)]]))
                                                                    [(builtin subtractInteger)
                                                                    [(builtin lengthOfByteString)
                                                                    (con bytestring #41424341424341424341)]
                                                                    pos_3_6705]])))
                                                                    (con integer 0)
                                                                    (con bytestring #)]
                                                                    (con bytestring #58424358424358424358)]
                                                                    (error)
                                                                    (con unit ())))
                                                                    [(builtin lengthOfByteString)
                                                                    (con bytestring #41)]])
                                                                    (case
                                                                    [factor_6755
                                                                    pv11_list_h_6742]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_6742]
                                                                    (lam pv11_pair_a_6726
                                                                    (lam pv11_pair_b_6727
                                                                    (case
                                                                    pv11_pair_b_6727
                                                                    (lam pv11_list_h_6736
                                                                    (lam pv11_list_t_6737
                                                                    (case
                                                                    [(force
                                                                    (builtin nullList))
                                                                    pv11_list_t_6737]
                                                                    (error)
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_6726
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (con unit ())))))
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_6726
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))))))]))))
                                                                    [(force
                                                                    (builtin headList))
                                                                    v3_shape_tail_73_6664]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_73_6664]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    pv11_pair_b_6729]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    pv11_pair_b_6729]]))))))))
                                                                    (error))))
                                                                 (error))))))))))))))))
                                   (error)))
                                [(force (builtin headList)) pv11_list_t_6753]]))
                          (error))))
                    (error)))))))))
     (lam ctx_6756
       [f_chooseData_6754
         ctx_6756
         (con bool True)
         (con bool False)
         (con bool False)
         (con bool False)
         (con bool False)])])
  (force (builtin chooseData))])