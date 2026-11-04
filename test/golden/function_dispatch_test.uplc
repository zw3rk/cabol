(program 1.1.0
[(lam f_chooseData_5601
   [(lam factor_5604
      [(lam factor_5602
         (lam ctx_0
           (case
             [factor_5602 ctx_0]
             (error)
             (case
               [(builtin unConstrData) ctx_0]
               (lam pv11_pair_a_5579
                 (lam pv11_pair_b_5580
                   (case
                     [(builtin equalsInteger) pv11_pair_a_5579 (con integer 0)]
                     (error)
                     (case
                       pv11_pair_b_5580
                       (lam pv11_list_h_5599
                         (lam pv11_list_t_5600
                           (case
                             pv11_list_t_5600
                             (lam pv11_list_h_5597
                               (lam pv11_list_t_5598
                                 [(lam D_REDEEMER_5461
                                    (case
                                      pv11_list_t_5598
                                      (lam pv11_list_h_5595
                                        (lam pv11_list_t_5596
                                          (case
                                            pv11_list_t_5596
                                            (lam pv11_list_h_5593
                                              (lam pv11_list_t_5594 (error)))
                                            (case
                                              [factor_5602 pv11_list_h_5599]
                                              (error)
                                              (case
                                                [(builtin unConstrData)
                                                  pv11_list_h_5599]
                                                (lam pv11_pair_a_5577
                                                  (lam pv11_pair_b_5578
                                                    (case
                                                      [(builtin equalsInteger)
                                                        pv11_pair_a_5577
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
                                                              pv11_pair_b_5578]]]
                                                        (error)
                                                        (case
                                                          [factor_5602
                                                            pv11_list_h_5595]
                                                          (error)
                                                          (case
                                                            [(builtin unConstrData)
                                                              pv11_list_h_5595]
                                                            (lam pv11_pair_a_5575
                                                              (lam pv11_pair_b_5576
                                                                (case
                                                                  [(builtin equalsInteger)
                                                                    pv11_pair_a_5575
                                                                    (con integer 1)]
                                                                  (error)
                                                                  (case
                                                                    pv11_pair_b_5576
                                                                    (lam pv11_list_h_5591
                                                                    (lam pv11_list_t_5592
                                                                    (case
                                                                    pv11_list_t_5592
                                                                    (lam pv11_list_h_5589
                                                                    (lam pv11_list_t_5590
                                                                    (case
                                                                    pv11_list_t_5590
                                                                    (lam pv11_list_h_5587
                                                                    (lam pv11_list_t_5588
                                                                    (error)))
                                                                    (case
                                                                    [factor_5602
                                                                    pv11_list_h_5591]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_5591]
                                                                    (lam pv11_pair_a_5573
                                                                    (lam pv11_pair_b_5574
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_5573
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_46_5526
                                                                    [(lam v3_pay_txid_32_5527
                                                                    [(lam v3_shape_tail_47_5528
                                                                    [(lam v3_pay_idx_33_5529
                                                                    (case
                                                                    v3_shape_tail_47_5528
                                                                    (lam pv11_list_h_5585
                                                                    (lam pv11_list_t_5586
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_5601
                                                                    v3_pay_txid_32_5527
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_5601
                                                                    v3_pay_idx_33_5529
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    (case
                                                                    [factor_5602
                                                                    pv11_list_h_5589]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_5589]
                                                                    (lam pv11_pair_a_5571
                                                                    (lam pv11_pair_b_5572
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_5571
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_5572
                                                                    (lam pv11_list_h_5583
                                                                    (lam pv11_list_t_5584
                                                                    [(lam D_DATUM_5561
                                                                    (case
                                                                    pv11_list_t_5584
                                                                    (lam pv11_list_h_5581
                                                                    (lam pv11_list_t_5582
                                                                    (error)))
                                                                    (case
                                                                    [(builtin equalsByteString)
                                                                    [factor_5604
                                                                    (con unit ())]
                                                                    [factor_5604
                                                                    (con unit ())]]
                                                                    (error)
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [(builtin lengthOfByteString)
                                                                    (con bytestring #68656c6c6f)]
                                                                    (con integer 5)]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))))
                                                                    [(force
                                                                    (builtin headList))
                                                                    pv11_pair_b_5572]]))
                                                                    (error)))))))))))
                                                                    [(force
                                                                    (builtin headList))
                                                                    v3_shape_tail_46_5526]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_46_5526]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    pv11_pair_b_5574]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    pv11_pair_b_5574]]))))))))
                                                                    (error))))
                                                                    (error))))))))))))))))
                                      (error)))
                                   [(force (builtin headList))
                                     pv11_list_t_5600]]))
                             (error))))
                       (error)))))))))
        (lam ctx_5603
          [f_chooseData_5601
            ctx_5603
            (con bool True)
            (con bool False)
            (con bool False)
            (con bool False)
            (con bool False)])])
     (lam factor_arg_5605 [(builtin sha2_256) (con bytestring #68656c6c6f)])])
  (force (builtin chooseData))])