(program 1.1.0
[(lam f_ifThenElse_5218
   [(lam f_headList_5219
      [(lam f_tailList_5220
         [(lam f_nullList_5221
            [(lam f_fstPair_5222
               [(lam f_sndPair_5223
                  (lam ctx_0
                    (force
                      [f_ifThenElse_5218
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_5106 (con integer 0))
                            (lam choose_data_case_5105 (con integer 1))
                            (lam choose_data_case_5104 (con integer 2))
                            (lam choose_data_case_5103 (con integer 3))
                            (lam choose_data_case_5102 (con integer 4))
                            (lam choose_data_case_5101 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_5109
                             (force
                               [f_ifThenElse_5218
                                 [(builtin equalsInteger)
                                   [f_fstPair_5222 v3_ctx_pair_5109]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_5112
                                      (force
                                        [f_ifThenElse_5218
                                          [f_nullList_5221 v3_ctx_fields_5112]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_147_5114
                                               [(lam D_TRANSACTION_5115
                                                  (force
                                                    [f_ifThenElse_5218
                                                      [f_nullList_5221
                                                        v3_shape_tail_147_5114]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_149_5117
                                                           [(lam D_REDEEMER_5118
                                                              (force
                                                                [f_ifThenElse_5218
                                                                  [f_nullList_5221
                                                                    v3_shape_tail_149_5117]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_151_5120
                                                                    [(lam SCRIPT_INFO_5121
                                                                    (force
                                                                    [f_ifThenElse_5218
                                                                    [f_nullList_5221
                                                                    v3_shape_tail_151_5120]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5218
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    D_TRANSACTION_5115
                                                                    (lam choose_data_case_5128
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5127
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5126
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5125
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5124
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5123
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_5131
                                                                    (force
                                                                    [f_ifThenElse_5218
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_5222
                                                                    v3_txinfo_pair_5131]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_5134
                                                                    (force
                                                                    [f_ifThenElse_5218
                                                                    [f_nullList_5221
                                                                    v3_txinfo_fields_5134]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_72_5136
                                                                    (force
                                                                    [f_ifThenElse_5218
                                                                    [f_nullList_5221
                                                                    v3_shape_tail_72_5136]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_74_5138
                                                                    (force
                                                                    [f_ifThenElse_5218
                                                                    [f_nullList_5221
                                                                    v3_shape_tail_74_5138]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_76_5140
                                                                    (force
                                                                    [f_ifThenElse_5218
                                                                    [f_nullList_5221
                                                                    v3_shape_tail_76_5140]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_78_5142
                                                                    (force
                                                                    [f_ifThenElse_5218
                                                                    [f_nullList_5221
                                                                    v3_shape_tail_78_5142]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_80_5144
                                                                    (force
                                                                    [f_ifThenElse_5218
                                                                    [f_nullList_5221
                                                                    v3_shape_tail_80_5144]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_82_5146
                                                                    (force
                                                                    [f_ifThenElse_5218
                                                                    [f_nullList_5221
                                                                    v3_shape_tail_82_5146]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_84_5148
                                                                    (force
                                                                    [f_ifThenElse_5218
                                                                    [f_nullList_5221
                                                                    v3_shape_tail_84_5148]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_86_5150
                                                                    (force
                                                                    [f_ifThenElse_5218
                                                                    [f_nullList_5221
                                                                    v3_shape_tail_86_5150]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_88_5152
                                                                    (force
                                                                    [f_ifThenElse_5218
                                                                    [f_nullList_5221
                                                                    v3_shape_tail_88_5152]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_90_5154
                                                                    (force
                                                                    [f_ifThenElse_5218
                                                                    [f_nullList_5221
                                                                    v3_shape_tail_90_5154]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_92_5156
                                                                    (force
                                                                    [f_ifThenElse_5218
                                                                    [f_nullList_5221
                                                                    v3_shape_tail_92_5156]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_94_5158
                                                                    (force
                                                                    [f_ifThenElse_5218
                                                                    [f_nullList_5221
                                                                    v3_shape_tail_94_5158]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_96_5160
                                                                    (force
                                                                    [f_ifThenElse_5218
                                                                    [f_nullList_5221
                                                                    v3_shape_tail_96_5160]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_98_5162
                                                                    (force
                                                                    [f_ifThenElse_5218
                                                                    [f_nullList_5221
                                                                    v3_shape_tail_98_5162]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_100_5164
                                                                    (force
                                                                    [f_ifThenElse_5218
                                                                    [f_nullList_5221
                                                                    v3_shape_tail_100_5164]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5218
                                                                    [f_nullList_5221
                                                                    [f_tailList_5220
                                                                    v3_shape_tail_100_5164]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5218
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_5121
                                                                    (lam choose_data_case_5173
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5172
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5171
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5170
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5169
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5168
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_5176
                                                                    (force
                                                                    [f_ifThenElse_5218
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_5222
                                                                    v3_si_pair_5176]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_5179
                                                                    (force
                                                                    [f_ifThenElse_5218
                                                                    [f_nullList_5221
                                                                    v3_si_fields_5179]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_51_5181
                                                                    [(lam CURRENT_SPENDING_UTXO_5182
                                                                    (force
                                                                    [f_ifThenElse_5218
                                                                    [f_nullList_5221
                                                                    v3_shape_tail_51_5181]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_53_5184
                                                                    [(lam v3_maybeDatum_5185
                                                                    (force
                                                                    [f_ifThenElse_5218
                                                                    [f_nullList_5221
                                                                    v3_shape_tail_53_5184]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5218
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_5185
                                                                    (lam choose_data_case_5192
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5191
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5190
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5189
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5188
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5187
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_5195
                                                                    (force
                                                                    [f_ifThenElse_5218
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_5222
                                                                    v3_md_pair_5195]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_5198
                                                                    (force
                                                                    [f_ifThenElse_5218
                                                                    [f_nullList_5221
                                                                    v3_md_fields_5198]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_35_5200
                                                                    [(lam D_DATUM_5201
                                                                    (force
                                                                    [f_ifThenElse_5218
                                                                    [f_nullList_5221
                                                                    v3_shape_tail_35_5200]
                                                                    (delay
                                                                    [(lam link_fields_cached_d_datum_5_5205
                                                                    (force
                                                                    [f_ifThenElse_5218
                                                                    [(builtin equalsInteger)
                                                                    (con integer 42)
                                                                    [(builtin unIData)
                                                                    [f_headList_5219
                                                                    link_fields_cached_d_datum_5_5205]]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5218
                                                                    [(builtin equalsInteger)
                                                                    (con integer 42)
                                                                    [(builtin unIData)
                                                                    [f_headList_5219
                                                                    link_fields_cached_d_datum_5_5205]]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5218
                                                                    [(builtin equalsInteger)
                                                                    (con integer 42)
                                                                    [(builtin unIData)
                                                                    [f_headList_5219
                                                                    link_fields_cached_d_datum_5_5205]]]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_sndPair_5223
                                                                    [(builtin unConstrData)
                                                                    D_DATUM_5201]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_5219
                                                                    v3_md_fields_5198]])
                                                                    [f_tailList_5220
                                                                    v3_md_fields_5198]])]))
                                                                    [f_sndPair_5223
                                                                    v3_md_pair_5195]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_5185]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_5219
                                                                    v3_shape_tail_51_5181]])
                                                                    [f_tailList_5220
                                                                    v3_shape_tail_51_5181]])]))
                                                                    [f_headList_5219
                                                                    v3_si_fields_5179]])
                                                                    [f_tailList_5220
                                                                    v3_si_fields_5179]])]))
                                                                    [f_sndPair_5223
                                                                    v3_si_pair_5176]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_5121]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_5220
                                                                    v3_shape_tail_98_5162]])]))
                                                                    [f_tailList_5220
                                                                    v3_shape_tail_96_5160]])]))
                                                                    [f_tailList_5220
                                                                    v3_shape_tail_94_5158]])]))
                                                                    [f_tailList_5220
                                                                    v3_shape_tail_92_5156]])]))
                                                                    [f_tailList_5220
                                                                    v3_shape_tail_90_5154]])]))
                                                                    [f_tailList_5220
                                                                    v3_shape_tail_88_5152]])]))
                                                                    [f_tailList_5220
                                                                    v3_shape_tail_86_5150]])]))
                                                                    [f_tailList_5220
                                                                    v3_shape_tail_84_5148]])]))
                                                                    [f_tailList_5220
                                                                    v3_shape_tail_82_5146]])]))
                                                                    [f_tailList_5220
                                                                    v3_shape_tail_80_5144]])]))
                                                                    [f_tailList_5220
                                                                    v3_shape_tail_78_5142]])]))
                                                                    [f_tailList_5220
                                                                    v3_shape_tail_76_5140]])]))
                                                                    [f_tailList_5220
                                                                    v3_shape_tail_74_5138]])]))
                                                                    [f_tailList_5220
                                                                    v3_shape_tail_72_5136]])]))
                                                                    [f_tailList_5220
                                                                    v3_txinfo_fields_5134]])]))
                                                                    [f_sndPair_5223
                                                                    v3_txinfo_pair_5131]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    D_TRANSACTION_5115]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_5219
                                                                    v3_shape_tail_149_5117]])
                                                                    [f_tailList_5220
                                                                    v3_shape_tail_149_5117]])]))
                                                             [f_headList_5219
                                                               v3_shape_tail_147_5114]])
                                                          [f_tailList_5220
                                                            v3_shape_tail_147_5114]])]))
                                                 [f_headList_5219
                                                   v3_ctx_fields_5112]])
                                              [f_tailList_5220
                                                v3_ctx_fields_5112]])]))
                                     [f_sndPair_5223 v3_ctx_pair_5109]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])