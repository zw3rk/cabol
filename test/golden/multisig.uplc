(program 1.1.0
[(lam f_headList_9631
   [(lam f_tailList_9632
      [(lam f_chooseData_9633
         [(lam factor_9634
            [(lam Z_9595
               (lam ctx_0
                 (case
                   [factor_9634 ctx_0]
                   (error)
                   (case
                     [(builtin unConstrData) ctx_0]
                     (lam pv11_pair_a_9609
                       (lam pv11_pair_b_9610
                         (case
                           [(builtin equalsInteger)
                             pv11_pair_a_9609
                             (con integer 0)]
                           (error)
                           (case
                             pv11_pair_b_9610
                             (lam pv11_list_h_9629
                               (lam pv11_list_t_9630
                                 (case
                                   pv11_list_t_9630
                                   (lam pv11_list_h_9627
                                     (lam pv11_list_t_9628
                                       [(lam MULTISIG_REDEEMER_9438
                                          (case
                                            pv11_list_t_9628
                                            (lam pv11_list_h_9625
                                              (lam pv11_list_t_9626
                                                (case
                                                  pv11_list_t_9626
                                                  (lam pv11_list_h_9623
                                                    (lam pv11_list_t_9624
                                                      (error)))
                                                  (case
                                                    [factor_9634
                                                      pv11_list_h_9629]
                                                    (error)
                                                    (case
                                                      [(builtin unConstrData)
                                                        pv11_list_h_9629]
                                                      (lam pv11_pair_a_9607
                                                        (lam pv11_pair_b_9608
                                                          (case
                                                            [(builtin equalsInteger)
                                                              pv11_pair_a_9607
                                                              (con integer 0)]
                                                            (error)
                                                            (case
                                                              [(force
                                                                 (builtin nullList))
                                                                [f_tailList_9632
                                                                  [(force
                                                                    (builtin dropList))
                                                                    (con integer 15)
                                                                    pv11_pair_b_9608]]]
                                                              (error)
                                                              (case
                                                                [factor_9634
                                                                  pv11_list_h_9625]
                                                                (error)
                                                                (case
                                                                  [(builtin unConstrData)
                                                                    pv11_list_h_9625]
                                                                  (lam pv11_pair_a_9605
                                                                    (lam pv11_pair_b_9606
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_9605
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_9606
                                                                    (lam pv11_list_h_9621
                                                                    (lam pv11_list_t_9622
                                                                    (case
                                                                    pv11_list_t_9622
                                                                    (lam pv11_list_h_9619
                                                                    (lam pv11_list_t_9620
                                                                    (case
                                                                    pv11_list_t_9620
                                                                    (lam pv11_list_h_9617
                                                                    (lam pv11_list_t_9618
                                                                    (error)))
                                                                    (case
                                                                    [factor_9634
                                                                    pv11_list_h_9621]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_9621]
                                                                    (lam pv11_pair_a_9603
                                                                    (lam pv11_pair_b_9604
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_9603
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_101_9503
                                                                    [(lam v3_pay_txid_87_9504
                                                                    [(lam v3_shape_tail_102_9505
                                                                    [(lam v3_pay_idx_88_9506
                                                                    (case
                                                                    v3_shape_tail_102_9505
                                                                    (lam pv11_list_h_9615
                                                                    (lam pv11_list_t_9616
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_9633
                                                                    v3_pay_txid_87_9504
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_9633
                                                                    v3_pay_idx_88_9506
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    (case
                                                                    [factor_9634
                                                                    pv11_list_h_9619]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_9619]
                                                                    (lam pv11_pair_a_9601
                                                                    (lam pv11_pair_b_9602
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_9601
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_9602
                                                                    (lam pv11_list_h_9613
                                                                    (lam pv11_list_t_9614
                                                                    (case
                                                                    pv11_list_t_9614
                                                                    (lam pv11_list_h_9611
                                                                    (lam pv11_list_t_9612
                                                                    (error)))
                                                                    [Z_9595
                                                                    (lam self_6_9540
                                                                    (lam WS_SIGNER_INDEX_9541
                                                                    (lam WS_SIGNATURE_COUNT_9542
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 3)
                                                                    WS_SIGNER_INDEX_9541]
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [Z_9595
                                                                    (lam self_30_9558
                                                                    (lam lst_32_9559
                                                                    (lam item_33_9560
                                                                    (case
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lst_32_9559]
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_headList_9631
                                                                    lst_32_9559]
                                                                    item_33_9560]
                                                                    [self_30_9558
                                                                    [f_tailList_9632
                                                                    lst_32_9559]
                                                                    item_33_9560]
                                                                    (con bool True))
                                                                    (con bool False)))))
                                                                    [(builtin unListData)
                                                                    [f_headList_9631
                                                                    [f_tailList_9632
                                                                    [(force
                                                                    (builtin dropList))
                                                                    (con integer 7)
                                                                    pv11_pair_b_9608]]]]
                                                                    [Z_9595
                                                                    (lam self_14_9572
                                                                    (lam fnd_lst_15_9573
                                                                    (lam fnd_idx_16_9574
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    fnd_idx_16_9574
                                                                    (con integer 0)]
                                                                    [self_14_9572
                                                                    [f_tailList_9632
                                                                    fnd_lst_15_9573]
                                                                    [(builtin subtractInteger)
                                                                    fnd_idx_16_9574
                                                                    (con integer 1)]]
                                                                    [f_headList_9631
                                                                    fnd_lst_15_9573]))))
                                                                    [(builtin unListData)
                                                                    [f_headList_9631
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_9613]]]]
                                                                    [(builtin subtractInteger)
                                                                    WS_SIGNER_INDEX_9541
                                                                    (con integer 1)]]]
                                                                    (delay
                                                                    [self_6_9540
                                                                    [(builtin addInteger)
                                                                    WS_SIGNER_INDEX_9541
                                                                    (con integer 1)]
                                                                    [(builtin addInteger)
                                                                    WS_SIGNATURE_COUNT_9542
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [self_6_9540
                                                                    [(builtin addInteger)
                                                                    WS_SIGNER_INDEX_9541
                                                                    (con integer 1)]
                                                                    WS_SIGNATURE_COUNT_9542])])
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    WS_SIGNATURE_COUNT_9542
                                                                    (con integer 2)]
                                                                    (con unit ())
                                                                    (error))))))
                                                                    (con integer 1)
                                                                    (con integer 0)])))
                                                                    (error)))))))))))
                                                                    [f_headList_9631
                                                                    v3_shape_tail_101_9503]])
                                                                    [f_tailList_9632
                                                                    v3_shape_tail_101_9503]])
                                                                    [f_headList_9631
                                                                    pv11_pair_b_9604]])
                                                                    [f_tailList_9632
                                                                    pv11_pair_b_9604]]))))))))
                                                                    (error))))
                                                                    (error))))))))))))))))
                                            (error)))
                                         [f_headList_9631 pv11_list_t_9630]]))
                                   (error))))
                             (error)))))))))
              (lam f_9596
                [(lam x_9597 [f_9596 (lam v_9598 [x_9597 x_9597 v_9598])])
                  (lam x_9599 [f_9596 (lam v_9600 [x_9599 x_9599 v_9600])])])])
           (lam ctx_9635
             [f_chooseData_9633
               ctx_9635
               (con bool True)
               (con bool False)
               (con bool False)
               (con bool False)
               (con bool False)])])
        (force (builtin chooseData))])
     (force (builtin tailList))])
  (force (builtin headList))])