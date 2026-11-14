(program 1.1.0
[(lam f_chooseData_5374
   [(lam factor_5375
      (lam ctx_0
        (case
          [factor_5375 ctx_0]
          (error)
          (case
            [(builtin unConstrData) ctx_0]
            (lam pv11_pair_a_5354
              (lam pv11_pair_b_5355
                (case
                  [(builtin equalsInteger) pv11_pair_a_5354 (con integer 0)]
                  (error)
                  (case
                    pv11_pair_b_5355
                    (lam pv11_list_h_5372
                      (lam pv11_list_t_5373
                        (case
                          pv11_list_t_5373
                          (lam pv11_list_h_5370
                            (lam pv11_list_t_5371
                              (case
                                pv11_list_t_5371
                                (lam pv11_list_h_5368
                                  (lam pv11_list_t_5369
                                    (case
                                      pv11_list_t_5369
                                      (lam pv11_list_h_5366
                                        (lam pv11_list_t_5367 (error)))
                                      (case
                                        [factor_5375 pv11_list_h_5372]
                                        (error)
                                        (case
                                          [(builtin unConstrData)
                                            pv11_list_h_5372]
                                          (lam pv11_pair_a_5352
                                            (lam pv11_pair_b_5353
                                              (case
                                                [(builtin equalsInteger)
                                                  pv11_pair_a_5352
                                                  (con integer 0)]
                                                (error)
                                                (case
                                                  [(force (builtin nullList))
                                                    [(force (builtin tailList))
                                                      [(force
                                                         (builtin dropList))
                                                        (con integer 15)
                                                        pv11_pair_b_5353]]]
                                                  (error)
                                                  (case
                                                    [factor_5375
                                                      pv11_list_h_5368]
                                                    (error)
                                                    (case
                                                      [(builtin unConstrData)
                                                        pv11_list_h_5368]
                                                      (lam pv11_pair_a_5350
                                                        (lam pv11_pair_b_5351
                                                          (case
                                                            [(builtin equalsInteger)
                                                              pv11_pair_a_5350
                                                              (con integer 1)]
                                                            (error)
                                                            (case
                                                              pv11_pair_b_5351
                                                              (lam pv11_list_h_5364
                                                                (lam pv11_list_t_5365
                                                                  (case
                                                                    pv11_list_t_5365
                                                                    (lam pv11_list_h_5362
                                                                    (lam pv11_list_t_5363
                                                                    (case
                                                                    pv11_list_t_5363
                                                                    (lam pv11_list_h_5360
                                                                    (lam pv11_list_t_5361
                                                                    (error)))
                                                                    (case
                                                                    [factor_5375
                                                                    pv11_list_h_5364]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_5364]
                                                                    (lam pv11_pair_a_5348
                                                                    (lam pv11_pair_b_5349
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_5348
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_41_5303
                                                                    [(lam v3_pay_txid_27_5304
                                                                    [(lam v3_shape_tail_42_5305
                                                                    [(lam v3_pay_idx_28_5306
                                                                    (case
                                                                    v3_shape_tail_42_5305
                                                                    (lam pv11_list_h_5358
                                                                    (lam pv11_list_t_5359
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_5374
                                                                    v3_pay_txid_27_5304
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_5374
                                                                    v3_pay_idx_28_5306
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    [(lam k_shared_k_l95_maybe_join_8_5329
                                                                    (case
                                                                    [factor_5375
                                                                    pv11_list_h_5362]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_5362]
                                                                    (lam pv11_pair_a_5346
                                                                    (lam pv11_pair_b_5347
                                                                    (case
                                                                    pv11_pair_b_5347
                                                                    (lam pv11_list_h_5356
                                                                    (lam pv11_list_t_5357
                                                                    (case
                                                                    [(force
                                                                    (builtin nullList))
                                                                    pv11_list_t_5357]
                                                                    (error)
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_5346
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [k_shared_k_l95_maybe_join_8_5329
                                                                    (con unit ())]))))
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_5346
                                                                    (con integer 1)]
                                                                    (error)
                                                                    [k_shared_k_l95_maybe_join_8_5329
                                                                    (con unit ())])))))))
                                                                    (lam v3_maybe_join_unit_9_5324
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    (case
                                                                    [(builtin verifySchnorrSecp256k1Signature)
                                                                    (con bytestring #4d4b6cd1361032ca9bd2aeb9d900aa4d45d9ead80ac9423374c451a7254d0766)
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_5370]]]]
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_5370]]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))]))))
                                                                    [(force
                                                                    (builtin headList))
                                                                    v3_shape_tail_41_5303]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_41_5303]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    pv11_pair_b_5349]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    pv11_pair_b_5349]]))))))))
                                                                    (error))))
                                                              (error))))))))))))))))
                                (error))))
                          (error))))
                    (error)))))))))
     (lam ctx_5376
       [f_chooseData_5374
         ctx_5376
         (con bool True)
         (con bool False)
         (con bool False)
         (con bool False)
         (con bool False)])])
  (force (builtin chooseData))])