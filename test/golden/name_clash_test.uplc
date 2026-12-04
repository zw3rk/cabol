(program 1.1.0
[(lam f_chooseData_166
   [(lam factor_167
      (lam ctx_0
        (case
          [factor_167 ctx_0]
          (error)
          (case
            [(builtin unConstrData) ctx_0]
            (lam pv11_pair_a_144
              (lam pv11_pair_b_145
                (case
                  [(builtin equalsInteger) pv11_pair_a_144 (con integer 0)]
                  (error)
                  (case
                    pv11_pair_b_145
                    (lam pv11_list_h_164
                      (lam pv11_list_t_165
                        (case
                          pv11_list_t_165
                          (lam pv11_list_h_162
                            (lam pv11_list_t_163
                              [(lam v3redeemer_12
                                 (case
                                   pv11_list_t_163
                                   (lam pv11_list_h_160
                                     (lam pv11_list_t_161
                                       (case
                                         pv11_list_t_161
                                         (lam pv11_list_h_158
                                           (lam pv11_list_t_159 (error)))
                                         (case
                                           [factor_167 pv11_list_h_164]
                                           (error)
                                           (case
                                             [(builtin unConstrData)
                                               pv11_list_h_164]
                                             (lam pv11_pair_a_142
                                               (lam pv11_pair_b_143
                                                 (case
                                                   [(builtin equalsInteger)
                                                     pv11_pair_a_142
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
                                                           pv11_pair_b_143]]]
                                                     (error)
                                                     (case
                                                       [factor_167
                                                         pv11_list_h_160]
                                                       (error)
                                                       (case
                                                         [(builtin unConstrData)
                                                           pv11_list_h_160]
                                                         (lam pv11_pair_a_140
                                                           (lam pv11_pair_b_141
                                                             (case
                                                               [(builtin equalsInteger)
                                                                 pv11_pair_a_140
                                                                 (con integer 1)]
                                                               (error)
                                                               (case
                                                                 pv11_pair_b_141
                                                                 (lam pv11_list_h_156
                                                                   (lam pv11_list_t_157
                                                                    (case
                                                                    pv11_list_t_157
                                                                    (lam pv11_list_h_154
                                                                    (lam pv11_list_t_155
                                                                    (case
                                                                    pv11_list_t_155
                                                                    (lam pv11_list_h_152
                                                                    (lam pv11_list_t_153
                                                                    (error)))
                                                                    (case
                                                                    [factor_167
                                                                    pv11_list_h_156]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_156]
                                                                    (lam pv11_pair_a_138
                                                                    (lam pv11_pair_b_139
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_138
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_66_59
                                                                    [(lam v3_pay_txid_52_60
                                                                    [(lam v3_shape_tail_67_61
                                                                    [(lam v3_pay_idx_53_62
                                                                    (case
                                                                    v3_shape_tail_67_61
                                                                    (lam pv11_list_h_150
                                                                    (lam pv11_list_t_151
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_166
                                                                    v3_pay_txid_52_60
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_166
                                                                    v3_pay_idx_53_62
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    (case
                                                                    [factor_167
                                                                    pv11_list_h_154]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_154]
                                                                    (lam pv11_pair_a_136
                                                                    (lam pv11_pair_b_137
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_136
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_137
                                                                    (lam pv11_list_h_148
                                                                    (lam pv11_list_t_149
                                                                    (case
                                                                    pv11_list_t_149
                                                                    (lam pv11_list_h_146
                                                                    (lam pv11_list_t_147
                                                                    (error)))
                                                                    [(lam link_fields_cached_contract_datum_1_80
                                                                    [(lam WS_X_uw_8_81
                                                                    [(lam WS_Y_uw_14_82
                                                                    [(lam WS_X_84
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 10)
                                                                    WS_X_84]
                                                                    (con unit ())
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 20)
                                                                    [(builtin addInteger)
                                                                    WS_X_84
                                                                    WS_Y_uw_14_82]]
                                                                    (con unit ())
                                                                    (error))))
                                                                    [(builtin addInteger)
                                                                    WS_X_uw_8_81
                                                                    (con integer 1)]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_fields_cached_contract_datum_1_80]]]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    link_fields_cached_contract_datum_1_80]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_148]]])))
                                                                    (error)))))))))))
                                                                    [(force
                                                                    (builtin headList))
                                                                    v3_shape_tail_66_59]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_66_59]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    pv11_pair_b_139]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    pv11_pair_b_139]]))))))))
                                                                    (error))))
                                                                 (error))))))))))))))))
                                   (error)))
                                [(force (builtin headList)) pv11_list_t_165]]))
                          (error))))
                    (error)))))))))
     (lam ctx_168
       [f_chooseData_166
         ctx_168
         (con bool True)
         (con bool False)
         (con bool False)
         (con bool False)
         (con bool False)])])
  (force (builtin chooseData))])