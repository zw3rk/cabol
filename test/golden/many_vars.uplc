(program 1.1.0
[(lam f_headList_176
   [(lam f_tailList_177
      [(lam f_chooseData_178
         [(lam factor_179
            (lam ctx_0
              (case
                [factor_179 ctx_0]
                (error)
                (case
                  [(builtin unConstrData) ctx_0]
                  (lam pv11_pair_a_154
                    (lam pv11_pair_b_155
                      (case
                        [(builtin equalsInteger)
                          pv11_pair_a_154
                          (con integer 0)]
                        (error)
                        (case
                          pv11_pair_b_155
                          (lam pv11_list_h_174
                            (lam pv11_list_t_175
                              (case
                                pv11_list_t_175
                                (lam pv11_list_h_172
                                  (lam pv11_list_t_173
                                    [(lam v3redeemer_12
                                       (case
                                         pv11_list_t_173
                                         (lam pv11_list_h_170
                                           (lam pv11_list_t_171
                                             (case
                                               pv11_list_t_171
                                               (lam pv11_list_h_168
                                                 (lam pv11_list_t_169 (error)))
                                               (case
                                                 [factor_179 pv11_list_h_174]
                                                 (error)
                                                 (case
                                                   [(builtin unConstrData)
                                                     pv11_list_h_174]
                                                   (lam pv11_pair_a_152
                                                     (lam pv11_pair_b_153
                                                       (case
                                                         [(builtin equalsInteger)
                                                           pv11_pair_a_152
                                                           (con integer 0)]
                                                         (error)
                                                         (case
                                                           [(force
                                                              (builtin nullList))
                                                             [f_tailList_177
                                                               [(force
                                                                  (builtin dropList))
                                                                 (con integer 15)
                                                                 pv11_pair_b_153]]]
                                                           (error)
                                                           (case
                                                             [factor_179
                                                               pv11_list_h_170]
                                                             (error)
                                                             (case
                                                               [(builtin unConstrData)
                                                                 pv11_list_h_170]
                                                               (lam pv11_pair_a_150
                                                                 (lam pv11_pair_b_151
                                                                   (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_150
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_151
                                                                    (lam pv11_list_h_166
                                                                    (lam pv11_list_t_167
                                                                    (case
                                                                    pv11_list_t_167
                                                                    (lam pv11_list_h_164
                                                                    (lam pv11_list_t_165
                                                                    (case
                                                                    pv11_list_t_165
                                                                    (lam pv11_list_h_162
                                                                    (lam pv11_list_t_163
                                                                    (error)))
                                                                    (case
                                                                    [factor_179
                                                                    pv11_list_h_166]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_166]
                                                                    (lam pv11_pair_a_148
                                                                    (lam pv11_pair_b_149
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_148
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_86_59
                                                                    [(lam v3_pay_txid_72_60
                                                                    [(lam v3_shape_tail_87_61
                                                                    [(lam v3_pay_idx_73_62
                                                                    (case
                                                                    v3_shape_tail_87_61
                                                                    (lam pv11_list_h_160
                                                                    (lam pv11_list_t_161
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_178
                                                                    v3_pay_txid_72_60
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_178
                                                                    v3_pay_idx_73_62
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    (case
                                                                    [factor_179
                                                                    pv11_list_h_164]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_164]
                                                                    (lam pv11_pair_a_146
                                                                    (lam pv11_pair_b_147
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_146
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_147
                                                                    (lam pv11_list_h_158
                                                                    (lam pv11_list_t_159
                                                                    (case
                                                                    pv11_list_t_159
                                                                    (lam pv11_list_h_156
                                                                    (lam pv11_list_t_157
                                                                    (error)))
                                                                    [(lam link_fields_cached_contract_datum_1_80
                                                                    [(lam WS_FIELD1_uw_8_81
                                                                    [(lam WS_FIELD2_uw_14_82
                                                                    [(lam WS_FIELD3_uw_22_83
                                                                    [(lam WS_FIELD2_87
                                                                    [(lam WS_FIELD3_89
                                                                    [(lam WS_FIELD1_91
                                                                    [(lam WS_FIELD2_93
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    WS_FIELD2_93
                                                                    WS_FIELD1_91]
                                                                    (con unit ())
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin addInteger)
                                                                    WS_FIELD3_89
                                                                    WS_FIELD1_91]
                                                                    WS_FIELD2_93]
                                                                    (con unit ())
                                                                    (error))))
                                                                    [(builtin addInteger)
                                                                    WS_FIELD2_87
                                                                    WS_FIELD3_89]])
                                                                    [(builtin addInteger)
                                                                    [(builtin addInteger)
                                                                    WS_FIELD1_uw_8_81
                                                                    (con integer 1)]
                                                                    WS_FIELD2_87]])
                                                                    [(builtin addInteger)
                                                                    WS_FIELD3_uw_22_83
                                                                    (con integer 3)]])
                                                                    [(builtin addInteger)
                                                                    WS_FIELD2_uw_14_82
                                                                    (con integer 2)]])
                                                                    [(builtin unIData)
                                                                    [f_headList_176
                                                                    [f_tailList_177
                                                                    [f_tailList_177
                                                                    link_fields_cached_contract_datum_1_80]]]]])
                                                                    [(builtin unIData)
                                                                    [f_headList_176
                                                                    [f_tailList_177
                                                                    link_fields_cached_contract_datum_1_80]]]])
                                                                    [(builtin unIData)
                                                                    [f_headList_176
                                                                    link_fields_cached_contract_datum_1_80]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_158]]])))
                                                                    (error)))))))))))
                                                                    [f_headList_176
                                                                    v3_shape_tail_86_59]])
                                                                    [f_tailList_177
                                                                    v3_shape_tail_86_59]])
                                                                    [f_headList_176
                                                                    pv11_pair_b_149]])
                                                                    [f_tailList_177
                                                                    pv11_pair_b_149]]))))))))
                                                                    (error))))
                                                                    (error))))))))))))))))
                                         (error)))
                                      [f_headList_176 pv11_list_t_175]]))
                                (error))))
                          (error)))))))))
           (lam ctx_180
             [f_chooseData_178
               ctx_180
               (con bool True)
               (con bool False)
               (con bool False)
               (con bool False)
               (con bool False)])])
        (force (builtin chooseData))])
     (force (builtin tailList))])
  (force (builtin headList))])