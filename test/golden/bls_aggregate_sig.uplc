(program 1.1.0
[(lam f_chooseData_173
   [(lam factor_174
      (lam ctx_0
        (case
          [factor_174 ctx_0]
          (error)
          (case
            [(builtin unConstrData) ctx_0]
            (lam pv11_pair_a_153
              (lam pv11_pair_b_154
                (case
                  [(builtin equalsInteger) pv11_pair_a_153 (con integer 0)]
                  (error)
                  (case
                    pv11_pair_b_154
                    (lam pv11_list_h_171
                      (lam pv11_list_t_172
                        (case
                          pv11_list_t_172
                          (lam pv11_list_h_169
                            (lam pv11_list_t_170
                              (case
                                pv11_list_t_170
                                (lam pv11_list_h_167
                                  (lam pv11_list_t_168
                                    (case
                                      pv11_list_t_168
                                      (lam pv11_list_h_165
                                        (lam pv11_list_t_166 (error)))
                                      (case
                                        [factor_174 pv11_list_h_171]
                                        (error)
                                        (case
                                          [(builtin unConstrData)
                                            pv11_list_h_171]
                                          (lam pv11_pair_a_151
                                            (lam pv11_pair_b_152
                                              (case
                                                [(builtin equalsInteger)
                                                  pv11_pair_a_151
                                                  (con integer 0)]
                                                (error)
                                                (case
                                                  [(force (builtin nullList))
                                                    [(force (builtin tailList))
                                                      [(force
                                                         (builtin dropList))
                                                        (con integer 15)
                                                        pv11_pair_b_152]]]
                                                  (error)
                                                  (case
                                                    [factor_174
                                                      pv11_list_h_167]
                                                    (error)
                                                    (case
                                                      [(builtin unConstrData)
                                                        pv11_list_h_167]
                                                      (lam pv11_pair_a_149
                                                        (lam pv11_pair_b_150
                                                          (case
                                                            [(builtin equalsInteger)
                                                              pv11_pair_a_149
                                                              (con integer 1)]
                                                            (error)
                                                            (case
                                                              pv11_pair_b_150
                                                              (lam pv11_list_h_163
                                                                (lam pv11_list_t_164
                                                                  (case
                                                                    pv11_list_t_164
                                                                    (lam pv11_list_h_161
                                                                    (lam pv11_list_t_162
                                                                    (case
                                                                    pv11_list_t_162
                                                                    (lam pv11_list_h_159
                                                                    (lam pv11_list_t_160
                                                                    (error)))
                                                                    (case
                                                                    [factor_174
                                                                    pv11_list_h_163]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_163]
                                                                    (lam pv11_pair_a_147
                                                                    (lam pv11_pair_b_148
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_147
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_70_59
                                                                    [(lam v3_pay_txid_56_60
                                                                    [(lam v3_shape_tail_71_61
                                                                    [(lam v3_pay_idx_57_62
                                                                    (case
                                                                    v3_shape_tail_71_61
                                                                    (lam pv11_list_h_157
                                                                    (lam pv11_list_t_158
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_173
                                                                    v3_pay_txid_56_60
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_173
                                                                    v3_pay_idx_57_62
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    [(lam v3_maybe_ignore_unit_38_84
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    (case
                                                                    [(builtin bls12_381_finalVerify)
                                                                    [(builtin bls12_381_millerLoop)
                                                                    [(builtin bls12_381_G1_uncompress)
                                                                    (con bytestring #97f1d3a73197d7942695638c4fa9ac0fc3688c4f9774b905a14e3a3f171bac586c55e83ff97a1aeffb3af00adb22c6bb)]
                                                                    [(builtin bls12_381_G2_uncompress)
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_169]]]]]]]
                                                                    [(builtin bls12_381_millerLoop)
                                                                    [(builtin bls12_381_G1_add)
                                                                    [(builtin bls12_381_G1_add)
                                                                    [(builtin bls12_381_G1_uncompress)
                                                                    (con bytestring #9560b19e72ba4cfbfbd70f9f0520266e56b66867cc121e717f9bb7c948d70f4b5ff2f887723c8cfeaad848484ff6a630)]
                                                                    [(builtin bls12_381_G1_uncompress)
                                                                    (con bytestring #957467ef01661798515186269581fd323fc8fd8fb05215d6944b2f2e742400c92778fe84fd1347b97f4159be4451966b)]]
                                                                    [(builtin bls12_381_G1_uncompress)
                                                                    (con bytestring #b5c232890a833355c7f53d6189ba790c5bf90cc1ba28b5c5e21c83b66dea2581d5c4f28ddd40ef4d57da5fdb8d0e60c4)]]
                                                                    [(builtin bls12_381_G2_hashToGroup)
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_169]]]]
                                                                    (con bytestring #424c535f5349475f424c53313233383147325f584d443a5348412d3235365f535357555f524f5f504f505f)]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    (case
                                                                    [factor_174
                                                                    pv11_list_h_161]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_161]
                                                                    (lam pv11_pair_a_145
                                                                    (lam pv11_pair_b_146
                                                                    (case
                                                                    pv11_pair_b_146
                                                                    (lam pv11_list_h_155
                                                                    (lam pv11_list_t_156
                                                                    (case
                                                                    [(force
                                                                    (builtin nullList))
                                                                    pv11_list_t_156]
                                                                    (error)
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_145
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (con unit ())))))
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_145
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))))))]))))
                                                                    [(force
                                                                    (builtin headList))
                                                                    v3_shape_tail_70_59]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_70_59]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    pv11_pair_b_148]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    pv11_pair_b_148]]))))))))
                                                                    (error))))
                                                              (error))))))))))))))))
                                (error))))
                          (error))))
                    (error)))))))))
     (lam ctx_175
       [f_chooseData_173
         ctx_175
         (con bool True)
         (con bool False)
         (con bool False)
         (con bool False)
         (con bool False)])])
  (force (builtin chooseData))])