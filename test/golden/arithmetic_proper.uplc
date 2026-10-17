(program 1.1.0
[(lam f_ifThenElse_5216
   [(lam f_headList_5217
      [(lam f_tailList_5218
         [(lam f_nullList_5219
            [(lam f_fstPair_5220
               [(lam f_sndPair_5221
                  (lam ctx_0
                    (force
                      [f_ifThenElse_5216
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_5104 (con integer 0))
                            (lam choose_data_case_5103 (con integer 1))
                            (lam choose_data_case_5102 (con integer 2))
                            (lam choose_data_case_5101 (con integer 3))
                            (lam choose_data_case_5100 (con integer 4))
                            (lam choose_data_case_5099 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_5107
                             (force
                               [f_ifThenElse_5216
                                 [(builtin equalsInteger)
                                   [f_fstPair_5220 v3_ctx_pair_5107]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_5110
                                      (force
                                        [f_ifThenElse_5216
                                          [f_nullList_5219 v3_ctx_fields_5110]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_138_5112
                                               [(lam CALCULATION_TRANSACTION_5113
                                                  (force
                                                    [f_ifThenElse_5216
                                                      [f_nullList_5219
                                                        v3_shape_tail_138_5112]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_140_5115
                                                           [(lam CALCULATION_REDEEMER_5116
                                                              (force
                                                                [f_ifThenElse_5216
                                                                  [f_nullList_5219
                                                                    v3_shape_tail_140_5115]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_142_5118
                                                                    [(lam SCRIPT_INFO_5119
                                                                    (force
                                                                    [f_ifThenElse_5216
                                                                    [f_nullList_5219
                                                                    v3_shape_tail_142_5118]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5216
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    CALCULATION_TRANSACTION_5113
                                                                    (lam choose_data_case_5126
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5125
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5124
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5123
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5122
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5121
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_5129
                                                                    (force
                                                                    [f_ifThenElse_5216
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_5220
                                                                    v3_txinfo_pair_5129]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_5132
                                                                    (force
                                                                    [f_ifThenElse_5216
                                                                    [f_nullList_5219
                                                                    v3_txinfo_fields_5132]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_63_5134
                                                                    (force
                                                                    [f_ifThenElse_5216
                                                                    [f_nullList_5219
                                                                    v3_shape_tail_63_5134]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_65_5136
                                                                    (force
                                                                    [f_ifThenElse_5216
                                                                    [f_nullList_5219
                                                                    v3_shape_tail_65_5136]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_67_5138
                                                                    (force
                                                                    [f_ifThenElse_5216
                                                                    [f_nullList_5219
                                                                    v3_shape_tail_67_5138]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_69_5140
                                                                    (force
                                                                    [f_ifThenElse_5216
                                                                    [f_nullList_5219
                                                                    v3_shape_tail_69_5140]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_71_5142
                                                                    (force
                                                                    [f_ifThenElse_5216
                                                                    [f_nullList_5219
                                                                    v3_shape_tail_71_5142]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_73_5144
                                                                    (force
                                                                    [f_ifThenElse_5216
                                                                    [f_nullList_5219
                                                                    v3_shape_tail_73_5144]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_75_5146
                                                                    (force
                                                                    [f_ifThenElse_5216
                                                                    [f_nullList_5219
                                                                    v3_shape_tail_75_5146]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_77_5148
                                                                    (force
                                                                    [f_ifThenElse_5216
                                                                    [f_nullList_5219
                                                                    v3_shape_tail_77_5148]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_79_5150
                                                                    (force
                                                                    [f_ifThenElse_5216
                                                                    [f_nullList_5219
                                                                    v3_shape_tail_79_5150]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_81_5152
                                                                    (force
                                                                    [f_ifThenElse_5216
                                                                    [f_nullList_5219
                                                                    v3_shape_tail_81_5152]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_83_5154
                                                                    (force
                                                                    [f_ifThenElse_5216
                                                                    [f_nullList_5219
                                                                    v3_shape_tail_83_5154]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_85_5156
                                                                    (force
                                                                    [f_ifThenElse_5216
                                                                    [f_nullList_5219
                                                                    v3_shape_tail_85_5156]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_87_5158
                                                                    (force
                                                                    [f_ifThenElse_5216
                                                                    [f_nullList_5219
                                                                    v3_shape_tail_87_5158]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_89_5160
                                                                    (force
                                                                    [f_ifThenElse_5216
                                                                    [f_nullList_5219
                                                                    v3_shape_tail_89_5160]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_91_5162
                                                                    (force
                                                                    [f_ifThenElse_5216
                                                                    [f_nullList_5219
                                                                    v3_shape_tail_91_5162]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5216
                                                                    [f_nullList_5219
                                                                    [f_tailList_5218
                                                                    v3_shape_tail_91_5162]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5216
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_5119
                                                                    (lam choose_data_case_5171
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5170
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5169
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5168
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5167
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5166
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_5174
                                                                    (force
                                                                    [f_ifThenElse_5216
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_5220
                                                                    v3_si_pair_5174]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_5177
                                                                    (force
                                                                    [f_ifThenElse_5216
                                                                    [f_nullList_5219
                                                                    v3_si_fields_5177]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_42_5179
                                                                    [(lam CURRENT_SPENDING_UTXO_5180
                                                                    (force
                                                                    [f_ifThenElse_5216
                                                                    [f_nullList_5219
                                                                    v3_shape_tail_42_5179]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_44_5182
                                                                    [(lam v3_maybeDatum_5183
                                                                    (force
                                                                    [f_ifThenElse_5216
                                                                    [f_nullList_5219
                                                                    v3_shape_tail_44_5182]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5216
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_5183
                                                                    (lam choose_data_case_5190
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5189
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5188
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5187
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5186
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5185
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_5193
                                                                    (force
                                                                    [f_ifThenElse_5216
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_5220
                                                                    v3_md_pair_5193]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_5196
                                                                    (force
                                                                    [f_ifThenElse_5216
                                                                    [f_nullList_5219
                                                                    v3_md_fields_5196]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_26_5198
                                                                    [(lam CALCULATION_DATUM_5199
                                                                    (force
                                                                    [f_ifThenElse_5216
                                                                    [f_nullList_5219
                                                                    v3_shape_tail_26_5198]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5216
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_5217
                                                                    [f_sndPair_5221
                                                                    [(builtin unConstrData)
                                                                    CALCULATION_REDEEMER_5116]]]]
                                                                    [(builtin addInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_5217
                                                                    [f_sndPair_5221
                                                                    [(builtin unConstrData)
                                                                    CALCULATION_DATUM_5199]]]]
                                                                    [(builtin quotientInteger)
                                                                    [(builtin multiplyInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_5217
                                                                    [f_sndPair_5221
                                                                    [(builtin unConstrData)
                                                                    CALCULATION_DATUM_5199]]]]
                                                                    [(builtin unIData)
                                                                    [f_headList_5217
                                                                    [f_tailList_5218
                                                                    [f_sndPair_5221
                                                                    [(builtin unConstrData)
                                                                    CALCULATION_DATUM_5199]]]]]]
                                                                    (con integer 100)]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_5217
                                                                    v3_md_fields_5196]])
                                                                    [f_tailList_5218
                                                                    v3_md_fields_5196]])]))
                                                                    [f_sndPair_5221
                                                                    v3_md_pair_5193]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_5183]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_5217
                                                                    v3_shape_tail_42_5179]])
                                                                    [f_tailList_5218
                                                                    v3_shape_tail_42_5179]])]))
                                                                    [f_headList_5217
                                                                    v3_si_fields_5177]])
                                                                    [f_tailList_5218
                                                                    v3_si_fields_5177]])]))
                                                                    [f_sndPair_5221
                                                                    v3_si_pair_5174]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_5119]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_5218
                                                                    v3_shape_tail_89_5160]])]))
                                                                    [f_tailList_5218
                                                                    v3_shape_tail_87_5158]])]))
                                                                    [f_tailList_5218
                                                                    v3_shape_tail_85_5156]])]))
                                                                    [f_tailList_5218
                                                                    v3_shape_tail_83_5154]])]))
                                                                    [f_tailList_5218
                                                                    v3_shape_tail_81_5152]])]))
                                                                    [f_tailList_5218
                                                                    v3_shape_tail_79_5150]])]))
                                                                    [f_tailList_5218
                                                                    v3_shape_tail_77_5148]])]))
                                                                    [f_tailList_5218
                                                                    v3_shape_tail_75_5146]])]))
                                                                    [f_tailList_5218
                                                                    v3_shape_tail_73_5144]])]))
                                                                    [f_tailList_5218
                                                                    v3_shape_tail_71_5142]])]))
                                                                    [f_tailList_5218
                                                                    v3_shape_tail_69_5140]])]))
                                                                    [f_tailList_5218
                                                                    v3_shape_tail_67_5138]])]))
                                                                    [f_tailList_5218
                                                                    v3_shape_tail_65_5136]])]))
                                                                    [f_tailList_5218
                                                                    v3_shape_tail_63_5134]])]))
                                                                    [f_tailList_5218
                                                                    v3_txinfo_fields_5132]])]))
                                                                    [f_sndPair_5221
                                                                    v3_txinfo_pair_5129]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    CALCULATION_TRANSACTION_5113]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_5217
                                                                    v3_shape_tail_140_5115]])
                                                                    [f_tailList_5218
                                                                    v3_shape_tail_140_5115]])]))
                                                             [f_headList_5217
                                                               v3_shape_tail_138_5112]])
                                                          [f_tailList_5218
                                                            v3_shape_tail_138_5112]])]))
                                                 [f_headList_5217
                                                   v3_ctx_fields_5110]])
                                              [f_tailList_5218
                                                v3_ctx_fields_5110]])]))
                                     [f_sndPair_5221 v3_ctx_pair_5107]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])