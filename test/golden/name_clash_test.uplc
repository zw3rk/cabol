(program 1.1.0
[(lam f_chooseData_6246
   [(lam factor_6247
      (lam ctx_0
        (case
          [factor_6247 ctx_0]
          (error)
          (case
            [(builtin unConstrData) ctx_0]
            (lam pv11_pair_a_6224
              (lam pv11_pair_b_6225
                (case
                  [(builtin equalsInteger) pv11_pair_a_6224 (con integer 0)]
                  (error)
                  (case
                    pv11_pair_b_6225
                    (lam pv11_list_h_6244
                      (lam pv11_list_t_6245
                        (case
                          pv11_list_t_6245
                          (lam pv11_list_h_6242
                            (lam pv11_list_t_6243
                              [(lam v3redeemer_6098
                                 (case
                                   pv11_list_t_6243
                                   (lam pv11_list_h_6240
                                     (lam pv11_list_t_6241
                                       (case
                                         pv11_list_t_6241
                                         (lam pv11_list_h_6238
                                           (lam pv11_list_t_6239 (error)))
                                         (case
                                           [factor_6247 pv11_list_h_6244]
                                           (error)
                                           (case
                                             [(builtin unConstrData)
                                               pv11_list_h_6244]
                                             (lam pv11_pair_a_6222
                                               (lam pv11_pair_b_6223
                                                 (case
                                                   [(builtin equalsInteger)
                                                     pv11_pair_a_6222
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
                                                           pv11_pair_b_6223]]]
                                                     (error)
                                                     (case
                                                       [factor_6247
                                                         pv11_list_h_6240]
                                                       (error)
                                                       (case
                                                         [(builtin unConstrData)
                                                           pv11_list_h_6240]
                                                         (lam pv11_pair_a_6220
                                                           (lam pv11_pair_b_6221
                                                             (case
                                                               [(builtin equalsInteger)
                                                                 pv11_pair_a_6220
                                                                 (con integer 1)]
                                                               (error)
                                                               (case
                                                                 pv11_pair_b_6221
                                                                 (lam pv11_list_h_6236
                                                                   (lam pv11_list_t_6237
                                                                    (case
                                                                    pv11_list_t_6237
                                                                    (lam pv11_list_h_6234
                                                                    (lam pv11_list_t_6235
                                                                    (case
                                                                    pv11_list_t_6235
                                                                    (lam pv11_list_h_6232
                                                                    (lam pv11_list_t_6233
                                                                    (error)))
                                                                    (case
                                                                    [factor_6247
                                                                    pv11_list_h_6236]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_6236]
                                                                    (lam pv11_pair_a_6218
                                                                    (lam pv11_pair_b_6219
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_6218
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_66_6163
                                                                    [(lam v3_pay_txid_52_6164
                                                                    [(lam v3_shape_tail_67_6165
                                                                    [(lam v3_pay_idx_53_6166
                                                                    (case
                                                                    v3_shape_tail_67_6165
                                                                    (lam pv11_list_h_6230
                                                                    (lam pv11_list_t_6231
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_6246
                                                                    v3_pay_txid_52_6164
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_6246
                                                                    v3_pay_idx_53_6166
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    (case
                                                                    [factor_6247
                                                                    pv11_list_h_6234]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_6234]
                                                                    (lam pv11_pair_a_6216
                                                                    (lam pv11_pair_b_6217
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_6216
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_6217
                                                                    (lam pv11_list_h_6228
                                                                    (lam pv11_list_t_6229
                                                                    (case
                                                                    pv11_list_t_6229
                                                                    (lam pv11_list_h_6226
                                                                    (lam pv11_list_t_6227
                                                                    (error)))
                                                                    [(lam link_fields_cached_contract_datum_1_6202
                                                                    [(lam WS_X_uw_8_6204
                                                                    [(lam WS_Y_uw_14_6207
                                                                    [(lam WS_X_6209
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 10)
                                                                    WS_X_6209]
                                                                    (con unit ())
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 20)
                                                                    [(builtin addInteger)
                                                                    WS_X_6209
                                                                    WS_Y_uw_14_6207]]
                                                                    (con unit ())
                                                                    (error))))
                                                                    [(builtin addInteger)
                                                                    WS_X_uw_8_6204
                                                                    (con integer 1)]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_fields_cached_contract_datum_1_6202]]]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    link_fields_cached_contract_datum_1_6202]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_6228]]])))
                                                                    (error)))))))))))
                                                                    [(force
                                                                    (builtin headList))
                                                                    v3_shape_tail_66_6163]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_66_6163]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    pv11_pair_b_6219]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    pv11_pair_b_6219]]))))))))
                                                                    (error))))
                                                                 (error))))))))))))))))
                                   (error)))
                                [(force (builtin headList)) pv11_list_t_6245]]))
                          (error))))
                    (error)))))))))
     (lam ctx_6248
       [f_chooseData_6246
         ctx_6248
         (con bool True)
         (con bool False)
         (con bool False)
         (con bool False)
         (con bool False)])])
  (force (builtin chooseData))])