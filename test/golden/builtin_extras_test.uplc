(program 1.1.0
[(lam f_chooseData_5616
   [(lam factor_5617
      (lam ctx_0
        (case
          [factor_5617 ctx_0]
          (error)
          (case
            [(builtin unConstrData) ctx_0]
            (lam pv11_pair_a_5594
              (lam pv11_pair_b_5595
                (case
                  [(builtin equalsInteger) pv11_pair_a_5594 (con integer 0)]
                  (error)
                  (case
                    pv11_pair_b_5595
                    (lam pv11_list_h_5614
                      (lam pv11_list_t_5615
                        (case
                          pv11_list_t_5615
                          (lam pv11_list_h_5612
                            (lam pv11_list_t_5613
                              [(lam D_REDEEMER_5476
                                 (case
                                   pv11_list_t_5613
                                   (lam pv11_list_h_5610
                                     (lam pv11_list_t_5611
                                       (case
                                         pv11_list_t_5611
                                         (lam pv11_list_h_5608
                                           (lam pv11_list_t_5609 (error)))
                                         (case
                                           [factor_5617 pv11_list_h_5614]
                                           (error)
                                           (case
                                             [(builtin unConstrData)
                                               pv11_list_h_5614]
                                             (lam pv11_pair_a_5592
                                               (lam pv11_pair_b_5593
                                                 (case
                                                   [(builtin equalsInteger)
                                                     pv11_pair_a_5592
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
                                                           pv11_pair_b_5593]]]
                                                     (error)
                                                     (case
                                                       [factor_5617
                                                         pv11_list_h_5610]
                                                       (error)
                                                       (case
                                                         [(builtin unConstrData)
                                                           pv11_list_h_5610]
                                                         (lam pv11_pair_a_5590
                                                           (lam pv11_pair_b_5591
                                                             (case
                                                               [(builtin equalsInteger)
                                                                 pv11_pair_a_5590
                                                                 (con integer 1)]
                                                               (error)
                                                               (case
                                                                 pv11_pair_b_5591
                                                                 (lam pv11_list_h_5606
                                                                   (lam pv11_list_t_5607
                                                                    (case
                                                                    pv11_list_t_5607
                                                                    (lam pv11_list_h_5604
                                                                    (lam pv11_list_t_5605
                                                                    (case
                                                                    pv11_list_t_5605
                                                                    (lam pv11_list_h_5602
                                                                    (lam pv11_list_t_5603
                                                                    (error)))
                                                                    (case
                                                                    [factor_5617
                                                                    pv11_list_h_5606]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_5606]
                                                                    (lam pv11_pair_a_5588
                                                                    (lam pv11_pair_b_5589
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_5588
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_58_5541
                                                                    [(lam v3_pay_txid_44_5542
                                                                    [(lam v3_shape_tail_59_5543
                                                                    [(lam v3_pay_idx_45_5544
                                                                    (case
                                                                    v3_shape_tail_59_5543
                                                                    (lam pv11_list_h_5600
                                                                    (lam pv11_list_t_5601
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_5616
                                                                    v3_pay_txid_44_5542
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_5616
                                                                    v3_pay_idx_45_5544
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    (case
                                                                    [factor_5617
                                                                    pv11_list_h_5604]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_5604]
                                                                    (lam pv11_pair_a_5586
                                                                    (lam pv11_pair_b_5587
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_5586
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_5587
                                                                    (lam pv11_list_h_5598
                                                                    (lam pv11_list_t_5599
                                                                    [(lam D_DATUM_5576
                                                                    (case
                                                                    pv11_list_t_5599
                                                                    (lam pv11_list_h_5596
                                                                    (lam pv11_list_t_5597
                                                                    (error)))
                                                                    (case
                                                                    [(builtin equalsByteString)
                                                                    [(builtin consByteString)
                                                                    (con integer 65)
                                                                    (con bytestring #424344)]
                                                                    (con bytestring #41424344)]
                                                                    (error)
                                                                    (case
                                                                    [(builtin equalsByteString)
                                                                    [(builtin xorByteString)
                                                                    (con bool False)
                                                                    [(builtin xorByteString)
                                                                    (con bool False)
                                                                    (con bytestring #4142)
                                                                    (con bytestring #4344)]
                                                                    (con bytestring #4344)]
                                                                    (con bytestring #4142)]
                                                                    (error)
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [(builtin byteStringToInteger)
                                                                    (con bool True)
                                                                    [(builtin integerToByteString)
                                                                    (con bool True)
                                                                    (con integer 4)
                                                                    (con integer 12345)]]
                                                                    (con integer 12345)]
                                                                    (error)
                                                                    (con unit ()))))))
                                                                    [(force
                                                                    (builtin headList))
                                                                    pv11_pair_b_5587]]))
                                                                    (error)))))))))))
                                                                    [(force
                                                                    (builtin headList))
                                                                    v3_shape_tail_58_5541]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_58_5541]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    pv11_pair_b_5589]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    pv11_pair_b_5589]]))))))))
                                                                    (error))))
                                                                 (error))))))))))))))))
                                   (error)))
                                [(force (builtin headList)) pv11_list_t_5615]]))
                          (error))))
                    (error)))))))))
     (lam ctx_5618
       [f_chooseData_5616
         ctx_5618
         (con bool True)
         (con bool False)
         (con bool False)
         (con bool False)
         (con bool False)])])
  (force (builtin chooseData))])