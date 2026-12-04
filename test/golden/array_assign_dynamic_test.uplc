(program 1.1.0
[(lam f_tailList_202
   [(lam f_chooseData_203
      [(lam factor_204
         [(lam Z_168
            (lam ctx_0
              (case
                [factor_204 ctx_0]
                (error)
                (case
                  [(builtin unConstrData) ctx_0]
                  (lam pv11_pair_a_182
                    (lam pv11_pair_b_183
                      (case
                        [(builtin equalsInteger)
                          pv11_pair_a_182
                          (con integer 0)]
                        (error)
                        (case
                          pv11_pair_b_183
                          (lam pv11_list_h_200
                            (lam pv11_list_t_201
                              (case
                                pv11_list_t_201
                                (lam pv11_list_h_198
                                  (lam pv11_list_t_199
                                    [(lam D_REDEEMER_24
                                       (case
                                         pv11_list_t_199
                                         (lam pv11_list_h_196
                                           (lam pv11_list_t_197
                                             (case
                                               pv11_list_t_197
                                               (lam pv11_list_h_194
                                                 (lam pv11_list_t_195 (error)))
                                               (case
                                                 [factor_204 pv11_list_h_200]
                                                 (error)
                                                 (case
                                                   [(builtin unConstrData)
                                                     pv11_list_h_200]
                                                   (lam pv11_pair_a_180
                                                     (lam pv11_pair_b_181
                                                       (case
                                                         [(builtin equalsInteger)
                                                           pv11_pair_a_180
                                                           (con integer 0)]
                                                         (error)
                                                         (case
                                                           [(force
                                                              (builtin nullList))
                                                             [f_tailList_202
                                                               [(force
                                                                  (builtin dropList))
                                                                 (con integer 15)
                                                                 pv11_pair_b_181]]]
                                                           (error)
                                                           (case
                                                             [factor_204
                                                               pv11_list_h_196]
                                                             (error)
                                                             (case
                                                               [(builtin unConstrData)
                                                                 pv11_list_h_196]
                                                               (lam pv11_pair_a_178
                                                                 (lam pv11_pair_b_179
                                                                   (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_178
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_179
                                                                    (lam pv11_list_h_192
                                                                    (lam pv11_list_t_193
                                                                    (case
                                                                    pv11_list_t_193
                                                                    (lam pv11_list_h_190
                                                                    (lam pv11_list_t_191
                                                                    (case
                                                                    pv11_list_t_191
                                                                    (lam pv11_list_h_188
                                                                    (lam pv11_list_t_189
                                                                    (error)))
                                                                    (case
                                                                    [factor_204
                                                                    pv11_list_h_192]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_192]
                                                                    (lam pv11_pair_a_176
                                                                    (lam pv11_pair_b_177
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_176
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_101_71
                                                                    [(lam v3_pay_txid_87_72
                                                                    [(lam v3_shape_tail_102_73
                                                                    [(lam v3_pay_idx_88_74
                                                                    (case
                                                                    v3_shape_tail_102_73
                                                                    (lam pv11_list_h_186
                                                                    (lam pv11_list_t_187
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_203
                                                                    v3_pay_txid_87_72
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_203
                                                                    v3_pay_idx_88_74
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    [(lam v3_maybe_ignore_unit_69_96
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [Z_168
                                                                    (lam self_53_122
                                                                    (lam fnd_lst_54_123
                                                                    (lam fnd_idx_55_124
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    fnd_idx_55_124
                                                                    (con integer 0)]
                                                                    [self_53_122
                                                                    [f_tailList_202
                                                                    fnd_lst_54_123]
                                                                    [(builtin subtractInteger)
                                                                    fnd_idx_55_124
                                                                    (con integer 1)]]
                                                                    [(force
                                                                    (builtin headList))
                                                                    fnd_lst_54_123]))))
                                                                    [Z_168
                                                                    (lam self_22_103
                                                                    (lam upd_lst_23_104
                                                                    (lam upd_idx_24_105
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    upd_idx_24_105
                                                                    (con integer 0)]
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    upd_lst_23_104]
                                                                    [self_22_103
                                                                    [f_tailList_202
                                                                    upd_lst_23_104]
                                                                    [(builtin subtractInteger)
                                                                    upd_idx_24_105
                                                                    (con integer 1)]]]
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(builtin iData)
                                                                    (con integer 99)]
                                                                    [f_tailList_202
                                                                    upd_lst_23_104]]))))
                                                                    [(lam wsl_elem_2_2
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    wsl_elem_2_2
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    wsl_elem_2_2
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    wsl_elem_2_2
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]]]])
                                                                    [(builtin iData)
                                                                    (con integer 0)]]
                                                                    (con integer 1)]
                                                                    (con integer 1)]]
                                                                    (con integer 99)]
                                                                    (error)
                                                                    (con unit ())))
                                                                    (case
                                                                    [factor_204
                                                                    pv11_list_h_190]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_190]
                                                                    (lam pv11_pair_a_174
                                                                    (lam pv11_pair_b_175
                                                                    (case
                                                                    pv11_pair_b_175
                                                                    (lam pv11_list_h_184
                                                                    (lam pv11_list_t_185
                                                                    (case
                                                                    [(force
                                                                    (builtin nullList))
                                                                    pv11_list_t_185]
                                                                    (error)
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_174
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (con unit ())))))
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_174
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))))))]))))
                                                                    [(force
                                                                    (builtin headList))
                                                                    v3_shape_tail_101_71]])
                                                                    [f_tailList_202
                                                                    v3_shape_tail_101_71]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    pv11_pair_b_177]])
                                                                    [f_tailList_202
                                                                    pv11_pair_b_177]]))))))))
                                                                    (error))))
                                                                    (error))))))))))))))))
                                         (error)))
                                      [(force (builtin headList))
                                        pv11_list_t_201]]))
                                (error))))
                          (error)))))))))
           (lam f_169
             [(lam x_170 [f_169 (lam v_171 [x_170 x_170 v_171])])
               (lam x_172 [f_169 (lam v_173 [x_172 x_172 v_173])])])])
        (lam ctx_205
          [f_chooseData_203
            ctx_205
            (con bool True)
            (con bool False)
            (con bool False)
            (con bool False)
            (con bool False)])])
     (force (builtin chooseData))])
  (force (builtin tailList))])