(program 1.1.0
[(lam f_chooseData_5306
   [(lam factor_5307
      (lam ctx_0
        (case
          [factor_5307 ctx_0]
          (error)
          (case
            [(builtin unConstrData) ctx_0]
            (lam pv11_pair_a_5286
              (lam pv11_pair_b_5287
                (case
                  [(builtin equalsInteger) pv11_pair_a_5286 (con integer 0)]
                  (error)
                  (case
                    pv11_pair_b_5287
                    (lam pv11_list_h_5304
                      (lam pv11_list_t_5305
                        (case
                          pv11_list_t_5305
                          (lam pv11_list_h_5302
                            (lam pv11_list_t_5303
                              (case
                                pv11_list_t_5303
                                (lam pv11_list_h_5300
                                  (lam pv11_list_t_5301
                                    (case
                                      pv11_list_t_5301
                                      (lam pv11_list_h_5298
                                        (lam pv11_list_t_5299 (error)))
                                      (case
                                        [factor_5307 pv11_list_h_5304]
                                        (error)
                                        (case
                                          [(builtin unConstrData)
                                            pv11_list_h_5304]
                                          (lam pv11_pair_a_5284
                                            (lam pv11_pair_b_5285
                                              (case
                                                [(builtin equalsInteger)
                                                  pv11_pair_a_5284
                                                  (con integer 0)]
                                                (error)
                                                (case
                                                  [(force (builtin nullList))
                                                    [(force (builtin tailList))
                                                      [(force
                                                         (builtin dropList))
                                                        (con integer 15)
                                                        pv11_pair_b_5285]]]
                                                  (error)
                                                  (case
                                                    [factor_5307
                                                      pv11_list_h_5300]
                                                    (error)
                                                    (case
                                                      [(builtin unConstrData)
                                                        pv11_list_h_5300]
                                                      (lam pv11_pair_a_5282
                                                        (lam pv11_pair_b_5283
                                                          (case
                                                            [(builtin equalsInteger)
                                                              pv11_pair_a_5282
                                                              (con integer 1)]
                                                            (error)
                                                            (case
                                                              pv11_pair_b_5283
                                                              (lam pv11_list_h_5296
                                                                (lam pv11_list_t_5297
                                                                  (case
                                                                    pv11_list_t_5297
                                                                    (lam pv11_list_h_5294
                                                                    (lam pv11_list_t_5295
                                                                    (case
                                                                    pv11_list_t_5295
                                                                    (lam pv11_list_h_5292
                                                                    (lam pv11_list_t_5293
                                                                    (error)))
                                                                    (case
                                                                    [factor_5307
                                                                    pv11_list_h_5296]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_5296]
                                                                    (lam pv11_pair_a_5280
                                                                    (lam pv11_pair_b_5281
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_5280
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_40_5236
                                                                    [(lam v3_pay_txid_26_5237
                                                                    [(lam v3_shape_tail_41_5238
                                                                    [(lam v3_pay_idx_27_5239
                                                                    (case
                                                                    v3_shape_tail_41_5238
                                                                    (lam pv11_list_h_5290
                                                                    (lam pv11_list_t_5291
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_5306
                                                                    v3_pay_txid_26_5237
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_5306
                                                                    v3_pay_idx_27_5239
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    [(lam v3_maybe_ignore_unit_8_5273
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #031b84c5567b126440995d3ed5aaba0565d71e1834604819ff9c17f5e9d5dd078f)
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_5302]]]]
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_5302]]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    (case
                                                                    [factor_5307
                                                                    pv11_list_h_5294]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_5294]
                                                                    (lam pv11_pair_a_5278
                                                                    (lam pv11_pair_b_5279
                                                                    (case
                                                                    pv11_pair_b_5279
                                                                    (lam pv11_list_h_5288
                                                                    (lam pv11_list_t_5289
                                                                    (case
                                                                    [(force
                                                                    (builtin nullList))
                                                                    pv11_list_t_5289]
                                                                    (error)
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_5278
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (con unit ())))))
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_5278
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))))))]))))
                                                                    [(force
                                                                    (builtin headList))
                                                                    v3_shape_tail_40_5236]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_40_5236]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    pv11_pair_b_5281]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    pv11_pair_b_5281]]))))))))
                                                                    (error))))
                                                              (error))))))))))))))))
                                (error))))
                          (error))))
                    (error)))))))))
     (lam ctx_5308
       [f_chooseData_5306
         ctx_5308
         (con bool True)
         (con bool False)
         (con bool False)
         (con bool False)
         (con bool False)])])
  (force (builtin chooseData))])