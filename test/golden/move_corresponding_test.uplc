(program 1.1.0
[(lam f_ifThenElse_4178
   [(lam f_headList_4179
      [(lam f_tailList_4180
         [(lam f_nullList_4181
            [(lam f_fstPair_4182
               [(lam f_sndPair_4183
                  (lam ctx_0
                    (force
                      [f_ifThenElse_4178
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_4079 (con integer 0))
                            (lam choose_data_case_4078 (con integer 1))
                            (lam choose_data_case_4077 (con integer 2))
                            (lam choose_data_case_4076 (con integer 3))
                            (lam choose_data_case_4075 (con integer 4))
                            (lam choose_data_case_4074 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_4082
                             (force
                               [f_ifThenElse_4178
                                 [(builtin equalsInteger)
                                   [f_fstPair_4182 v3_ctx_pair_4082]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_4085
                                      (force
                                        [f_ifThenElse_4178
                                          [f_nullList_4181 v3_ctx_fields_4085]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_122_4087
                                               [(lam D_TRANSACTION_4088
                                                  (force
                                                    [f_ifThenElse_4178
                                                      [f_nullList_4181
                                                        v3_shape_tail_122_4087]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_124_4090
                                                           [(lam D_REDEEMER_4091
                                                              (force
                                                                [f_ifThenElse_4178
                                                                  [f_nullList_4181
                                                                    v3_shape_tail_124_4090]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_126_4093
                                                                    [(lam SCRIPT_INFO_4094
                                                                    (force
                                                                    [f_ifThenElse_4178
                                                                    [f_nullList_4181
                                                                    v3_shape_tail_126_4093]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4178
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    D_TRANSACTION_4088
                                                                    (lam choose_data_case_4101
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4100
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4099
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4098
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4097
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4096
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_4104
                                                                    (force
                                                                    [f_ifThenElse_4178
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4182
                                                                    v3_txinfo_pair_4104]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_4107
                                                                    (force
                                                                    [f_ifThenElse_4178
                                                                    [f_nullList_4181
                                                                    v3_txinfo_fields_4107]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_47_4109
                                                                    (force
                                                                    [f_ifThenElse_4178
                                                                    [f_nullList_4181
                                                                    v3_shape_tail_47_4109]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_49_4111
                                                                    (force
                                                                    [f_ifThenElse_4178
                                                                    [f_nullList_4181
                                                                    v3_shape_tail_49_4111]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_51_4113
                                                                    (force
                                                                    [f_ifThenElse_4178
                                                                    [f_nullList_4181
                                                                    v3_shape_tail_51_4113]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_53_4115
                                                                    (force
                                                                    [f_ifThenElse_4178
                                                                    [f_nullList_4181
                                                                    v3_shape_tail_53_4115]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_55_4117
                                                                    (force
                                                                    [f_ifThenElse_4178
                                                                    [f_nullList_4181
                                                                    v3_shape_tail_55_4117]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_57_4119
                                                                    (force
                                                                    [f_ifThenElse_4178
                                                                    [f_nullList_4181
                                                                    v3_shape_tail_57_4119]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_59_4121
                                                                    (force
                                                                    [f_ifThenElse_4178
                                                                    [f_nullList_4181
                                                                    v3_shape_tail_59_4121]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_61_4123
                                                                    (force
                                                                    [f_ifThenElse_4178
                                                                    [f_nullList_4181
                                                                    v3_shape_tail_61_4123]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_63_4125
                                                                    (force
                                                                    [f_ifThenElse_4178
                                                                    [f_nullList_4181
                                                                    v3_shape_tail_63_4125]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_65_4127
                                                                    (force
                                                                    [f_ifThenElse_4178
                                                                    [f_nullList_4181
                                                                    v3_shape_tail_65_4127]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_67_4129
                                                                    (force
                                                                    [f_ifThenElse_4178
                                                                    [f_nullList_4181
                                                                    v3_shape_tail_67_4129]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_69_4131
                                                                    (force
                                                                    [f_ifThenElse_4178
                                                                    [f_nullList_4181
                                                                    v3_shape_tail_69_4131]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_71_4133
                                                                    (force
                                                                    [f_ifThenElse_4178
                                                                    [f_nullList_4181
                                                                    v3_shape_tail_71_4133]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_73_4135
                                                                    (force
                                                                    [f_ifThenElse_4178
                                                                    [f_nullList_4181
                                                                    v3_shape_tail_73_4135]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_75_4137
                                                                    (force
                                                                    [f_ifThenElse_4178
                                                                    [f_nullList_4181
                                                                    v3_shape_tail_75_4137]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4178
                                                                    [f_nullList_4181
                                                                    [f_tailList_4180
                                                                    v3_shape_tail_75_4137]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4178
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_4094
                                                                    (lam choose_data_case_4146
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4145
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4144
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4143
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4142
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4141
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_4149
                                                                    (force
                                                                    [f_ifThenElse_4178
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4182
                                                                    v3_si_pair_4149]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_4152
                                                                    (force
                                                                    [f_ifThenElse_4178
                                                                    [f_nullList_4181
                                                                    v3_si_fields_4152]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_26_4154
                                                                    [(lam CURRENT_SPENDING_UTXO_4155
                                                                    (force
                                                                    [f_ifThenElse_4178
                                                                    [f_nullList_4181
                                                                    v3_shape_tail_26_4154]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_28_4157
                                                                    [(lam v3_maybeDatum_4158
                                                                    (force
                                                                    [f_ifThenElse_4178
                                                                    [f_nullList_4181
                                                                    v3_shape_tail_28_4157]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4178
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_4158
                                                                    (lam choose_data_case_4165
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4164
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4163
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4162
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4161
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4160
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_4168
                                                                    (force
                                                                    [f_ifThenElse_4178
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4182
                                                                    v3_md_pair_4168]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_4171
                                                                    (force
                                                                    [f_ifThenElse_4178
                                                                    [f_nullList_4181
                                                                    v3_md_fields_4171]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_10_4173
                                                                    [(lam D_DATUM_4174
                                                                    (force
                                                                    [f_ifThenElse_4178
                                                                    [f_nullList_4181
                                                                    v3_shape_tail_10_4173]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4179
                                                                    v3_md_fields_4171]])
                                                                    [f_tailList_4180
                                                                    v3_md_fields_4171]])]))
                                                                    [f_sndPair_4183
                                                                    v3_md_pair_4168]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_4158]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4179
                                                                    v3_shape_tail_26_4154]])
                                                                    [f_tailList_4180
                                                                    v3_shape_tail_26_4154]])]))
                                                                    [f_headList_4179
                                                                    v3_si_fields_4152]])
                                                                    [f_tailList_4180
                                                                    v3_si_fields_4152]])]))
                                                                    [f_sndPair_4183
                                                                    v3_si_pair_4149]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_4094]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_4180
                                                                    v3_shape_tail_73_4135]])]))
                                                                    [f_tailList_4180
                                                                    v3_shape_tail_71_4133]])]))
                                                                    [f_tailList_4180
                                                                    v3_shape_tail_69_4131]])]))
                                                                    [f_tailList_4180
                                                                    v3_shape_tail_67_4129]])]))
                                                                    [f_tailList_4180
                                                                    v3_shape_tail_65_4127]])]))
                                                                    [f_tailList_4180
                                                                    v3_shape_tail_63_4125]])]))
                                                                    [f_tailList_4180
                                                                    v3_shape_tail_61_4123]])]))
                                                                    [f_tailList_4180
                                                                    v3_shape_tail_59_4121]])]))
                                                                    [f_tailList_4180
                                                                    v3_shape_tail_57_4119]])]))
                                                                    [f_tailList_4180
                                                                    v3_shape_tail_55_4117]])]))
                                                                    [f_tailList_4180
                                                                    v3_shape_tail_53_4115]])]))
                                                                    [f_tailList_4180
                                                                    v3_shape_tail_51_4113]])]))
                                                                    [f_tailList_4180
                                                                    v3_shape_tail_49_4111]])]))
                                                                    [f_tailList_4180
                                                                    v3_shape_tail_47_4109]])]))
                                                                    [f_tailList_4180
                                                                    v3_txinfo_fields_4107]])]))
                                                                    [f_sndPair_4183
                                                                    v3_txinfo_pair_4104]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    D_TRANSACTION_4088]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4179
                                                                    v3_shape_tail_124_4090]])
                                                                    [f_tailList_4180
                                                                    v3_shape_tail_124_4090]])]))
                                                             [f_headList_4179
                                                               v3_shape_tail_122_4087]])
                                                          [f_tailList_4180
                                                            v3_shape_tail_122_4087]])]))
                                                 [f_headList_4179
                                                   v3_ctx_fields_4085]])
                                              [f_tailList_4180
                                                v3_ctx_fields_4085]])]))
                                     [f_sndPair_4183 v3_ctx_pair_4082]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])