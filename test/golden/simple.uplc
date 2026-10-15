(program 1.1.0
[(lam f_ifThenElse_4258
   [(lam f_headList_4259
      [(lam f_tailList_4260
         [(lam f_nullList_4261
            [(lam f_fstPair_4262
               [(lam f_sndPair_4263
                  (lam ctx_0
                    (force
                      [f_ifThenElse_4258
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_4158 (con integer 0))
                            (lam choose_data_case_4157 (con integer 1))
                            (lam choose_data_case_4156 (con integer 2))
                            (lam choose_data_case_4155 (con integer 3))
                            (lam choose_data_case_4154 (con integer 4))
                            (lam choose_data_case_4153 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_4161
                             (force
                               [f_ifThenElse_4258
                                 [(builtin equalsInteger)
                                   [f_fstPair_4262 v3_ctx_pair_4161]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_4164
                                      (force
                                        [f_ifThenElse_4258
                                          [f_nullList_4261 v3_ctx_fields_4164]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_120_4166
                                               [(lam CONTRACT_TRANSACTION_4167
                                                  (force
                                                    [f_ifThenElse_4258
                                                      [f_nullList_4261
                                                        v3_shape_tail_120_4166]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_122_4169
                                                           [(lam CONTRACT_REDEEMER_4170
                                                              (force
                                                                [f_ifThenElse_4258
                                                                  [f_nullList_4261
                                                                    v3_shape_tail_122_4169]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_124_4172
                                                                    [(lam SCRIPT_INFO_4173
                                                                    (force
                                                                    [f_ifThenElse_4258
                                                                    [f_nullList_4261
                                                                    v3_shape_tail_124_4172]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4258
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    CONTRACT_TRANSACTION_4167
                                                                    (lam choose_data_case_4180
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4179
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4178
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4177
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4176
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4175
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_4183
                                                                    (force
                                                                    [f_ifThenElse_4258
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4262
                                                                    v3_txinfo_pair_4183]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_4186
                                                                    (force
                                                                    [f_ifThenElse_4258
                                                                    [f_nullList_4261
                                                                    v3_txinfo_fields_4186]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_45_4188
                                                                    (force
                                                                    [f_ifThenElse_4258
                                                                    [f_nullList_4261
                                                                    v3_shape_tail_45_4188]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_47_4190
                                                                    (force
                                                                    [f_ifThenElse_4258
                                                                    [f_nullList_4261
                                                                    v3_shape_tail_47_4190]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_49_4192
                                                                    (force
                                                                    [f_ifThenElse_4258
                                                                    [f_nullList_4261
                                                                    v3_shape_tail_49_4192]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_51_4194
                                                                    (force
                                                                    [f_ifThenElse_4258
                                                                    [f_nullList_4261
                                                                    v3_shape_tail_51_4194]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_53_4196
                                                                    (force
                                                                    [f_ifThenElse_4258
                                                                    [f_nullList_4261
                                                                    v3_shape_tail_53_4196]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_55_4198
                                                                    (force
                                                                    [f_ifThenElse_4258
                                                                    [f_nullList_4261
                                                                    v3_shape_tail_55_4198]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_57_4200
                                                                    (force
                                                                    [f_ifThenElse_4258
                                                                    [f_nullList_4261
                                                                    v3_shape_tail_57_4200]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_59_4202
                                                                    (force
                                                                    [f_ifThenElse_4258
                                                                    [f_nullList_4261
                                                                    v3_shape_tail_59_4202]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_61_4204
                                                                    (force
                                                                    [f_ifThenElse_4258
                                                                    [f_nullList_4261
                                                                    v3_shape_tail_61_4204]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_63_4206
                                                                    (force
                                                                    [f_ifThenElse_4258
                                                                    [f_nullList_4261
                                                                    v3_shape_tail_63_4206]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_65_4208
                                                                    (force
                                                                    [f_ifThenElse_4258
                                                                    [f_nullList_4261
                                                                    v3_shape_tail_65_4208]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_67_4210
                                                                    (force
                                                                    [f_ifThenElse_4258
                                                                    [f_nullList_4261
                                                                    v3_shape_tail_67_4210]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_69_4212
                                                                    (force
                                                                    [f_ifThenElse_4258
                                                                    [f_nullList_4261
                                                                    v3_shape_tail_69_4212]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_71_4214
                                                                    (force
                                                                    [f_ifThenElse_4258
                                                                    [f_nullList_4261
                                                                    v3_shape_tail_71_4214]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_73_4216
                                                                    (force
                                                                    [f_ifThenElse_4258
                                                                    [f_nullList_4261
                                                                    v3_shape_tail_73_4216]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4258
                                                                    [f_nullList_4261
                                                                    [f_tailList_4260
                                                                    v3_shape_tail_73_4216]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4258
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_4173
                                                                    (lam choose_data_case_4225
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4224
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4223
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4222
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4221
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4220
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_4228
                                                                    (force
                                                                    [f_ifThenElse_4258
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4262
                                                                    v3_si_pair_4228]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_4231
                                                                    (force
                                                                    [f_ifThenElse_4258
                                                                    [f_nullList_4261
                                                                    v3_si_fields_4231]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_24_4233
                                                                    [(lam CURRENT_SPENDING_UTXO_4234
                                                                    (force
                                                                    [f_ifThenElse_4258
                                                                    [f_nullList_4261
                                                                    v3_shape_tail_24_4233]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_26_4236
                                                                    [(lam v3_maybeDatum_4237
                                                                    (force
                                                                    [f_ifThenElse_4258
                                                                    [f_nullList_4261
                                                                    v3_shape_tail_26_4236]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4258
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_4237
                                                                    (lam choose_data_case_4244
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4243
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4242
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4241
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4240
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4239
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_4247
                                                                    (force
                                                                    [f_ifThenElse_4258
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4262
                                                                    v3_md_pair_4247]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_4250
                                                                    (force
                                                                    [f_ifThenElse_4258
                                                                    [f_nullList_4261
                                                                    v3_md_fields_4250]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_8_4252
                                                                    [(lam CONTRACT_DATUM_4253
                                                                    (force
                                                                    [f_ifThenElse_4258
                                                                    [f_nullList_4261
                                                                    v3_shape_tail_8_4252]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4258
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 1000)
                                                                    [(builtin unIData)
                                                                    [f_headList_4259
                                                                    [f_sndPair_4263
                                                                    [(builtin unConstrData)
                                                                    CONTRACT_DATUM_4253]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4259
                                                                    v3_md_fields_4250]])
                                                                    [f_tailList_4260
                                                                    v3_md_fields_4250]])]))
                                                                    [f_sndPair_4263
                                                                    v3_md_pair_4247]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_4237]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4259
                                                                    v3_shape_tail_24_4233]])
                                                                    [f_tailList_4260
                                                                    v3_shape_tail_24_4233]])]))
                                                                    [f_headList_4259
                                                                    v3_si_fields_4231]])
                                                                    [f_tailList_4260
                                                                    v3_si_fields_4231]])]))
                                                                    [f_sndPair_4263
                                                                    v3_si_pair_4228]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_4173]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_4260
                                                                    v3_shape_tail_71_4214]])]))
                                                                    [f_tailList_4260
                                                                    v3_shape_tail_69_4212]])]))
                                                                    [f_tailList_4260
                                                                    v3_shape_tail_67_4210]])]))
                                                                    [f_tailList_4260
                                                                    v3_shape_tail_65_4208]])]))
                                                                    [f_tailList_4260
                                                                    v3_shape_tail_63_4206]])]))
                                                                    [f_tailList_4260
                                                                    v3_shape_tail_61_4204]])]))
                                                                    [f_tailList_4260
                                                                    v3_shape_tail_59_4202]])]))
                                                                    [f_tailList_4260
                                                                    v3_shape_tail_57_4200]])]))
                                                                    [f_tailList_4260
                                                                    v3_shape_tail_55_4198]])]))
                                                                    [f_tailList_4260
                                                                    v3_shape_tail_53_4196]])]))
                                                                    [f_tailList_4260
                                                                    v3_shape_tail_51_4194]])]))
                                                                    [f_tailList_4260
                                                                    v3_shape_tail_49_4192]])]))
                                                                    [f_tailList_4260
                                                                    v3_shape_tail_47_4190]])]))
                                                                    [f_tailList_4260
                                                                    v3_shape_tail_45_4188]])]))
                                                                    [f_tailList_4260
                                                                    v3_txinfo_fields_4186]])]))
                                                                    [f_sndPair_4263
                                                                    v3_txinfo_pair_4183]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    CONTRACT_TRANSACTION_4167]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4259
                                                                    v3_shape_tail_122_4169]])
                                                                    [f_tailList_4260
                                                                    v3_shape_tail_122_4169]])]))
                                                             [f_headList_4259
                                                               v3_shape_tail_120_4166]])
                                                          [f_tailList_4260
                                                            v3_shape_tail_120_4166]])]))
                                                 [f_headList_4259
                                                   v3_ctx_fields_4164]])
                                              [f_tailList_4260
                                                v3_ctx_fields_4164]])]))
                                     [f_sndPair_4263 v3_ctx_pair_4161]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])