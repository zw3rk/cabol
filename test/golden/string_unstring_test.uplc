(program 1.1.0
[(lam f_chooseData_13195
   [(lam factor_13196
      (lam ctx_0
        (case
          [factor_13196 ctx_0]
          (error)
          (case
            [(builtin unConstrData) ctx_0]
            (lam pv11_pair_a_13175
              (lam pv11_pair_b_13176
                (case
                  [(builtin equalsInteger) pv11_pair_a_13175 (con integer 0)]
                  (error)
                  (case
                    pv11_pair_b_13176
                    (lam pv11_list_h_13193
                      (lam pv11_list_t_13194
                        (case
                          pv11_list_t_13194
                          (lam pv11_list_h_13191
                            (lam pv11_list_t_13192
                              [(lam D_REDEEMER_12981
                                 (case
                                   pv11_list_t_13192
                                   (lam pv11_list_h_13189
                                     (lam pv11_list_t_13190
                                       (case
                                         pv11_list_t_13190
                                         (lam pv11_list_h_13187
                                           (lam pv11_list_t_13188 (error)))
                                         (case
                                           [factor_13196 pv11_list_h_13193]
                                           (error)
                                           (case
                                             [(builtin unConstrData)
                                               pv11_list_h_13193]
                                             (lam pv11_pair_a_13173
                                               (lam pv11_pair_b_13174
                                                 (case
                                                   [(builtin equalsInteger)
                                                     pv11_pair_a_13173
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
                                                           pv11_pair_b_13174]]]
                                                     (error)
                                                     (case
                                                       [factor_13196
                                                         pv11_list_h_13189]
                                                       (error)
                                                       (case
                                                         [(builtin unConstrData)
                                                           pv11_list_h_13189]
                                                         (lam pv11_pair_a_13171
                                                           (lam pv11_pair_b_13172
                                                             (case
                                                               [(builtin equalsInteger)
                                                                 pv11_pair_a_13171
                                                                 (con integer 1)]
                                                               (error)
                                                               (case
                                                                 pv11_pair_b_13172
                                                                 (lam pv11_list_h_13185
                                                                   (lam pv11_list_t_13186
                                                                    (case
                                                                    pv11_list_t_13186
                                                                    (lam pv11_list_h_13183
                                                                    (lam pv11_list_t_13184
                                                                    (case
                                                                    pv11_list_t_13184
                                                                    (lam pv11_list_h_13181
                                                                    (lam pv11_list_t_13182
                                                                    (error)))
                                                                    (case
                                                                    [factor_13196
                                                                    pv11_list_h_13185]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_13185]
                                                                    (lam pv11_pair_a_13169
                                                                    (lam pv11_pair_b_13170
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_13169
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_213_13046
                                                                    [(lam v3_pay_txid_199_13047
                                                                    [(lam v3_shape_tail_214_13048
                                                                    [(lam v3_pay_idx_200_13049
                                                                    (case
                                                                    v3_shape_tail_214_13048
                                                                    (lam pv11_list_h_13179
                                                                    (lam pv11_list_t_13180
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_13195
                                                                    v3_pay_txid_199_13047
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_13195
                                                                    v3_pay_idx_200_13049
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    [(lam v3_maybe_ignore_unit_181_13083
                                                                    [(lam str_sum_59_13089
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 21)
                                                                    [(builtin addInteger)
                                                                    (con integer 1)
                                                                    str_sum_59_13089]]
                                                                    [(lam str_oldlen_8_13090
                                                                    [(lam str_have_24_13096
                                                                    [(lam str_spaces_27_13098
                                                                    [(lam str_tailstart_35_13102
                                                                    [(lam str_tailraw_37_13103
                                                                    [(lam str_cat_50_13109
                                                                    [(lam unstr_srclen_66_13110
                                                                    [(lam unstr_dellen_67_13111
                                                                    [(lam unstr_find_68_13126
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    unstr_srclen_66_13110
                                                                    (con integer 1)]
                                                                    [(lam unstr_ended_80_13130
                                                                    [(lam unstr_m_83_13132
                                                                    [(lam unstr_ismatch_86_13134
                                                                    [(lam unstr_newscan_117_13148
                                                                    [(lam unstr_newexamined_118_13149
                                                                    [(lam unstr_m_123_13151
                                                                    [(lam unstr_act1_139_13159
                                                                    (con unit ()))
                                                                    [(builtin addInteger)
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    unstr_ended_80_13130
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    (con integer 1))])
                                                                    (con integer 1)]])
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    unstr_newscan_117_13148
                                                                    unstr_srclen_66_13110]
                                                                    (con integer -1)
                                                                    [unstr_find_68_13126
                                                                    unstr_newscan_117_13148
                                                                    unstr_srclen_66_13110
                                                                    unstr_dellen_67_13111])])
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    unstr_ended_80_13130
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    unstr_ismatch_86_13134
                                                                    (delay
                                                                    [(builtin addInteger)
                                                                    unstr_m_83_13132
                                                                    unstr_dellen_67_13111])
                                                                    (delay
                                                                    unstr_srclen_66_13110)]))])])
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    unstr_ended_80_13130
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    unstr_ismatch_86_13134
                                                                    (delay
                                                                    [(builtin addInteger)
                                                                    unstr_m_83_13132
                                                                    unstr_dellen_67_13111])
                                                                    (delay
                                                                    unstr_srclen_66_13110)]))])])
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    unstr_m_83_13132
                                                                    (con integer 0)]
                                                                    (con bool True)
                                                                    (con bool False))])
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    unstr_srclen_66_13110]
                                                                    (con integer -1)
                                                                    [unstr_find_68_13126
                                                                    (con integer 0)
                                                                    unstr_srclen_66_13110
                                                                    unstr_dellen_67_13111])])
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    unstr_srclen_66_13110]
                                                                    (con bool True)
                                                                    (con bool False))]
                                                                    (error)))
                                                                    [(lam f_13121
                                                                    [(lam x_13124
                                                                    [f_13121
                                                                    (lam v_13125
                                                                    [x_13124
                                                                    x_13124
                                                                    v_13125])])
                                                                    (lam x_13122
                                                                    [f_13121
                                                                    (lam v_13123
                                                                    [x_13122
                                                                    x_13122
                                                                    v_13123])])])
                                                                    (lam find_self_165_13112
                                                                    (lam find_pos_166_13113
                                                                    (lam find_srclen_167_13114
                                                                    (lam find_dellen_168_13115
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    find_srclen_167_13114
                                                                    [(builtin addInteger)
                                                                    find_pos_166_13113
                                                                    find_dellen_168_13115]]
                                                                    (case
                                                                    [(builtin equalsByteString)
                                                                    [(builtin sliceByteString)
                                                                    find_pos_166_13113
                                                                    find_dellen_168_13115
                                                                    str_cat_50_13109]
                                                                    (con bytestring #7c)]
                                                                    [find_self_165_13112
                                                                    [(builtin addInteger)
                                                                    find_pos_166_13113
                                                                    (con integer 1)]
                                                                    find_srclen_167_13114
                                                                    find_dellen_168_13115]
                                                                    find_pos_166_13113)
                                                                    (con integer -1))))))]])
                                                                    [(builtin lengthOfByteString)
                                                                    (con bytestring #7c)]])
                                                                    [(builtin lengthOfByteString)
                                                                    str_cat_50_13109]])
                                                                    [(builtin appendByteString)
                                                                    [(builtin appendByteString)
                                                                    [(builtin sliceByteString)
                                                                    (con integer 0)
                                                                    str_have_24_13096
                                                                    (con bytestring #)]
                                                                    str_spaces_27_13098]
                                                                    [(builtin appendByteString)
                                                                    (con bytestring #616263)
                                                                    [(builtin appendByteString)
                                                                    (con bytestring #7c)
                                                                    [(builtin appendByteString)
                                                                    (con bytestring #78797a)
                                                                    [(builtin sliceByteString)
                                                                    str_tailstart_35_13102
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    str_tailraw_37_13103
                                                                    (con integer 0)]
                                                                    str_tailraw_37_13103
                                                                    (con integer 0))
                                                                    (con bytestring #)]]]]]])
                                                                    [(builtin subtractInteger)
                                                                    str_oldlen_8_13090
                                                                    str_tailstart_35_13102]])
                                                                    [(builtin subtractInteger)
                                                                    [(builtin addInteger)
                                                                    (con integer 1)
                                                                    str_sum_59_13089]
                                                                    (con integer 1)]])
                                                                    [(builtin replicateByte)
                                                                    [(builtin subtractInteger)
                                                                    (con integer 0)
                                                                    str_have_24_13096]
                                                                    (con integer 32)]])
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    str_oldlen_8_13090
                                                                    (con integer 0)]
                                                                    (con integer 0)
                                                                    str_oldlen_8_13090)])
                                                                    [(builtin lengthOfByteString)
                                                                    (con bytestring #)]]
                                                                    (error)))
                                                                    [(builtin addInteger)
                                                                    [(builtin addInteger)
                                                                    [(builtin lengthOfByteString)
                                                                    (con bytestring #616263)]
                                                                    [(builtin lengthOfByteString)
                                                                    (con bytestring #7c)]]
                                                                    [(builtin lengthOfByteString)
                                                                    (con bytestring #78797a)]]])
                                                                    (case
                                                                    [factor_13196
                                                                    pv11_list_h_13183]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_13183]
                                                                    (lam pv11_pair_a_13167
                                                                    (lam pv11_pair_b_13168
                                                                    (case
                                                                    pv11_pair_b_13168
                                                                    (lam pv11_list_h_13177
                                                                    (lam pv11_list_t_13178
                                                                    (case
                                                                    [(force
                                                                    (builtin nullList))
                                                                    pv11_list_t_13178]
                                                                    (error)
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_13167
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (con unit ())))))
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_13167
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))))))]))))
                                                                    [(force
                                                                    (builtin headList))
                                                                    v3_shape_tail_213_13046]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_213_13046]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    pv11_pair_b_13170]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    pv11_pair_b_13170]]))))))))
                                                                    (error))))
                                                                 (error))))))))))))))))
                                   (error)))
                                [(force (builtin headList)) pv11_list_t_13194]]))
                          (error))))
                    (error)))))))))
     (lam ctx_13197
       [f_chooseData_13195
         ctx_13197
         (con bool True)
         (con bool False)
         (con bool False)
         (con bool False)
         (con bool False)])])
  (force (builtin chooseData))])