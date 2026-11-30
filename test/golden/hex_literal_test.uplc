(program 1.1.0
[(lam f_chooseData_156
   [(lam factor_157
      (lam ctx_0
        (case
          [factor_157 ctx_0]
          (error)
          (case
            [(builtin unConstrData) ctx_0]
            (lam pv11_pair_a_134
              (lam pv11_pair_b_135
                (case
                  [(builtin equalsInteger) pv11_pair_a_134 (con integer 0)]
                  (error)
                  (case
                    pv11_pair_b_135
                    (lam pv11_list_h_154
                      (lam pv11_list_t_155
                        (case
                          pv11_list_t_155
                          (lam pv11_list_h_152
                            (lam pv11_list_t_153
                              [(lam D_REDEEMER_12
                                 (case
                                   pv11_list_t_153
                                   (lam pv11_list_h_150
                                     (lam pv11_list_t_151
                                       (case
                                         pv11_list_t_151
                                         (lam pv11_list_h_148
                                           (lam pv11_list_t_149 (error)))
                                         (case
                                           [factor_157 pv11_list_h_154]
                                           (error)
                                           (case
                                             [(builtin unConstrData)
                                               pv11_list_h_154]
                                             (lam pv11_pair_a_132
                                               (lam pv11_pair_b_133
                                                 (case
                                                   [(builtin equalsInteger)
                                                     pv11_pair_a_132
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
                                                           pv11_pair_b_133]]]
                                                     (error)
                                                     (case
                                                       [factor_157
                                                         pv11_list_h_150]
                                                       (error)
                                                       (case
                                                         [(builtin unConstrData)
                                                           pv11_list_h_150]
                                                         (lam pv11_pair_a_130
                                                           (lam pv11_pair_b_131
                                                             (case
                                                               [(builtin equalsInteger)
                                                                 pv11_pair_a_130
                                                                 (con integer 1)]
                                                               (error)
                                                               (case
                                                                 pv11_pair_b_131
                                                                 (lam pv11_list_h_146
                                                                   (lam pv11_list_t_147
                                                                    (case
                                                                    pv11_list_t_147
                                                                    (lam pv11_list_h_144
                                                                    (lam pv11_list_t_145
                                                                    (case
                                                                    pv11_list_t_145
                                                                    (lam pv11_list_h_142
                                                                    (lam pv11_list_t_143
                                                                    (error)))
                                                                    (case
                                                                    [factor_157
                                                                    pv11_list_h_146]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_146]
                                                                    (lam pv11_pair_a_128
                                                                    (lam pv11_pair_b_129
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_128
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_43_59
                                                                    [(lam v3_pay_txid_29_60
                                                                    [(lam v3_shape_tail_44_61
                                                                    [(lam v3_pay_idx_30_62
                                                                    (case
                                                                    v3_shape_tail_44_61
                                                                    (lam pv11_list_h_140
                                                                    (lam pv11_list_t_141
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_156
                                                                    v3_pay_txid_29_60
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_156
                                                                    v3_pay_idx_30_62
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    (case
                                                                    [factor_157
                                                                    pv11_list_h_144]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_144]
                                                                    (lam pv11_pair_a_126
                                                                    (lam pv11_pair_b_127
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_126
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_127
                                                                    (lam pv11_list_h_138
                                                                    (lam pv11_list_t_139
                                                                    (case
                                                                    pv11_list_t_139
                                                                    (lam pv11_list_h_136
                                                                    (lam pv11_list_t_137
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
                                                                    pv11_list_h_138]]]]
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
                                                                    v3_shape_tail_43_59]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_43_59]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    pv11_pair_b_129]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    pv11_pair_b_129]]))))))))
                                                                    (error))))
                                                                 (error))))))))))))))))
                                   (error)))
                                [(force (builtin headList)) pv11_list_t_155]]))
                          (error))))
                    (error)))))))))
     (lam ctx_158
       [f_chooseData_156
         ctx_158
         (con bool True)
         (con bool False)
         (con bool False)
         (con bool False)
         (con bool False)])])
  (force (builtin chooseData))])