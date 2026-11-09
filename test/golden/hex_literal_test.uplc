(program 1.1.0
[(lam f_chooseData_5438
   [(lam factor_5439
      (lam ctx_0
        (case
          [factor_5439 ctx_0]
          (error)
          (case
            [(builtin unConstrData) ctx_0]
            (lam pv11_pair_a_5416
              (lam pv11_pair_b_5417
                (case
                  [(builtin equalsInteger) pv11_pair_a_5416 (con integer 0)]
                  (error)
                  (case
                    pv11_pair_b_5417
                    (lam pv11_list_h_5436
                      (lam pv11_list_t_5437
                        (case
                          pv11_list_t_5437
                          (lam pv11_list_h_5434
                            (lam pv11_list_t_5435
                              [(lam D_REDEEMER_5300
                                 (case
                                   pv11_list_t_5435
                                   (lam pv11_list_h_5432
                                     (lam pv11_list_t_5433
                                       (case
                                         pv11_list_t_5433
                                         (lam pv11_list_h_5430
                                           (lam pv11_list_t_5431 (error)))
                                         (case
                                           [factor_5439 pv11_list_h_5436]
                                           (error)
                                           (case
                                             [(builtin unConstrData)
                                               pv11_list_h_5436]
                                             (lam pv11_pair_a_5414
                                               (lam pv11_pair_b_5415
                                                 (case
                                                   [(builtin equalsInteger)
                                                     pv11_pair_a_5414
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
                                                           pv11_pair_b_5415]]]
                                                     (error)
                                                     (case
                                                       [factor_5439
                                                         pv11_list_h_5432]
                                                       (error)
                                                       (case
                                                         [(builtin unConstrData)
                                                           pv11_list_h_5432]
                                                         (lam pv11_pair_a_5412
                                                           (lam pv11_pair_b_5413
                                                             (case
                                                               [(builtin equalsInteger)
                                                                 pv11_pair_a_5412
                                                                 (con integer 1)]
                                                               (error)
                                                               (case
                                                                 pv11_pair_b_5413
                                                                 (lam pv11_list_h_5428
                                                                   (lam pv11_list_t_5429
                                                                    (case
                                                                    pv11_list_t_5429
                                                                    (lam pv11_list_h_5426
                                                                    (lam pv11_list_t_5427
                                                                    (case
                                                                    pv11_list_t_5427
                                                                    (lam pv11_list_h_5424
                                                                    (lam pv11_list_t_5425
                                                                    (error)))
                                                                    (case
                                                                    [factor_5439
                                                                    pv11_list_h_5428]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_5428]
                                                                    (lam pv11_pair_a_5410
                                                                    (lam pv11_pair_b_5411
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_5410
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_43_5365
                                                                    [(lam v3_pay_txid_29_5366
                                                                    [(lam v3_shape_tail_44_5367
                                                                    [(lam v3_pay_idx_30_5368
                                                                    (case
                                                                    v3_shape_tail_44_5367
                                                                    (lam pv11_list_h_5422
                                                                    (lam pv11_list_t_5423
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_5438
                                                                    v3_pay_txid_29_5366
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_5438
                                                                    v3_pay_idx_30_5368
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    (case
                                                                    [factor_5439
                                                                    pv11_list_h_5426]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_5426]
                                                                    (lam pv11_pair_a_5408
                                                                    (lam pv11_pair_b_5409
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_5408
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_5409
                                                                    (lam pv11_list_h_5420
                                                                    (lam pv11_list_t_5421
                                                                    (case
                                                                    pv11_list_t_5421
                                                                    (lam pv11_list_h_5418
                                                                    (lam pv11_list_t_5419
                                                                    (error)))
                                                                    (case
                                                                    [(builtin equalsByteString)
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_5420]]]]
                                                                    (con bytestring #000643b0)]
                                                                    (error)
                                                                    (case
                                                                    [(builtin equalsByteString)
                                                                    [(builtin sha2_256)
                                                                    (con bytestring #000de140)]
                                                                    (con bytestring #e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855)]
                                                                    (con unit ())
                                                                    (error))))))
                                                                    (error)))))))))))
                                                                    [(force
                                                                    (builtin headList))
                                                                    v3_shape_tail_43_5365]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_43_5365]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    pv11_pair_b_5411]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    pv11_pair_b_5411]]))))))))
                                                                    (error))))
                                                                 (error))))))))))))))))
                                   (error)))
                                [(force (builtin headList)) pv11_list_t_5437]]))
                          (error))))
                    (error)))))))))
     (lam ctx_5440
       [f_chooseData_5438
         ctx_5440
         (con bool True)
         (con bool False)
         (con bool False)
         (con bool False)
         (con bool False)])])
  (force (builtin chooseData))])