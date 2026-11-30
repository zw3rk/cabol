(program 1.1.0
[(lam f_chooseData_153
   [(lam factor_154
      (lam ctx_0
        (case
          [factor_154 ctx_0]
          (error)
          (case
            [(builtin unConstrData) ctx_0]
            (lam pv11_pair_a_133
              (lam pv11_pair_b_134
                (case
                  [(builtin equalsInteger) pv11_pair_a_133 (con integer 0)]
                  (error)
                  (case
                    pv11_pair_b_134
                    (lam pv11_list_h_151
                      (lam pv11_list_t_152
                        (case
                          pv11_list_t_152
                          (lam pv11_list_h_149
                            (lam pv11_list_t_150
                              (case
                                pv11_list_t_150
                                (lam pv11_list_h_147
                                  (lam pv11_list_t_148
                                    (case
                                      pv11_list_t_148
                                      (lam pv11_list_h_145
                                        (lam pv11_list_t_146 (error)))
                                      (case
                                        [factor_154 pv11_list_h_151]
                                        (error)
                                        (case
                                          [(builtin unConstrData)
                                            pv11_list_h_151]
                                          (lam pv11_pair_a_131
                                            (lam pv11_pair_b_132
                                              (case
                                                [(builtin equalsInteger)
                                                  pv11_pair_a_131
                                                  (con integer 0)]
                                                (error)
                                                (case
                                                  [(force (builtin nullList))
                                                    [(force (builtin tailList))
                                                      [(force
                                                         (builtin dropList))
                                                        (con integer 15)
                                                        pv11_pair_b_132]]]
                                                  (error)
                                                  (case
                                                    [factor_154
                                                      pv11_list_h_147]
                                                    (error)
                                                    (case
                                                      [(builtin unConstrData)
                                                        pv11_list_h_147]
                                                      (lam pv11_pair_a_129
                                                        (lam pv11_pair_b_130
                                                          (case
                                                            [(builtin equalsInteger)
                                                              pv11_pair_a_129
                                                              (con integer 1)]
                                                            (error)
                                                            (case
                                                              pv11_pair_b_130
                                                              (lam pv11_list_h_143
                                                                (lam pv11_list_t_144
                                                                  (case
                                                                    pv11_list_t_144
                                                                    (lam pv11_list_h_141
                                                                    (lam pv11_list_t_142
                                                                    (case
                                                                    pv11_list_t_142
                                                                    (lam pv11_list_h_139
                                                                    (lam pv11_list_t_140
                                                                    (error)))
                                                                    (case
                                                                    [factor_154
                                                                    pv11_list_h_143]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_143]
                                                                    (lam pv11_pair_a_127
                                                                    (lam pv11_pair_b_128
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_127
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_40_59
                                                                    [(lam v3_pay_txid_26_60
                                                                    [(lam v3_shape_tail_41_61
                                                                    [(lam v3_pay_idx_27_62
                                                                    (case
                                                                    v3_shape_tail_41_61
                                                                    (lam pv11_list_h_137
                                                                    (lam pv11_list_t_138
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_153
                                                                    v3_pay_txid_26_60
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_153
                                                                    v3_pay_idx_27_62
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    [(lam v3_maybe_ignore_unit_8_84
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    (case
                                                                    [(builtin verifySchnorrSecp256k1Signature)
                                                                    (con bytestring #4d4b6cd1361032ca9bd2aeb9d900aa4d45d9ead80ac9423374c451a7254d0766)
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_149]]]]
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_149]]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    (case
                                                                    [factor_154
                                                                    pv11_list_h_141]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_141]
                                                                    (lam pv11_pair_a_125
                                                                    (lam pv11_pair_b_126
                                                                    (case
                                                                    pv11_pair_b_126
                                                                    (lam pv11_list_h_135
                                                                    (lam pv11_list_t_136
                                                                    (case
                                                                    [(force
                                                                    (builtin nullList))
                                                                    pv11_list_t_136]
                                                                    (error)
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_125
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (con unit ())))))
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_125
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))))))]))))
                                                                    [(force
                                                                    (builtin headList))
                                                                    v3_shape_tail_40_59]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_40_59]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    pv11_pair_b_128]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    pv11_pair_b_128]]))))))))
                                                                    (error))))
                                                              (error))))))))))))))))
                                (error))))
                          (error))))
                    (error)))))))))
     (lam ctx_155
       [f_chooseData_153
         ctx_155
         (con bool True)
         (con bool False)
         (con bool False)
         (con bool False)
         (con bool False)])])
  (force (builtin chooseData))])