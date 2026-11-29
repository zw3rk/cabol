(program 1.1.0
[(lam f_headList_191
   [(lam f_tailList_192
      [(lam f_chooseData_193
         [(lam factor_194
            (lam ctx_0
              (case
                [factor_194 ctx_0]
                (error)
                (case
                  [(builtin unConstrData) ctx_0]
                  (lam pv11_pair_a_169
                    (lam pv11_pair_b_170
                      (case
                        [(builtin equalsInteger)
                          pv11_pair_a_169
                          (con integer 0)]
                        (error)
                        (case
                          pv11_pair_b_170
                          (lam pv11_list_h_189
                            (lam pv11_list_t_190
                              (case
                                pv11_list_t_190
                                (lam pv11_list_h_187
                                  (lam pv11_list_t_188
                                    [(lam META_REDEEMER_13
                                       (case
                                         pv11_list_t_188
                                         (lam pv11_list_h_185
                                           (lam pv11_list_t_186
                                             (case
                                               pv11_list_t_186
                                               (lam pv11_list_h_183
                                                 (lam pv11_list_t_184 (error)))
                                               (case
                                                 [factor_194 pv11_list_h_189]
                                                 (error)
                                                 (case
                                                   [(builtin unConstrData)
                                                     pv11_list_h_189]
                                                   (lam pv11_pair_a_167
                                                     (lam pv11_pair_b_168
                                                       (case
                                                         [(builtin equalsInteger)
                                                           pv11_pair_a_167
                                                           (con integer 0)]
                                                         (error)
                                                         (case
                                                           [(force
                                                              (builtin nullList))
                                                             [f_tailList_192
                                                               [(force
                                                                  (builtin dropList))
                                                                 (con integer 15)
                                                                 pv11_pair_b_168]]]
                                                           (error)
                                                           (case
                                                             [factor_194
                                                               pv11_list_h_185]
                                                             (error)
                                                             (case
                                                               [(builtin unConstrData)
                                                                 pv11_list_h_185]
                                                               (lam pv11_pair_a_165
                                                                 (lam pv11_pair_b_166
                                                                   (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_165
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_166
                                                                    (lam pv11_list_h_181
                                                                    (lam pv11_list_t_182
                                                                    (case
                                                                    pv11_list_t_182
                                                                    (lam pv11_list_h_179
                                                                    (lam pv11_list_t_180
                                                                    (case
                                                                    pv11_list_t_180
                                                                    (lam pv11_list_h_177
                                                                    (lam pv11_list_t_178
                                                                    (error)))
                                                                    (case
                                                                    [factor_194
                                                                    pv11_list_h_181]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_181]
                                                                    (lam pv11_pair_a_163
                                                                    (lam pv11_pair_b_164
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_163
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_97_60
                                                                    [(lam v3_pay_txid_83_61
                                                                    [(lam v3_shape_tail_98_62
                                                                    [(lam v3_pay_idx_84_63
                                                                    (case
                                                                    v3_shape_tail_98_62
                                                                    (lam pv11_list_h_175
                                                                    (lam pv11_list_t_176
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_193
                                                                    v3_pay_txid_83_61
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_193
                                                                    v3_pay_idx_84_63
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    (case
                                                                    [factor_194
                                                                    pv11_list_h_179]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_179]
                                                                    (lam pv11_pair_a_161
                                                                    (lam pv11_pair_b_162
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_161
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_162
                                                                    (lam pv11_list_h_173
                                                                    (lam pv11_list_t_174
                                                                    (case
                                                                    pv11_list_t_174
                                                                    (lam pv11_list_h_171
                                                                    (lam pv11_list_t_172
                                                                    (error)))
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam f_112
                                                                    [(lam x_113
                                                                    [f_112
                                                                    (lam v_114
                                                                    [x_113
                                                                    x_113
                                                                    v_114])])
                                                                    (lam x_115
                                                                    [f_112
                                                                    (lam v_116
                                                                    [x_115
                                                                    x_115
                                                                    v_116])])])
                                                                    (lam contains_rec_109
                                                                    (lam elem_110
                                                                    (lam lst_111
                                                                    (case
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lst_111]
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    elem_110
                                                                    [f_headList_191
                                                                    lst_111]]
                                                                    [contains_rec_109
                                                                    elem_110
                                                                    [f_tailList_192
                                                                    lst_111]]
                                                                    (con bool True))
                                                                    (con bool False)))))
                                                                    [f_headList_191
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_173]]]
                                                                    [(builtin unListData)
                                                                    [f_headList_191
                                                                    [f_tailList_192
                                                                    [(force
                                                                    (builtin dropList))
                                                                    (con integer 7)
                                                                    pv11_pair_b_168]]]]]
                                                                    (delay
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    [f_headList_191
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    [f_headList_191
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    [f_headList_191
                                                                    [(builtin unListData)
                                                                    [f_headList_191
                                                                    [f_tailList_192
                                                                    [f_tailList_192
                                                                    pv11_pair_b_168]]]]]]]]]]]]
                                                                    (lam pv11_pair_a_159
                                                                    (lam pv11_pair_b_160
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_159
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_headList_191
                                                                    pv11_pair_b_160]
                                                                    [(builtin bData)
                                                                    (con bytestring #decafdecafdecafdecafdecafdecafdecafdecafdecafdecafdecaff)]]
                                                                    (error)
                                                                    (con unit ())))))))
                                                                    (delay
                                                                    (error))]))))
                                                                    (error)))))))))))
                                                                    [f_headList_191
                                                                    v3_shape_tail_97_60]])
                                                                    [f_tailList_192
                                                                    v3_shape_tail_97_60]])
                                                                    [f_headList_191
                                                                    pv11_pair_b_164]])
                                                                    [f_tailList_192
                                                                    pv11_pair_b_164]]))))))))
                                                                    (error))))
                                                                    (error))))))))))))))))
                                         (error)))
                                      [f_headList_191 pv11_list_t_190]]))
                                (error))))
                          (error)))))))))
           (lam ctx_195
             [f_chooseData_193
               ctx_195
               (con bool True)
               (con bool False)
               (con bool False)
               (con bool False)
               (con bool False)])])
        (force (builtin chooseData))])
     (force (builtin tailList))])
  (force (builtin headList))])