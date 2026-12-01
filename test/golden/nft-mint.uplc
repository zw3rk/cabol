(program 1.1.0
[(lam f_headList_170
   [(lam f_tailList_171
      [(lam f_sndPair_172
         [(lam factor_175
            [(lam factor_173
               [(lam Z_146
                  (lam ctx_0
                    (case
                      [factor_173 ctx_0]
                      (error)
                      (case
                        [(builtin unConstrData) ctx_0]
                        (lam pv11_pair_a_156
                          (lam pv11_pair_b_157
                            (case
                              [(builtin equalsInteger)
                                pv11_pair_a_156
                                (con integer 0)]
                              (error)
                              (case
                                pv11_pair_b_157
                                (lam pv11_list_h_168
                                  (lam pv11_list_t_169
                                    (case
                                      pv11_list_t_169
                                      (lam pv11_list_h_166
                                        (lam pv11_list_t_167
                                          [(lam MINT_REDEEMER_18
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
                                                       [factor_173
                                                         pv11_list_h_168]
                                                       (error)
                                                       (case
                                                         [(builtin unConstrData)
                                                           pv11_list_h_168]
                                                         (lam pv11_pair_a_154
                                                           (lam pv11_pair_b_155
                                                             (case
                                                               [(builtin equalsInteger)
                                                                 pv11_pair_a_154
                                                                 (con integer 0)]
                                                               (error)
                                                               (case
                                                                 [(force
                                                                    (builtin nullList))
                                                                   [f_tailList_171
                                                                    [(force
                                                                    (builtin dropList))
                                                                    (con integer 15)
                                                                    pv11_pair_b_155]]]
                                                                 (error)
                                                                 (case
                                                                   [factor_173
                                                                    pv11_list_h_164]
                                                                   (error)
                                                                   (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_164]
                                                                    (lam pv11_pair_a_152
                                                                    (lam pv11_pair_b_153
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_152
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_153
                                                                    (lam pv11_list_h_160
                                                                    (lam pv11_list_t_161
                                                                    (case
                                                                    pv11_list_t_161
                                                                    (lam pv11_list_h_158
                                                                    (lam pv11_list_t_159
                                                                    (error)))
                                                                    [(lam v3_fault_unwrap_113_56
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_146
                                                                    (lam self_25_62
                                                                    (lam lst_7_63
                                                                    (lam acc_8_64
                                                                    (case
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lst_7_63]
                                                                    [(lam ii_ref_21_72
                                                                    [(lam tail_17_68
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    ii_ref_21_72
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(builtin bData)
                                                                    (con bytestring #a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2)]
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(builtin iData)
                                                                    (con integer 0)]
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]]]]]
                                                                    [self_25_62
                                                                    tail_17_68
                                                                    acc_8_64]
                                                                    [self_25_62
                                                                    tail_17_68
                                                                    [(builtin addInteger)
                                                                    acc_8_64
                                                                    (con integer 1)]]))
                                                                    [f_tailList_171
                                                                    lst_7_63]])
                                                                    [f_headList_170
                                                                    [f_sndPair_172
                                                                    [(builtin unConstrData)
                                                                    [f_headList_170
                                                                    lst_7_63]]]]]
                                                                    acc_8_64))))
                                                                    [(builtin unListData)
                                                                    [f_headList_170
                                                                    pv11_pair_b_155]]
                                                                    (con integer 0)]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_146
                                                                    (lam self_89
                                                                    (lam entries_41_90
                                                                    (lam acc_42_91
                                                                    (case
                                                                    [(force
                                                                    (builtin nullList))
                                                                    entries_41_90]
                                                                    [(lam entry_45_93
                                                                    [(lam rest_49_95
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    entry_45_93]
                                                                    pv11_list_h_160]
                                                                    [self_89
                                                                    rest_49_95
                                                                    acc_42_91]
                                                                    [self_89
                                                                    rest_49_95
                                                                    [Z_146
                                                                    (lam inner_self_104
                                                                    (lam ilist_58_105
                                                                    (lam iacc_59_106
                                                                    (case
                                                                    [(force
                                                                    (builtin nullList))
                                                                    ilist_58_105]
                                                                    [inner_self_104
                                                                    [f_tailList_171
                                                                    ilist_58_105]
                                                                    [(builtin addInteger)
                                                                    iacc_59_106
                                                                    (con integer 1)]]
                                                                    iacc_59_106))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_172
                                                                    entry_45_93]]
                                                                    acc_42_91]]))
                                                                    [f_tailList_171
                                                                    entries_41_90]])
                                                                    [f_headList_170
                                                                    entries_41_90]]
                                                                    acc_42_91))))
                                                                    [factor_175
                                                                    pv11_pair_b_155]
                                                                    (con integer 0)]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_sndPair_172
                                                                    [f_headList_170
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_172
                                                                    [f_headList_170
                                                                    [factor_175
                                                                    pv11_pair_b_155]]]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))))
                                                                    [(builtin unBData)
                                                                    pv11_list_h_160]])))
                                                                    (error))))))))))))))))
                                               (error)))
                                            [f_headList_170 pv11_list_t_169]]))
                                      (error))))
                                (error)))))))))
                 (lam f_147
                   [(lam x_148 [f_147 (lam v_149 [x_148 x_148 v_149])])
                     (lam x_150 [f_147 (lam v_151 [x_150 x_150 v_151])])])])
              (lam ctx_174
                [(force (builtin chooseData))
                  ctx_174
                  (con bool True)
                  (con bool False)
                  (con bool False)
                  (con bool False)
                  (con bool False)])])
           (lam pv11_pair_b_176
             [(builtin unMapData)
               [f_headList_170
                 [f_tailList_171
                   [(force (builtin dropList)) (con integer 3) pv11_pair_b_176]]]])])
        (force (force (builtin sndPair)))])
     (force (builtin tailList))])
  (force (builtin headList))])