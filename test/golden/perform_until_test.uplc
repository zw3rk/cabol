(program 1.1.0
[(lam f_chooseData_164
   [(lam factor_165
      (lam ctx_0
        (case
          [factor_165 ctx_0]
          (error)
          (case
            [(builtin unConstrData) ctx_0]
            (lam pv11_pair_a_142
              (lam pv11_pair_b_143
                (case
                  [(builtin equalsInteger) pv11_pair_a_142 (con integer 0)]
                  (error)
                  (case
                    pv11_pair_b_143
                    (lam pv11_list_h_162
                      (lam pv11_list_t_163
                        (case
                          pv11_list_t_163
                          (lam pv11_list_h_160
                            (lam pv11_list_t_161
                              [(lam v3redeemer_12
                                 (case
                                   pv11_list_t_161
                                   (lam pv11_list_h_158
                                     (lam pv11_list_t_159
                                       (case
                                         pv11_list_t_159
                                         (lam pv11_list_h_156
                                           (lam pv11_list_t_157 (error)))
                                         (case
                                           [factor_165 pv11_list_h_162]
                                           (error)
                                           (case
                                             [(builtin unConstrData)
                                               pv11_list_h_162]
                                             (lam pv11_pair_a_140
                                               (lam pv11_pair_b_141
                                                 (case
                                                   [(builtin equalsInteger)
                                                     pv11_pair_a_140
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
                                                           pv11_pair_b_141]]]
                                                     (error)
                                                     (case
                                                       [factor_165
                                                         pv11_list_h_158]
                                                       (error)
                                                       (case
                                                         [(builtin unConstrData)
                                                           pv11_list_h_158]
                                                         (lam pv11_pair_a_138
                                                           (lam pv11_pair_b_139
                                                             (case
                                                               [(builtin equalsInteger)
                                                                 pv11_pair_a_138
                                                                 (con integer 1)]
                                                               (error)
                                                               (case
                                                                 pv11_pair_b_139
                                                                 (lam pv11_list_h_154
                                                                   (lam pv11_list_t_155
                                                                    (case
                                                                    pv11_list_t_155
                                                                    (lam pv11_list_h_152
                                                                    (lam pv11_list_t_153
                                                                    (case
                                                                    pv11_list_t_153
                                                                    (lam pv11_list_h_150
                                                                    (lam pv11_list_t_151
                                                                    (error)))
                                                                    (case
                                                                    [factor_165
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
                                                                    [(lam v3_shape_tail_43_59
                                                                    [(lam v3_pay_txid_29_60
                                                                    [(lam v3_shape_tail_44_61
                                                                    [(lam v3_pay_idx_30_62
                                                                    (case
                                                                    v3_shape_tail_44_61
                                                                    (lam pv11_list_h_148
                                                                    (lam pv11_list_t_149
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_164
                                                                    v3_pay_txid_29_60
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_164
                                                                    v3_pay_idx_30_62
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    (case
                                                                    [factor_165
                                                                    pv11_list_h_152]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_152]
                                                                    (lam pv11_pair_a_134
                                                                    (lam pv11_pair_b_135
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_134
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_135
                                                                    (lam pv11_list_h_146
                                                                    (lam pv11_list_t_147
                                                                    (case
                                                                    pv11_list_t_147
                                                                    (lam pv11_list_h_144
                                                                    (lam pv11_list_t_145
                                                                    (error)))
                                                                    [(lam f_78
                                                                    [(lam x_79
                                                                    [f_78
                                                                    (lam v_80
                                                                    [x_79
                                                                    x_79
                                                                    v_80])])
                                                                    (lam x_81
                                                                    [f_78
                                                                    (lam v_82
                                                                    [x_81
                                                                    x_81
                                                                    v_82])])])
                                                                    (lam self_2_83
                                                                    (lam COUNTER_84
                                                                    (lam TOTAL_85
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_146]]]]
                                                                    COUNTER_84]
                                                                    [(lam add_result_10_89
                                                                    [self_2_83
                                                                    add_result_10_89
                                                                    [(builtin addInteger)
                                                                    TOTAL_85
                                                                    add_result_10_89]])
                                                                    [(builtin addInteger)
                                                                    COUNTER_84
                                                                    (con integer 1)]]
                                                                    (con unit ())))))
                                                                    (con integer 0)
                                                                    (con integer 0)])))
                                                                    (error)))))))))))
                                                                    [(force
                                                                    (builtin headList))
                                                                    v3_shape_tail_43_59]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_43_59]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    pv11_pair_b_137]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    pv11_pair_b_137]]))))))))
                                                                    (error))))
                                                                 (error))))))))))))))))
                                   (error)))
                                [(force (builtin headList)) pv11_list_t_163]]))
                          (error))))
                    (error)))))))))
     (lam ctx_166
       [f_chooseData_164
         ctx_166
         (con bool True)
         (con bool False)
         (con bool False)
         (con bool False)
         (con bool False)])])
  (force (builtin chooseData))])