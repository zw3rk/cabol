(program 1.1.0
[(lam f_chooseData_163
   [(lam factor_164
      (lam ctx_0
        (case
          [factor_164 ctx_0]
          (error)
          (case
            [(builtin unConstrData) ctx_0]
            (lam pv11_pair_a_141
              (lam pv11_pair_b_142
                (case
                  [(builtin equalsInteger) pv11_pair_a_141 (con integer 0)]
                  (error)
                  (case
                    pv11_pair_b_142
                    (lam pv11_list_h_161
                      (lam pv11_list_t_162
                        (case
                          pv11_list_t_162
                          (lam pv11_list_h_159
                            (lam pv11_list_t_160
                              [(lam SPEND_REDEEMER_12
                                 (case
                                   pv11_list_t_160
                                   (lam pv11_list_h_157
                                     (lam pv11_list_t_158
                                       (case
                                         pv11_list_t_158
                                         (lam pv11_list_h_155
                                           (lam pv11_list_t_156 (error)))
                                         (case
                                           [factor_164 pv11_list_h_161]
                                           (error)
                                           (case
                                             [(builtin unConstrData)
                                               pv11_list_h_161]
                                             (lam pv11_pair_a_139
                                               (lam pv11_pair_b_140
                                                 (case
                                                   [(builtin equalsInteger)
                                                     pv11_pair_a_139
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
                                                           pv11_pair_b_140]]]
                                                     (error)
                                                     (case
                                                       [factor_164
                                                         pv11_list_h_157]
                                                       (error)
                                                       (case
                                                         [(builtin unConstrData)
                                                           pv11_list_h_157]
                                                         (lam pv11_pair_a_137
                                                           (lam pv11_pair_b_138
                                                             (case
                                                               [(builtin equalsInteger)
                                                                 pv11_pair_a_137
                                                                 (con integer 1)]
                                                               (error)
                                                               (case
                                                                 pv11_pair_b_138
                                                                 (lam pv11_list_h_153
                                                                   (lam pv11_list_t_154
                                                                    (case
                                                                    pv11_list_t_154
                                                                    (lam pv11_list_h_151
                                                                    (lam pv11_list_t_152
                                                                    (case
                                                                    pv11_list_t_152
                                                                    (lam pv11_list_h_149
                                                                    (lam pv11_list_t_150
                                                                    (error)))
                                                                    (case
                                                                    [factor_164
                                                                    pv11_list_h_153]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_153]
                                                                    (lam pv11_pair_a_135
                                                                    (lam pv11_pair_b_136
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_135
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_54_59
                                                                    [(lam v3_pay_txid_40_60
                                                                    [(lam v3_shape_tail_55_61
                                                                    [(lam v3_pay_idx_41_62
                                                                    (case
                                                                    v3_shape_tail_55_61
                                                                    (lam pv11_list_h_147
                                                                    (lam pv11_list_t_148
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_163
                                                                    v3_pay_txid_40_60
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_163
                                                                    v3_pay_idx_41_62
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    (case
                                                                    [factor_164
                                                                    pv11_list_h_151]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_151]
                                                                    (lam pv11_pair_a_133
                                                                    (lam pv11_pair_b_134
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_133
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_134
                                                                    (lam pv11_list_h_145
                                                                    (lam pv11_list_t_146
                                                                    (case
                                                                    pv11_list_t_146
                                                                    (lam pv11_list_h_143
                                                                    (lam pv11_list_t_144
                                                                    (error)))
                                                                    [(lam link_fields_cached_spend_datum_1_80
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_fields_cached_spend_datum_1_80]]]
                                                                    [(builtin addInteger)
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    link_fields_cached_spend_datum_1_80]]
                                                                    (con integer 5)]]
                                                                    (con unit ())
                                                                    (error)))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_145]]])))
                                                                    (error)))))))))))
                                                                    [(force
                                                                    (builtin headList))
                                                                    v3_shape_tail_54_59]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_54_59]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    pv11_pair_b_136]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    pv11_pair_b_136]]))))))))
                                                                    (error))))
                                                                 (error))))))))))))))))
                                   (error)))
                                [(force (builtin headList)) pv11_list_t_162]]))
                          (error))))
                    (error)))))))))
     (lam ctx_165
       [f_chooseData_163
         ctx_165
         (con bool True)
         (con bool False)
         (con bool False)
         (con bool False)
         (con bool False)])])
  (force (builtin chooseData))])