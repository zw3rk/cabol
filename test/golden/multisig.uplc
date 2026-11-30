(program 1.1.0
[(lam f_headList_211
   [(lam f_tailList_212
      [(lam f_chooseData_213
         [(lam factor_214
            [(lam Z_175
               (lam ctx_0
                 (case
                   [factor_214 ctx_0]
                   (error)
                   (case
                     [(builtin unConstrData) ctx_0]
                     (lam pv11_pair_a_189
                       (lam pv11_pair_b_190
                         (case
                           [(builtin equalsInteger)
                             pv11_pair_a_189
                             (con integer 0)]
                           (error)
                           (case
                             pv11_pair_b_190
                             (lam pv11_list_h_209
                               (lam pv11_list_t_210
                                 (case
                                   pv11_list_t_210
                                   (lam pv11_list_h_207
                                     (lam pv11_list_t_208
                                       [(lam MULTISIG_REDEEMER_12
                                          (case
                                            pv11_list_t_208
                                            (lam pv11_list_h_205
                                              (lam pv11_list_t_206
                                                (case
                                                  pv11_list_t_206
                                                  (lam pv11_list_h_203
                                                    (lam pv11_list_t_204
                                                      (error)))
                                                  (case
                                                    [factor_214
                                                      pv11_list_h_209]
                                                    (error)
                                                    (case
                                                      [(builtin unConstrData)
                                                        pv11_list_h_209]
                                                      (lam pv11_pair_a_187
                                                        (lam pv11_pair_b_188
                                                          (case
                                                            [(builtin equalsInteger)
                                                              pv11_pair_a_187
                                                              (con integer 0)]
                                                            (error)
                                                            (case
                                                              [(force
                                                                 (builtin nullList))
                                                                [f_tailList_212
                                                                  [(force
                                                                    (builtin dropList))
                                                                    (con integer 15)
                                                                    pv11_pair_b_188]]]
                                                              (error)
                                                              (case
                                                                [factor_214
                                                                  pv11_list_h_205]
                                                                (error)
                                                                (case
                                                                  [(builtin unConstrData)
                                                                    pv11_list_h_205]
                                                                  (lam pv11_pair_a_185
                                                                    (lam pv11_pair_b_186
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_185
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_186
                                                                    (lam pv11_list_h_201
                                                                    (lam pv11_list_t_202
                                                                    (case
                                                                    pv11_list_t_202
                                                                    (lam pv11_list_h_199
                                                                    (lam pv11_list_t_200
                                                                    (case
                                                                    pv11_list_t_200
                                                                    (lam pv11_list_h_197
                                                                    (lam pv11_list_t_198
                                                                    (error)))
                                                                    (case
                                                                    [factor_214
                                                                    pv11_list_h_201]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_201]
                                                                    (lam pv11_pair_a_183
                                                                    (lam pv11_pair_b_184
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_183
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_101_59
                                                                    [(lam v3_pay_txid_87_60
                                                                    [(lam v3_shape_tail_102_61
                                                                    [(lam v3_pay_idx_88_62
                                                                    (case
                                                                    v3_shape_tail_102_61
                                                                    (lam pv11_list_h_195
                                                                    (lam pv11_list_t_196
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_213
                                                                    v3_pay_txid_87_60
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_213
                                                                    v3_pay_idx_88_62
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    (case
                                                                    [factor_214
                                                                    pv11_list_h_199]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_199]
                                                                    (lam pv11_pair_a_181
                                                                    (lam pv11_pair_b_182
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_181
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_182
                                                                    (lam pv11_list_h_193
                                                                    (lam pv11_list_t_194
                                                                    (case
                                                                    pv11_list_t_194
                                                                    (lam pv11_list_h_191
                                                                    (lam pv11_list_t_192
                                                                    (error)))
                                                                    [Z_175
                                                                    (lam self_6_83
                                                                    (lam WS_SIGNER_INDEX_84
                                                                    (lam WS_SIGNATURE_COUNT_85
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 3)
                                                                    WS_SIGNER_INDEX_84]
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [Z_175
                                                                    (lam self_30_103
                                                                    (lam lst_32_104
                                                                    (lam item_33_105
                                                                    (case
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lst_32_104]
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_headList_211
                                                                    lst_32_104]
                                                                    item_33_105]
                                                                    [self_30_103
                                                                    [f_tailList_212
                                                                    lst_32_104]
                                                                    item_33_105]
                                                                    (con bool True))
                                                                    (con bool False)))))
                                                                    [(builtin unListData)
                                                                    [f_headList_211
                                                                    [f_tailList_212
                                                                    [(force
                                                                    (builtin dropList))
                                                                    (con integer 7)
                                                                    pv11_pair_b_188]]]]
                                                                    [Z_175
                                                                    (lam self_14_117
                                                                    (lam fnd_lst_15_118
                                                                    (lam fnd_idx_16_119
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    fnd_idx_16_119
                                                                    (con integer 0)]
                                                                    [self_14_117
                                                                    [f_tailList_212
                                                                    fnd_lst_15_118]
                                                                    [(builtin subtractInteger)
                                                                    fnd_idx_16_119
                                                                    (con integer 1)]]
                                                                    [f_headList_211
                                                                    fnd_lst_15_118]))))
                                                                    [(builtin unListData)
                                                                    [f_headList_211
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_193]]]]
                                                                    [(builtin subtractInteger)
                                                                    WS_SIGNER_INDEX_84
                                                                    (con integer 1)]]]
                                                                    (delay
                                                                    [self_6_83
                                                                    [(builtin addInteger)
                                                                    WS_SIGNER_INDEX_84
                                                                    (con integer 1)]
                                                                    [(builtin addInteger)
                                                                    WS_SIGNATURE_COUNT_85
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [self_6_83
                                                                    [(builtin addInteger)
                                                                    WS_SIGNER_INDEX_84
                                                                    (con integer 1)]
                                                                    WS_SIGNATURE_COUNT_85])])
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    WS_SIGNATURE_COUNT_85
                                                                    (con integer 2)]
                                                                    (con unit ())
                                                                    (error))))))
                                                                    (con integer 1)
                                                                    (con integer 0)])))
                                                                    (error)))))))))))
                                                                    [f_headList_211
                                                                    v3_shape_tail_101_59]])
                                                                    [f_tailList_212
                                                                    v3_shape_tail_101_59]])
                                                                    [f_headList_211
                                                                    pv11_pair_b_184]])
                                                                    [f_tailList_212
                                                                    pv11_pair_b_184]]))))))))
                                                                    (error))))
                                                                    (error))))))))))))))))
                                            (error)))
                                         [f_headList_211 pv11_list_t_210]]))
                                   (error))))
                             (error)))))))))
              (lam f_176
                [(lam x_177 [f_176 (lam v_178 [x_177 x_177 v_178])])
                  (lam x_179 [f_176 (lam v_180 [x_179 x_179 v_180])])])])
           (lam ctx_215
             [f_chooseData_213
               ctx_215
               (con bool True)
               (con bool False)
               (con bool False)
               (con bool False)
               (con bool False)])])
        (force (builtin chooseData))])
     (force (builtin tailList))])
  (force (builtin headList))])