(program 1.1.0
[(lam f_headList_202
   [(lam f_tailList_203
      [(lam f_chooseData_204
         [(lam f_sndPair_205
            [(lam factor_206
               (lam ctx_0
                 (case
                   [factor_206 ctx_0]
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
                                       [(lam D_REDEEMER_12
                                          (case
                                            pv11_list_t_199
                                            (lam pv11_list_h_196
                                              (lam pv11_list_t_197
                                                (case
                                                  pv11_list_t_197
                                                  (lam pv11_list_h_194
                                                    (lam pv11_list_t_195
                                                      (error)))
                                                  (case
                                                    [factor_206
                                                      pv11_list_h_200]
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
                                                                [f_tailList_203
                                                                  [(force
                                                                    (builtin dropList))
                                                                    (con integer 15)
                                                                    pv11_pair_b_181]]]
                                                              (error)
                                                              (case
                                                                [factor_206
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
                                                                    [factor_206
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
                                                                    [(lam v3_shape_tail_116_59
                                                                    [(lam v3_pay_txid_102_60
                                                                    [(lam v3_shape_tail_117_61
                                                                    [(lam v3_pay_idx_103_62
                                                                    (case
                                                                    v3_shape_tail_117_61
                                                                    (lam pv11_list_h_186
                                                                    (lam pv11_list_t_187
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_204
                                                                    v3_pay_txid_102_60
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_204
                                                                    v3_pay_idx_103_62
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    [(lam v3_maybe_ignore_unit_84_84
                                                                    [(lam f_88
                                                                    [(lam x_89
                                                                    [f_88
                                                                    (lam v_90
                                                                    [x_89
                                                                    x_89
                                                                    v_90])])
                                                                    (lam x_91
                                                                    [f_88
                                                                    (lam v_92
                                                                    [x_91
                                                                    x_91
                                                                    v_92])])])
                                                                    (lam ri_self_10_93
                                                                    (lam ri_lst_11_94
                                                                    (case
                                                                    [(force
                                                                    (builtin nullList))
                                                                    ri_lst_11_94]
                                                                    [(lam ri_to_flds_19_102
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    [f_headList_202
                                                                    [f_sndPair_205
                                                                    [(builtin unConstrData)
                                                                    [f_headList_202
                                                                    ri_to_flds_19_102]]]]]
                                                                    (lam pv11_pair_a_174
                                                                    (lam pv11_pair_b_175
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_174
                                                                    (con integer 1)]
                                                                    [ri_self_10_93
                                                                    [f_tailList_203
                                                                    ri_lst_11_94]]
                                                                    (case
                                                                    [(builtin equalsByteString)
                                                                    [(builtin unBData)
                                                                    [f_headList_202
                                                                    pv11_pair_b_175]]
                                                                    (con bytestring #abababababababababababababababababababababababababababab)]
                                                                    [ri_self_10_93
                                                                    [f_tailList_203
                                                                    ri_lst_11_94]]
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    [f_headList_202
                                                                    [f_tailList_203
                                                                    [f_tailList_203
                                                                    ri_to_flds_19_102]]]]
                                                                    (lam pv11_pair_a_172
                                                                    (lam pv11_pair_b_173
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_172
                                                                    (con integer 2)]
                                                                    (error)
                                                                    [(lam PRICE_FEED_121
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_headList_202
                                                                    [f_sndPair_205
                                                                    [(builtin unConstrData)
                                                                    PRICE_FEED_121]]]
                                                                    [(builtin iData)
                                                                    (con integer 1)]]
                                                                    [ri_self_10_93
                                                                    [f_tailList_203
                                                                    ri_lst_11_94]]
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    [(builtin unIData)
                                                                    [f_headList_202
                                                                    [f_tailList_203
                                                                    [f_sndPair_205
                                                                    [(builtin unConstrData)
                                                                    PRICE_FEED_121]]]]]]
                                                                    (error)
                                                                    (con unit ()))))
                                                                    [f_headList_202
                                                                    pv11_pair_b_173]]))))))))))
                                                                    [f_sndPair_205
                                                                    [(builtin unConstrData)
                                                                    [f_headList_202
                                                                    [f_tailList_203
                                                                    [f_sndPair_205
                                                                    [(builtin unConstrData)
                                                                    [f_headList_202
                                                                    ri_lst_11_94]]]]]]]]
                                                                    (error))))
                                                                    [(builtin unListData)
                                                                    [f_headList_202
                                                                    [f_tailList_203
                                                                    pv11_pair_b_181]]]])
                                                                    (case
                                                                    [factor_206
                                                                    pv11_list_h_190]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_190]
                                                                    (lam pv11_pair_a_170
                                                                    (lam pv11_pair_b_171
                                                                    (case
                                                                    pv11_pair_b_171
                                                                    (lam pv11_list_h_184
                                                                    (lam pv11_list_t_185
                                                                    (case
                                                                    [(force
                                                                    (builtin nullList))
                                                                    pv11_list_t_185]
                                                                    (error)
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_170
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (con unit ())))))
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_170
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))))))]))))
                                                                    [f_headList_202
                                                                    v3_shape_tail_116_59]])
                                                                    [f_tailList_203
                                                                    v3_shape_tail_116_59]])
                                                                    [f_headList_202
                                                                    pv11_pair_b_177]])
                                                                    [f_tailList_203
                                                                    pv11_pair_b_177]]))))))))
                                                                    (error))))
                                                                    (error))))))))))))))))
                                            (error)))
                                         [f_headList_202 pv11_list_t_201]]))
                                   (error))))
                             (error)))))))))
              (lam ctx_207
                [f_chooseData_204
                  ctx_207
                  (con bool True)
                  (con bool False)
                  (con bool False)
                  (con bool False)
                  (con bool False)])])
           (force (force (builtin sndPair)))])
        (force (builtin chooseData))])
     (force (builtin tailList))])
  (force (builtin headList))])