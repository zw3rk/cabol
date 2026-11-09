(program 1.1.0
[(lam f_chooseData_5283
   [(lam factor_5284
      (lam ctx_0
        (case
          [factor_5284 ctx_0]
          (error)
          (case
            [(builtin unConstrData) ctx_0]
            (lam pv11_pair_a_5261
              (lam pv11_pair_b_5262
                (case
                  [(builtin equalsInteger) pv11_pair_a_5261 (con integer 0)]
                  (error)
                  (case
                    pv11_pair_b_5262
                    (lam pv11_list_h_5281
                      (lam pv11_list_t_5282
                        (case
                          pv11_list_t_5282
                          (lam pv11_list_h_5279
                            (lam pv11_list_t_5280
                              (case
                                pv11_list_t_5280
                                (lam pv11_list_h_5277
                                  (lam pv11_list_t_5278
                                    (case
                                      pv11_list_t_5278
                                      (lam pv11_list_h_5275
                                        (lam pv11_list_t_5276 (error)))
                                      (case
                                        [factor_5284 pv11_list_h_5281]
                                        (error)
                                        (case
                                          [(builtin unConstrData)
                                            pv11_list_h_5281]
                                          (lam pv11_pair_a_5259
                                            (lam pv11_pair_b_5260
                                              (case
                                                [(builtin equalsInteger)
                                                  pv11_pair_a_5259
                                                  (con integer 0)]
                                                (error)
                                                (case
                                                  [(force (builtin nullList))
                                                    [(force (builtin tailList))
                                                      [(force
                                                         (builtin dropList))
                                                        (con integer 15)
                                                        pv11_pair_b_5260]]]
                                                  (error)
                                                  (case
                                                    [factor_5284
                                                      pv11_list_h_5277]
                                                    (error)
                                                    (case
                                                      [(builtin unConstrData)
                                                        pv11_list_h_5277]
                                                      (lam pv11_pair_a_5257
                                                        (lam pv11_pair_b_5258
                                                          (case
                                                            [(builtin equalsInteger)
                                                              pv11_pair_a_5257
                                                              (con integer 1)]
                                                            (error)
                                                            (case
                                                              pv11_pair_b_5258
                                                              (lam pv11_list_h_5273
                                                                (lam pv11_list_t_5274
                                                                  (case
                                                                    pv11_list_t_5274
                                                                    (lam pv11_list_h_5271
                                                                    (lam pv11_list_t_5272
                                                                    (case
                                                                    pv11_list_t_5272
                                                                    (lam pv11_list_h_5269
                                                                    (lam pv11_list_t_5270
                                                                    (error)))
                                                                    (case
                                                                    [factor_5284
                                                                    pv11_list_h_5273]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_5273]
                                                                    (lam pv11_pair_a_5255
                                                                    (lam pv11_pair_b_5256
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_5255
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_38_5212
                                                                    [(lam v3_pay_txid_24_5213
                                                                    [(lam v3_shape_tail_39_5214
                                                                    [(lam v3_pay_idx_25_5215
                                                                    (case
                                                                    v3_shape_tail_39_5214
                                                                    (lam pv11_list_h_5267
                                                                    (lam pv11_list_t_5268
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_5283
                                                                    v3_pay_txid_24_5213
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_5283
                                                                    v3_pay_idx_25_5215
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    (case
                                                                    [factor_5284
                                                                    pv11_list_h_5271]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_5271]
                                                                    (lam pv11_pair_a_5253
                                                                    (lam pv11_pair_b_5254
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_5253
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_5254
                                                                    (lam pv11_list_h_5265
                                                                    (lam pv11_list_t_5266
                                                                    [(lam D_DATUM_5247
                                                                    (case
                                                                    pv11_list_t_5266
                                                                    (lam pv11_list_h_5263
                                                                    (lam pv11_list_t_5264
                                                                    (error)))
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
                                                                    pv11_list_h_5279]]]]
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_5279]]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))])))
                                                                    [(force
                                                                    (builtin headList))
                                                                    pv11_pair_b_5254]]))
                                                                    (error)))))))))))
                                                                    [(force
                                                                    (builtin headList))
                                                                    v3_shape_tail_38_5212]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_38_5212]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    pv11_pair_b_5256]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    pv11_pair_b_5256]]))))))))
                                                                    (error))))
                                                              (error))))))))))))))))
                                (error))))
                          (error))))
                    (error)))))))))
     (lam ctx_5285
       [f_chooseData_5283
         ctx_5285
         (con bool True)
         (con bool False)
         (con bool False)
         (con bool False)
         (con bool False)])])
  (force (builtin chooseData))])