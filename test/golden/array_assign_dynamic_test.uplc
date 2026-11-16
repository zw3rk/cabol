(program 1.1.0
[(lam f_tailList_7526
   [(lam f_chooseData_7527
      [(lam factor_7528
         [(lam Z_7492
            (lam ctx_0
              (case
                [factor_7528 ctx_0]
                (error)
                (case
                  [(builtin unConstrData) ctx_0]
                  (lam pv11_pair_a_7506
                    (lam pv11_pair_b_7507
                      (case
                        [(builtin equalsInteger)
                          pv11_pair_a_7506
                          (con integer 0)]
                        (error)
                        (case
                          pv11_pair_b_7507
                          (lam pv11_list_h_7524
                            (lam pv11_list_t_7525
                              (case
                                pv11_list_t_7525
                                (lam pv11_list_h_7522
                                  (lam pv11_list_t_7523
                                    [(lam D_REDEEMER_7354
                                       (case
                                         pv11_list_t_7523
                                         (lam pv11_list_h_7520
                                           (lam pv11_list_t_7521
                                             (case
                                               pv11_list_t_7521
                                               (lam pv11_list_h_7518
                                                 (lam pv11_list_t_7519 (error)))
                                               (case
                                                 [factor_7528 pv11_list_h_7524]
                                                 (error)
                                                 (case
                                                   [(builtin unConstrData)
                                                     pv11_list_h_7524]
                                                   (lam pv11_pair_a_7504
                                                     (lam pv11_pair_b_7505
                                                       (case
                                                         [(builtin equalsInteger)
                                                           pv11_pair_a_7504
                                                           (con integer 0)]
                                                         (error)
                                                         (case
                                                           [(force
                                                              (builtin nullList))
                                                             [f_tailList_7526
                                                               [(force
                                                                  (builtin dropList))
                                                                 (con integer 15)
                                                                 pv11_pair_b_7505]]]
                                                           (error)
                                                           (case
                                                             [factor_7528
                                                               pv11_list_h_7520]
                                                             (error)
                                                             (case
                                                               [(builtin unConstrData)
                                                                 pv11_list_h_7520]
                                                               (lam pv11_pair_a_7502
                                                                 (lam pv11_pair_b_7503
                                                                   (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_7502
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_7503
                                                                    (lam pv11_list_h_7516
                                                                    (lam pv11_list_t_7517
                                                                    (case
                                                                    pv11_list_t_7517
                                                                    (lam pv11_list_h_7514
                                                                    (lam pv11_list_t_7515
                                                                    (case
                                                                    pv11_list_t_7515
                                                                    (lam pv11_list_h_7512
                                                                    (lam pv11_list_t_7513
                                                                    (error)))
                                                                    (case
                                                                    [factor_7528
                                                                    pv11_list_h_7516]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_7516]
                                                                    (lam pv11_pair_a_7500
                                                                    (lam pv11_pair_b_7501
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_7500
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_101_7419
                                                                    [(lam v3_pay_txid_87_7420
                                                                    [(lam v3_shape_tail_102_7421
                                                                    [(lam v3_pay_idx_88_7422
                                                                    (case
                                                                    v3_shape_tail_102_7421
                                                                    (lam pv11_list_h_7510
                                                                    (lam pv11_list_t_7511
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_7527
                                                                    v3_pay_txid_87_7420
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_7527
                                                                    v3_pay_idx_88_7422
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    [(lam v3_maybe_ignore_unit_69_7456
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [Z_7492
                                                                    (lam self_53_7476
                                                                    (lam fnd_lst_54_7477
                                                                    (lam fnd_idx_55_7478
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    fnd_idx_55_7478
                                                                    (con integer 0)]
                                                                    [self_53_7476
                                                                    [f_tailList_7526
                                                                    fnd_lst_54_7477]
                                                                    [(builtin subtractInteger)
                                                                    fnd_idx_55_7478
                                                                    (con integer 1)]]
                                                                    [(force
                                                                    (builtin headList))
                                                                    fnd_lst_54_7477]))))
                                                                    [Z_7492
                                                                    (lam self_22_7458
                                                                    (lam upd_lst_23_7459
                                                                    (lam upd_idx_24_7460
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    upd_idx_24_7460
                                                                    (con integer 0)]
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    upd_lst_23_7459]
                                                                    [self_22_7458
                                                                    [f_tailList_7526
                                                                    upd_lst_23_7459]
                                                                    [(builtin subtractInteger)
                                                                    upd_idx_24_7460
                                                                    (con integer 1)]]]
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(builtin iData)
                                                                    (con integer 99)]
                                                                    [f_tailList_7526
                                                                    upd_lst_23_7459]]))))
                                                                    [(lam wsl_elem_2_17
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    wsl_elem_2_17
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    wsl_elem_2_17
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    wsl_elem_2_17
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]]]])
                                                                    [(builtin iData)
                                                                    (con integer 0)]]
                                                                    (con integer 1)]
                                                                    (con integer 1)]]
                                                                    (con integer 99)]
                                                                    (error)
                                                                    (con unit ())))
                                                                    (case
                                                                    [factor_7528
                                                                    pv11_list_h_7514]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_7514]
                                                                    (lam pv11_pair_a_7498
                                                                    (lam pv11_pair_b_7499
                                                                    (case
                                                                    pv11_pair_b_7499
                                                                    (lam pv11_list_h_7508
                                                                    (lam pv11_list_t_7509
                                                                    (case
                                                                    [(force
                                                                    (builtin nullList))
                                                                    pv11_list_t_7509]
                                                                    (error)
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_7498
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (con unit ())))))
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_7498
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))))))]))))
                                                                    [(force
                                                                    (builtin headList))
                                                                    v3_shape_tail_101_7419]])
                                                                    [f_tailList_7526
                                                                    v3_shape_tail_101_7419]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    pv11_pair_b_7501]])
                                                                    [f_tailList_7526
                                                                    pv11_pair_b_7501]]))))))))
                                                                    (error))))
                                                                    (error))))))))))))))))
                                         (error)))
                                      [(force (builtin headList))
                                        pv11_list_t_7525]]))
                                (error))))
                          (error)))))))))
           (lam f_7493
             [(lam x_7494 [f_7493 (lam v_7495 [x_7494 x_7494 v_7495])])
               (lam x_7496 [f_7493 (lam v_7497 [x_7496 x_7496 v_7497])])])])
        (lam ctx_7529
          [f_chooseData_7527
            ctx_7529
            (con bool True)
            (con bool False)
            (con bool False)
            (con bool False)
            (con bool False)])])
     (force (builtin chooseData))])
  (force (builtin tailList))])