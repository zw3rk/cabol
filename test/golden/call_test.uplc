(program 1.1.0
[(lam f_ifThenElse_4261
   [(lam f_headList_4262
      [(lam f_tailList_4263
         [(lam f_nullList_4264
            [(lam f_fstPair_4265
               [(lam f_sndPair_4266
                  (lam ctx_0
                    (force
                      [f_ifThenElse_4261
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_4161 (con integer 0))
                            (lam choose_data_case_4160 (con integer 1))
                            (lam choose_data_case_4159 (con integer 2))
                            (lam choose_data_case_4158 (con integer 3))
                            (lam choose_data_case_4157 (con integer 4))
                            (lam choose_data_case_4156 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_4164
                             (force
                               [f_ifThenElse_4261
                                 [(builtin equalsInteger)
                                   [f_fstPair_4265 v3_ctx_pair_4164]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_4167
                                      (force
                                        [f_ifThenElse_4261
                                          [f_nullList_4264 v3_ctx_fields_4167]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_122_4169
                                               [(lam D_TRANSACTION_4170
                                                  (force
                                                    [f_ifThenElse_4261
                                                      [f_nullList_4264
                                                        v3_shape_tail_122_4169]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_124_4172
                                                           [(lam D_REDEEMER_4173
                                                              (force
                                                                [f_ifThenElse_4261
                                                                  [f_nullList_4264
                                                                    v3_shape_tail_124_4172]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_126_4175
                                                                    [(lam SCRIPT_INFO_4176
                                                                    (force
                                                                    [f_ifThenElse_4261
                                                                    [f_nullList_4264
                                                                    v3_shape_tail_126_4175]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4261
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    D_TRANSACTION_4170
                                                                    (lam choose_data_case_4183
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4182
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4181
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4180
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4179
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4178
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_4186
                                                                    (force
                                                                    [f_ifThenElse_4261
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4265
                                                                    v3_txinfo_pair_4186]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_4189
                                                                    (force
                                                                    [f_ifThenElse_4261
                                                                    [f_nullList_4264
                                                                    v3_txinfo_fields_4189]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_47_4191
                                                                    (force
                                                                    [f_ifThenElse_4261
                                                                    [f_nullList_4264
                                                                    v3_shape_tail_47_4191]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_49_4193
                                                                    (force
                                                                    [f_ifThenElse_4261
                                                                    [f_nullList_4264
                                                                    v3_shape_tail_49_4193]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_51_4195
                                                                    (force
                                                                    [f_ifThenElse_4261
                                                                    [f_nullList_4264
                                                                    v3_shape_tail_51_4195]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_53_4197
                                                                    (force
                                                                    [f_ifThenElse_4261
                                                                    [f_nullList_4264
                                                                    v3_shape_tail_53_4197]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_55_4199
                                                                    (force
                                                                    [f_ifThenElse_4261
                                                                    [f_nullList_4264
                                                                    v3_shape_tail_55_4199]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_57_4201
                                                                    (force
                                                                    [f_ifThenElse_4261
                                                                    [f_nullList_4264
                                                                    v3_shape_tail_57_4201]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_59_4203
                                                                    (force
                                                                    [f_ifThenElse_4261
                                                                    [f_nullList_4264
                                                                    v3_shape_tail_59_4203]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_61_4205
                                                                    (force
                                                                    [f_ifThenElse_4261
                                                                    [f_nullList_4264
                                                                    v3_shape_tail_61_4205]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_63_4207
                                                                    (force
                                                                    [f_ifThenElse_4261
                                                                    [f_nullList_4264
                                                                    v3_shape_tail_63_4207]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_65_4209
                                                                    (force
                                                                    [f_ifThenElse_4261
                                                                    [f_nullList_4264
                                                                    v3_shape_tail_65_4209]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_67_4211
                                                                    (force
                                                                    [f_ifThenElse_4261
                                                                    [f_nullList_4264
                                                                    v3_shape_tail_67_4211]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_69_4213
                                                                    (force
                                                                    [f_ifThenElse_4261
                                                                    [f_nullList_4264
                                                                    v3_shape_tail_69_4213]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_71_4215
                                                                    (force
                                                                    [f_ifThenElse_4261
                                                                    [f_nullList_4264
                                                                    v3_shape_tail_71_4215]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_73_4217
                                                                    (force
                                                                    [f_ifThenElse_4261
                                                                    [f_nullList_4264
                                                                    v3_shape_tail_73_4217]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_75_4219
                                                                    (force
                                                                    [f_ifThenElse_4261
                                                                    [f_nullList_4264
                                                                    v3_shape_tail_75_4219]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4261
                                                                    [f_nullList_4264
                                                                    [f_tailList_4263
                                                                    v3_shape_tail_75_4219]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4261
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_4176
                                                                    (lam choose_data_case_4228
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4227
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4226
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4225
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4224
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4223
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_4231
                                                                    (force
                                                                    [f_ifThenElse_4261
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4265
                                                                    v3_si_pair_4231]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_4234
                                                                    (force
                                                                    [f_ifThenElse_4261
                                                                    [f_nullList_4264
                                                                    v3_si_fields_4234]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_26_4236
                                                                    [(lam CURRENT_SPENDING_UTXO_4237
                                                                    (force
                                                                    [f_ifThenElse_4261
                                                                    [f_nullList_4264
                                                                    v3_shape_tail_26_4236]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_28_4239
                                                                    [(lam v3_maybeDatum_4240
                                                                    (force
                                                                    [f_ifThenElse_4261
                                                                    [f_nullList_4264
                                                                    v3_shape_tail_28_4239]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4261
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_4240
                                                                    (lam choose_data_case_4247
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4246
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4245
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4244
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4243
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4242
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_4250
                                                                    (force
                                                                    [f_ifThenElse_4261
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4265
                                                                    v3_md_pair_4250]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_4253
                                                                    (force
                                                                    [f_ifThenElse_4261
                                                                    [f_nullList_4264
                                                                    v3_md_fields_4253]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_10_4255
                                                                    [(lam D_DATUM_4256
                                                                    (force
                                                                    [f_ifThenElse_4261
                                                                    [f_nullList_4264
                                                                    v3_shape_tail_10_4255]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4261
                                                                    [(builtin equalsByteString)
                                                                    [(builtin sha2_256)
                                                                    (con bytestring #68656c6c6f)]
                                                                    [(builtin sha2_256)
                                                                    (con bytestring #68656c6c6f)]]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4262
                                                                    v3_md_fields_4253]])
                                                                    [f_tailList_4263
                                                                    v3_md_fields_4253]])]))
                                                                    [f_sndPair_4266
                                                                    v3_md_pair_4250]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_4240]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4262
                                                                    v3_shape_tail_26_4236]])
                                                                    [f_tailList_4263
                                                                    v3_shape_tail_26_4236]])]))
                                                                    [f_headList_4262
                                                                    v3_si_fields_4234]])
                                                                    [f_tailList_4263
                                                                    v3_si_fields_4234]])]))
                                                                    [f_sndPair_4266
                                                                    v3_si_pair_4231]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_4176]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_4263
                                                                    v3_shape_tail_73_4217]])]))
                                                                    [f_tailList_4263
                                                                    v3_shape_tail_71_4215]])]))
                                                                    [f_tailList_4263
                                                                    v3_shape_tail_69_4213]])]))
                                                                    [f_tailList_4263
                                                                    v3_shape_tail_67_4211]])]))
                                                                    [f_tailList_4263
                                                                    v3_shape_tail_65_4209]])]))
                                                                    [f_tailList_4263
                                                                    v3_shape_tail_63_4207]])]))
                                                                    [f_tailList_4263
                                                                    v3_shape_tail_61_4205]])]))
                                                                    [f_tailList_4263
                                                                    v3_shape_tail_59_4203]])]))
                                                                    [f_tailList_4263
                                                                    v3_shape_tail_57_4201]])]))
                                                                    [f_tailList_4263
                                                                    v3_shape_tail_55_4199]])]))
                                                                    [f_tailList_4263
                                                                    v3_shape_tail_53_4197]])]))
                                                                    [f_tailList_4263
                                                                    v3_shape_tail_51_4195]])]))
                                                                    [f_tailList_4263
                                                                    v3_shape_tail_49_4193]])]))
                                                                    [f_tailList_4263
                                                                    v3_shape_tail_47_4191]])]))
                                                                    [f_tailList_4263
                                                                    v3_txinfo_fields_4189]])]))
                                                                    [f_sndPair_4266
                                                                    v3_txinfo_pair_4186]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    D_TRANSACTION_4170]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4262
                                                                    v3_shape_tail_124_4172]])
                                                                    [f_tailList_4263
                                                                    v3_shape_tail_124_4172]])]))
                                                             [f_headList_4262
                                                               v3_shape_tail_122_4169]])
                                                          [f_tailList_4263
                                                            v3_shape_tail_122_4169]])]))
                                                 [f_headList_4262
                                                   v3_ctx_fields_4167]])
                                              [f_tailList_4263
                                                v3_ctx_fields_4167]])]))
                                     [f_sndPair_4266 v3_ctx_pair_4164]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])