(program 1.1.0
[(lam f_tailList_160
   [(lam f_chooseData_161
      [(lam factor_162
         (lam ctx_0
           (case
             [factor_162 ctx_0]
             (error)
             (case
               [(builtin unConstrData) ctx_0]
               (lam pv11_pair_a_140
                 (lam pv11_pair_b_141
                   (case
                     [(builtin equalsInteger) pv11_pair_a_140 (con integer 0)]
                     (error)
                     (case
                       pv11_pair_b_141
                       (lam pv11_list_h_158
                         (lam pv11_list_t_159
                           (case
                             pv11_list_t_159
                             (lam pv11_list_h_156
                               (lam pv11_list_t_157
                                 (case
                                   pv11_list_t_157
                                   (lam pv11_list_h_154
                                     (lam pv11_list_t_155
                                       (case
                                         pv11_list_t_155
                                         (lam pv11_list_h_152
                                           (lam pv11_list_t_153 (error)))
                                         (case
                                           [factor_162 pv11_list_h_158]
                                           (error)
                                           (case
                                             [(builtin unConstrData)
                                               pv11_list_h_158]
                                             (lam pv11_pair_a_138
                                               (lam pv11_pair_b_139
                                                 (case
                                                   [(builtin equalsInteger)
                                                     pv11_pair_a_138
                                                     (con integer 0)]
                                                   (error)
                                                   (case
                                                     [(force
                                                        (builtin nullList))
                                                       [f_tailList_160
                                                         [(force
                                                            (builtin dropList))
                                                           (con integer 15)
                                                           pv11_pair_b_139]]]
                                                     (error)
                                                     (case
                                                       [factor_162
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
                                                                 (con integer 1)]
                                                               (error)
                                                               (case
                                                                 pv11_pair_b_137
                                                                 (lam pv11_list_h_150
                                                                   (lam pv11_list_t_151
                                                                    (case
                                                                    pv11_list_t_151
                                                                    (lam pv11_list_h_148
                                                                    (lam pv11_list_t_149
                                                                    (case
                                                                    pv11_list_t_149
                                                                    (lam pv11_list_h_146
                                                                    (lam pv11_list_t_147
                                                                    (error)))
                                                                    (case
                                                                    [factor_162
                                                                    pv11_list_h_150]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_150]
                                                                    (lam pv11_pair_a_134
                                                                    (lam pv11_pair_b_135
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_134
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_59_59
                                                                    [(lam v3_pay_txid_45_60
                                                                    [(lam v3_shape_tail_60_61
                                                                    [(lam v3_pay_idx_46_62
                                                                    (case
                                                                    v3_shape_tail_60_61
                                                                    (lam pv11_list_h_144
                                                                    (lam pv11_list_t_145
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_161
                                                                    v3_pay_txid_45_60
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_161
                                                                    v3_pay_idx_46_62
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    [(lam v3_maybe_ignore_unit_27_84
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [f_tailList_160
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(builtin unListData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [f_tailList_160
                                                                    [f_tailList_160
                                                                    pv11_pair_b_139]]]]]]]]]
                                                                    pv11_list_h_156]
                                                                    (error)
                                                                    (con unit ())))
                                                                    (case
                                                                    [factor_162
                                                                    pv11_list_h_148]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_148]
                                                                    (lam pv11_pair_a_132
                                                                    (lam pv11_pair_b_133
                                                                    (case
                                                                    pv11_pair_b_133
                                                                    (lam pv11_list_h_142
                                                                    (lam pv11_list_t_143
                                                                    (case
                                                                    [(force
                                                                    (builtin nullList))
                                                                    pv11_list_t_143]
                                                                    (error)
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_132
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (con unit ())))))
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_132
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))))))]))))
                                                                    [(force
                                                                    (builtin headList))
                                                                    v3_shape_tail_59_59]])
                                                                    [f_tailList_160
                                                                    v3_shape_tail_59_59]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    pv11_pair_b_135]])
                                                                    [f_tailList_160
                                                                    pv11_pair_b_135]]))))))))
                                                                    (error))))
                                                                 (error))))))))))))))))
                                   (error))))
                             (error))))
                       (error)))))))))
        (lam ctx_163
          [f_chooseData_161
            ctx_163
            (con bool True)
            (con bool False)
            (con bool False)
            (con bool False)
            (con bool False)])])
     (force (builtin chooseData))])
  (force (builtin tailList))])