(program 1.1.0
[(lam f_chooseData_5457
   [(lam factor_5458
      (lam ctx_0
        (case
          [factor_5458 ctx_0]
          (error)
          (case
            [(builtin unConstrData) ctx_0]
            (lam pv11_pair_a_5437
              (lam pv11_pair_b_5438
                (case
                  [(builtin equalsInteger) pv11_pair_a_5437 (con integer 0)]
                  (error)
                  (case
                    pv11_pair_b_5438
                    (lam pv11_list_h_5455
                      (lam pv11_list_t_5456
                        (case
                          pv11_list_t_5456
                          (lam pv11_list_h_5453
                            (lam pv11_list_t_5454
                              (case
                                pv11_list_t_5454
                                (lam pv11_list_h_5451
                                  (lam pv11_list_t_5452
                                    (case
                                      pv11_list_t_5452
                                      (lam pv11_list_h_5449
                                        (lam pv11_list_t_5450 (error)))
                                      (case
                                        [factor_5458 pv11_list_h_5455]
                                        (error)
                                        (case
                                          [(builtin unConstrData)
                                            pv11_list_h_5455]
                                          (lam pv11_pair_a_5435
                                            (lam pv11_pair_b_5436
                                              (case
                                                [(builtin equalsInteger)
                                                  pv11_pair_a_5435
                                                  (con integer 0)]
                                                (error)
                                                (case
                                                  [(force (builtin nullList))
                                                    [(force (builtin tailList))
                                                      [(force
                                                         (builtin dropList))
                                                        (con integer 15)
                                                        pv11_pair_b_5436]]]
                                                  (error)
                                                  (case
                                                    [factor_5458
                                                      pv11_list_h_5451]
                                                    (error)
                                                    (case
                                                      [(builtin unConstrData)
                                                        pv11_list_h_5451]
                                                      (lam pv11_pair_a_5433
                                                        (lam pv11_pair_b_5434
                                                          (case
                                                            [(builtin equalsInteger)
                                                              pv11_pair_a_5433
                                                              (con integer 1)]
                                                            (error)
                                                            (case
                                                              pv11_pair_b_5434
                                                              (lam pv11_list_h_5447
                                                                (lam pv11_list_t_5448
                                                                  (case
                                                                    pv11_list_t_5448
                                                                    (lam pv11_list_h_5445
                                                                    (lam pv11_list_t_5446
                                                                    (case
                                                                    pv11_list_t_5446
                                                                    (lam pv11_list_h_5443
                                                                    (lam pv11_list_t_5444
                                                                    (error)))
                                                                    (case
                                                                    [factor_5458
                                                                    pv11_list_h_5447]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_5447]
                                                                    (lam pv11_pair_a_5431
                                                                    (lam pv11_pair_b_5432
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_5431
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_50_5385
                                                                    [(lam v3_pay_txid_36_5386
                                                                    [(lam v3_shape_tail_51_5387
                                                                    [(lam v3_pay_idx_37_5388
                                                                    (case
                                                                    v3_shape_tail_51_5387
                                                                    (lam pv11_list_h_5441
                                                                    (lam pv11_list_t_5442
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_5457
                                                                    v3_pay_txid_36_5386
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_5457
                                                                    v3_pay_idx_37_5388
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    [(lam v3_maybe_ignore_unit_18_5422
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(builtin unListData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    pv11_pair_b_5436]]]]]
                                                                    pv11_list_h_5453]
                                                                    (error)
                                                                    (con unit ())))
                                                                    (case
                                                                    [factor_5458
                                                                    pv11_list_h_5445]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_5445]
                                                                    (lam pv11_pair_a_5429
                                                                    (lam pv11_pair_b_5430
                                                                    (case
                                                                    pv11_pair_b_5430
                                                                    (lam pv11_list_h_5439
                                                                    (lam pv11_list_t_5440
                                                                    (case
                                                                    [(force
                                                                    (builtin nullList))
                                                                    pv11_list_t_5440]
                                                                    (error)
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_5429
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (con unit ())))))
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_5429
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))))))]))))
                                                                    [(force
                                                                    (builtin headList))
                                                                    v3_shape_tail_50_5385]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_50_5385]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    pv11_pair_b_5432]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    pv11_pair_b_5432]]))))))))
                                                                    (error))))
                                                              (error))))))))))))))))
                                (error))))
                          (error))))
                    (error)))))))))
     (lam ctx_5459
       [f_chooseData_5457
         ctx_5459
         (con bool True)
         (con bool False)
         (con bool False)
         (con bool False)
         (con bool False)])])
  (force (builtin chooseData))])