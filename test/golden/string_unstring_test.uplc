(program 1.1.0
[(lam f_chooseData_232
   [(lam factor_233
      (lam ctx_0
        (case
          [factor_233 ctx_0]
          (error)
          (case
            [(builtin unConstrData) ctx_0]
            (lam pv11_pair_a_212
              (lam pv11_pair_b_213
                (case
                  [(builtin equalsInteger) pv11_pair_a_212 (con integer 0)]
                  (error)
                  (case
                    pv11_pair_b_213
                    (lam pv11_list_h_230
                      (lam pv11_list_t_231
                        (case
                          pv11_list_t_231
                          (lam pv11_list_h_228
                            (lam pv11_list_t_229
                              [(lam D_REDEEMER_12
                                 (case
                                   pv11_list_t_229
                                   (lam pv11_list_h_226
                                     (lam pv11_list_t_227
                                       (case
                                         pv11_list_t_227
                                         (lam pv11_list_h_224
                                           (lam pv11_list_t_225 (error)))
                                         (case
                                           [factor_233 pv11_list_h_230]
                                           (error)
                                           (case
                                             [(builtin unConstrData)
                                               pv11_list_h_230]
                                             (lam pv11_pair_a_210
                                               (lam pv11_pair_b_211
                                                 (case
                                                   [(builtin equalsInteger)
                                                     pv11_pair_a_210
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
                                                           pv11_pair_b_211]]]
                                                     (error)
                                                     (case
                                                       [factor_233
                                                         pv11_list_h_226]
                                                       (error)
                                                       (case
                                                         [(builtin unConstrData)
                                                           pv11_list_h_226]
                                                         (lam pv11_pair_a_208
                                                           (lam pv11_pair_b_209
                                                             (case
                                                               [(builtin equalsInteger)
                                                                 pv11_pair_a_208
                                                                 (con integer 1)]
                                                               (error)
                                                               (case
                                                                 pv11_pair_b_209
                                                                 (lam pv11_list_h_222
                                                                   (lam pv11_list_t_223
                                                                    (case
                                                                    pv11_list_t_223
                                                                    (lam pv11_list_h_220
                                                                    (lam pv11_list_t_221
                                                                    (case
                                                                    pv11_list_t_221
                                                                    (lam pv11_list_h_218
                                                                    (lam pv11_list_t_219
                                                                    (error)))
                                                                    (case
                                                                    [factor_233
                                                                    pv11_list_h_222]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_222]
                                                                    (lam pv11_pair_a_206
                                                                    (lam pv11_pair_b_207
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_206
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_213_59
                                                                    [(lam v3_pay_txid_199_60
                                                                    [(lam v3_shape_tail_214_61
                                                                    [(lam v3_pay_idx_200_62
                                                                    (case
                                                                    v3_shape_tail_214_61
                                                                    (lam pv11_list_h_216
                                                                    (lam pv11_list_t_217
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_232
                                                                    v3_pay_txid_199_60
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_232
                                                                    v3_pay_idx_200_62
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    [(lam v3_maybe_ignore_unit_181_84
                                                                    [(lam str_sum_59_90
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 21)
                                                                    [(builtin addInteger)
                                                                    (con integer 1)
                                                                    str_sum_59_90]]
                                                                    [(lam str_oldlen_8_91
                                                                    [(lam str_have_24_97
                                                                    [(lam str_spaces_27_99
                                                                    [(lam str_tailstart_35_103
                                                                    [(lam str_tailraw_37_104
                                                                    [(lam str_cat_50_110
                                                                    [(lam unstr_srclen_66_111
                                                                    [(lam unstr_dellen_67_112
                                                                    [(lam unstr_find_68_127
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    unstr_srclen_66_111
                                                                    (con integer 1)]
                                                                    [(lam unstr_ended_80_131
                                                                    [(lam unstr_m_83_133
                                                                    [(lam unstr_ismatch_86_135
                                                                    [(lam unstr_newscan_117_149
                                                                    [(lam unstr_newexamined_118_150
                                                                    [(lam unstr_m_123_152
                                                                    [(lam unstr_act1_139_160
                                                                    (con unit ()))
                                                                    [(builtin addInteger)
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    unstr_ended_80_131
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    (con integer 1))])
                                                                    (con integer 1)]])
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    unstr_newscan_117_149
                                                                    unstr_srclen_66_111]
                                                                    (con integer -1)
                                                                    [unstr_find_68_127
                                                                    unstr_newscan_117_149
                                                                    unstr_srclen_66_111
                                                                    unstr_dellen_67_112])])
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    unstr_ended_80_131
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    unstr_ismatch_86_135
                                                                    (delay
                                                                    [(builtin addInteger)
                                                                    unstr_m_83_133
                                                                    unstr_dellen_67_112])
                                                                    (delay
                                                                    unstr_srclen_66_111)]))])])
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    unstr_ended_80_131
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    unstr_ismatch_86_135
                                                                    (delay
                                                                    [(builtin addInteger)
                                                                    unstr_m_83_133
                                                                    unstr_dellen_67_112])
                                                                    (delay
                                                                    unstr_srclen_66_111)]))])])
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    unstr_m_83_133
                                                                    (con integer 0)]
                                                                    (con bool True)
                                                                    (con bool False))])
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    unstr_srclen_66_111]
                                                                    (con integer -1)
                                                                    [unstr_find_68_127
                                                                    (con integer 0)
                                                                    unstr_srclen_66_111
                                                                    unstr_dellen_67_112])])
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    unstr_srclen_66_111]
                                                                    (con bool True)
                                                                    (con bool False))]
                                                                    (error)))
                                                                    [(lam f_113
                                                                    [(lam x_114
                                                                    [f_113
                                                                    (lam v_115
                                                                    [x_114
                                                                    x_114
                                                                    v_115])])
                                                                    (lam x_116
                                                                    [f_113
                                                                    (lam v_117
                                                                    [x_116
                                                                    x_116
                                                                    v_117])])])
                                                                    (lam find_self_165_118
                                                                    (lam find_pos_166_119
                                                                    (lam find_srclen_167_120
                                                                    (lam find_dellen_168_121
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    find_srclen_167_120
                                                                    [(builtin addInteger)
                                                                    find_pos_166_119
                                                                    find_dellen_168_121]]
                                                                    (case
                                                                    [(builtin equalsByteString)
                                                                    [(builtin sliceByteString)
                                                                    find_pos_166_119
                                                                    find_dellen_168_121
                                                                    str_cat_50_110]
                                                                    (con bytestring #7c)]
                                                                    [find_self_165_118
                                                                    [(builtin addInteger)
                                                                    find_pos_166_119
                                                                    (con integer 1)]
                                                                    find_srclen_167_120
                                                                    find_dellen_168_121]
                                                                    find_pos_166_119)
                                                                    (con integer -1))))))]])
                                                                    [(builtin lengthOfByteString)
                                                                    (con bytestring #7c)]])
                                                                    [(builtin lengthOfByteString)
                                                                    str_cat_50_110]])
                                                                    [(builtin appendByteString)
                                                                    [(builtin appendByteString)
                                                                    [(builtin sliceByteString)
                                                                    (con integer 0)
                                                                    str_have_24_97
                                                                    (con bytestring #)]
                                                                    str_spaces_27_99]
                                                                    [(builtin appendByteString)
                                                                    (con bytestring #616263)
                                                                    [(builtin appendByteString)
                                                                    (con bytestring #7c)
                                                                    [(builtin appendByteString)
                                                                    (con bytestring #78797a)
                                                                    [(builtin sliceByteString)
                                                                    str_tailstart_35_103
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    str_tailraw_37_104
                                                                    (con integer 0)]
                                                                    str_tailraw_37_104
                                                                    (con integer 0))
                                                                    (con bytestring #)]]]]]])
                                                                    [(builtin subtractInteger)
                                                                    str_oldlen_8_91
                                                                    str_tailstart_35_103]])
                                                                    [(builtin subtractInteger)
                                                                    [(builtin addInteger)
                                                                    (con integer 1)
                                                                    str_sum_59_90]
                                                                    (con integer 1)]])
                                                                    [(builtin replicateByte)
                                                                    [(builtin subtractInteger)
                                                                    (con integer 0)
                                                                    str_have_24_97]
                                                                    (con integer 32)]])
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    str_oldlen_8_91
                                                                    (con integer 0)]
                                                                    (con integer 0)
                                                                    str_oldlen_8_91)])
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
                                                                    [factor_233
                                                                    pv11_list_h_220]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_220]
                                                                    (lam pv11_pair_a_204
                                                                    (lam pv11_pair_b_205
                                                                    (case
                                                                    pv11_pair_b_205
                                                                    (lam pv11_list_h_214
                                                                    (lam pv11_list_t_215
                                                                    (case
                                                                    [(force
                                                                    (builtin nullList))
                                                                    pv11_list_t_215]
                                                                    (error)
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_204
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (con unit ())))))
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_204
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))))))]))))
                                                                    [(force
                                                                    (builtin headList))
                                                                    v3_shape_tail_213_59]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_213_59]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    pv11_pair_b_207]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    pv11_pair_b_207]]))))))))
                                                                    (error))))
                                                                 (error))))))))))))))))
                                   (error)))
                                [(force (builtin headList)) pv11_list_t_231]]))
                          (error))))
                    (error)))))))))
     (lam ctx_234
       [f_chooseData_232
         ctx_234
         (con bool True)
         (con bool False)
         (con bool False)
         (con bool False)
         (con bool False)])])
  (force (builtin chooseData))])