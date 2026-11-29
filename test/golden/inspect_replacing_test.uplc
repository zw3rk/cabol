(program 1.1.0
[(lam f_chooseData_173
   [(lam factor_174
      (lam ctx_0
        (case
          [factor_174 ctx_0]
          (error)
          (case
            [(builtin unConstrData) ctx_0]
            (lam pv11_pair_a_153
              (lam pv11_pair_b_154
                (case
                  [(builtin equalsInteger) pv11_pair_a_153 (con integer 0)]
                  (error)
                  (case
                    pv11_pair_b_154
                    (lam pv11_list_h_171
                      (lam pv11_list_t_172
                        (case
                          pv11_list_t_172
                          (lam pv11_list_h_169
                            (lam pv11_list_t_170
                              [(lam D_REDEEMER_12
                                 (case
                                   pv11_list_t_170
                                   (lam pv11_list_h_167
                                     (lam pv11_list_t_168
                                       (case
                                         pv11_list_t_168
                                         (lam pv11_list_h_165
                                           (lam pv11_list_t_166 (error)))
                                         (case
                                           [factor_174 pv11_list_h_171]
                                           (error)
                                           (case
                                             [(builtin unConstrData)
                                               pv11_list_h_171]
                                             (lam pv11_pair_a_151
                                               (lam pv11_pair_b_152
                                                 (case
                                                   [(builtin equalsInteger)
                                                     pv11_pair_a_151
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
                                                           pv11_pair_b_152]]]
                                                     (error)
                                                     (case
                                                       [factor_174
                                                         pv11_list_h_167]
                                                       (error)
                                                       (case
                                                         [(builtin unConstrData)
                                                           pv11_list_h_167]
                                                         (lam pv11_pair_a_149
                                                           (lam pv11_pair_b_150
                                                             (case
                                                               [(builtin equalsInteger)
                                                                 pv11_pair_a_149
                                                                 (con integer 1)]
                                                               (error)
                                                               (case
                                                                 pv11_pair_b_150
                                                                 (lam pv11_list_h_163
                                                                   (lam pv11_list_t_164
                                                                    (case
                                                                    pv11_list_t_164
                                                                    (lam pv11_list_h_161
                                                                    (lam pv11_list_t_162
                                                                    (case
                                                                    pv11_list_t_162
                                                                    (lam pv11_list_h_159
                                                                    (lam pv11_list_t_160
                                                                    (error)))
                                                                    (case
                                                                    [factor_174
                                                                    pv11_list_h_163]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_163]
                                                                    (lam pv11_pair_a_147
                                                                    (lam pv11_pair_b_148
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_147
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_73_59
                                                                    [(lam v3_pay_txid_59_60
                                                                    [(lam v3_shape_tail_74_61
                                                                    [(lam v3_pay_idx_60_62
                                                                    (case
                                                                    v3_shape_tail_74_61
                                                                    (lam pv11_list_h_157
                                                                    (lam pv11_list_t_158
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_173
                                                                    v3_pay_txid_59_60
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_173
                                                                    v3_pay_idx_60_62
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    [(lam v3_maybe_ignore_unit_41_84
                                                                    [(lam pat_len_6_86
                                                                    (case
                                                                    [(builtin equalsByteString)
                                                                    [(lam f_87
                                                                    [(lam x_88
                                                                    [f_87
                                                                    (lam v_89
                                                                    [x_88
                                                                    x_88
                                                                    v_89])])
                                                                    (lam x_90
                                                                    [f_87
                                                                    (lam v_91
                                                                    [x_90
                                                                    x_90
                                                                    v_91])])])
                                                                    (lam self_1_92
                                                                    (lam pos_3_93
                                                                    (lam result_4_94
                                                                    [(lam remaining_9_95
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    remaining_9_95
                                                                    pat_len_6_86]
                                                                    (case
                                                                    [(builtin equalsByteString)
                                                                    [(builtin sliceByteString)
                                                                    pos_3_93
                                                                    pat_len_6_86
                                                                    (con bytestring #41424341424341424341)]
                                                                    (con bytestring #41)]
                                                                    [self_1_92
                                                                    [(builtin addInteger)
                                                                    pos_3_93
                                                                    (con integer 1)]
                                                                    [(builtin appendByteString)
                                                                    result_4_94
                                                                    [(builtin sliceByteString)
                                                                    pos_3_93
                                                                    (con integer 1)
                                                                    (con bytestring #41424341424341424341)]]]
                                                                    [self_1_92
                                                                    [(builtin addInteger)
                                                                    pos_3_93
                                                                    pat_len_6_86]
                                                                    [(builtin appendByteString)
                                                                    result_4_94
                                                                    (con bytestring #58)]])
                                                                    [(builtin appendByteString)
                                                                    result_4_94
                                                                    [(builtin sliceByteString)
                                                                    pos_3_93
                                                                    remaining_9_95
                                                                    (con bytestring #41424341424341424341)]]))
                                                                    [(builtin subtractInteger)
                                                                    [(builtin lengthOfByteString)
                                                                    (con bytestring #41424341424341424341)]
                                                                    pos_3_93]])))
                                                                    (con integer 0)
                                                                    (con bytestring #)]
                                                                    (con bytestring #58424358424358424358)]
                                                                    (error)
                                                                    (con unit ())))
                                                                    [(builtin lengthOfByteString)
                                                                    (con bytestring #41)]])
                                                                    (case
                                                                    [factor_174
                                                                    pv11_list_h_161]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_161]
                                                                    (lam pv11_pair_a_145
                                                                    (lam pv11_pair_b_146
                                                                    (case
                                                                    pv11_pair_b_146
                                                                    (lam pv11_list_h_155
                                                                    (lam pv11_list_t_156
                                                                    (case
                                                                    [(force
                                                                    (builtin nullList))
                                                                    pv11_list_t_156]
                                                                    (error)
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_145
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (con unit ())))))
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_145
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))))))]))))
                                                                    [(force
                                                                    (builtin headList))
                                                                    v3_shape_tail_73_59]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_73_59]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    pv11_pair_b_148]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    pv11_pair_b_148]]))))))))
                                                                    (error))))
                                                                 (error))))))))))))))))
                                   (error)))
                                [(force (builtin headList)) pv11_list_t_172]]))
                          (error))))
                    (error)))))))))
     (lam ctx_175
       [f_chooseData_173
         ctx_175
         (con bool True)
         (con bool False)
         (con bool False)
         (con bool False)
         (con bool False)])])
  (force (builtin chooseData))])