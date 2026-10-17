(program 1.1.0
[(lam f_ifThenElse_4122
   [(lam f_headList_4123
      [(lam f_tailList_4124
         [(lam f_nullList_4125
            [(lam f_fstPair_4126
               [(lam f_sndPair_4127
                  (lam ctx_0
                    (force
                      [f_ifThenElse_4122
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_4025 (con integer 0))
                            (lam choose_data_case_4024 (con integer 1))
                            (lam choose_data_case_4023 (con integer 2))
                            (lam choose_data_case_4022 (con integer 3))
                            (lam choose_data_case_4021 (con integer 4))
                            (lam choose_data_case_4020 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_4028
                             (force
                               [f_ifThenElse_4122
                                 [(builtin equalsInteger)
                                   [f_fstPair_4126 v3_ctx_pair_4028]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_4031
                                      (force
                                        [f_ifThenElse_4122
                                          [f_nullList_4125 v3_ctx_fields_4031]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_114_4033
                                               [(lam DUMMY_TRANSACTION_4034
                                                  (force
                                                    [f_ifThenElse_4122
                                                      [f_nullList_4125
                                                        v3_shape_tail_114_4033]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_116_4036
                                                           [(lam DUMMY_REDEEMER_4037
                                                              (force
                                                                [f_ifThenElse_4122
                                                                  [f_nullList_4125
                                                                    v3_shape_tail_116_4036]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_118_4039
                                                                    [(lam SCRIPT_INFO_4040
                                                                    (force
                                                                    [f_ifThenElse_4122
                                                                    [f_nullList_4125
                                                                    v3_shape_tail_118_4039]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4122
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    DUMMY_TRANSACTION_4034
                                                                    (lam choose_data_case_4047
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4046
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4045
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4044
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4043
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4042
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_4050
                                                                    (force
                                                                    [f_ifThenElse_4122
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4126
                                                                    v3_txinfo_pair_4050]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_4053
                                                                    (force
                                                                    [f_ifThenElse_4122
                                                                    [f_nullList_4125
                                                                    v3_txinfo_fields_4053]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_39_4055
                                                                    (force
                                                                    [f_ifThenElse_4122
                                                                    [f_nullList_4125
                                                                    v3_shape_tail_39_4055]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_41_4057
                                                                    (force
                                                                    [f_ifThenElse_4122
                                                                    [f_nullList_4125
                                                                    v3_shape_tail_41_4057]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_43_4059
                                                                    (force
                                                                    [f_ifThenElse_4122
                                                                    [f_nullList_4125
                                                                    v3_shape_tail_43_4059]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_45_4061
                                                                    (force
                                                                    [f_ifThenElse_4122
                                                                    [f_nullList_4125
                                                                    v3_shape_tail_45_4061]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_47_4063
                                                                    (force
                                                                    [f_ifThenElse_4122
                                                                    [f_nullList_4125
                                                                    v3_shape_tail_47_4063]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_49_4065
                                                                    (force
                                                                    [f_ifThenElse_4122
                                                                    [f_nullList_4125
                                                                    v3_shape_tail_49_4065]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_51_4067
                                                                    (force
                                                                    [f_ifThenElse_4122
                                                                    [f_nullList_4125
                                                                    v3_shape_tail_51_4067]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_53_4069
                                                                    (force
                                                                    [f_ifThenElse_4122
                                                                    [f_nullList_4125
                                                                    v3_shape_tail_53_4069]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_55_4071
                                                                    (force
                                                                    [f_ifThenElse_4122
                                                                    [f_nullList_4125
                                                                    v3_shape_tail_55_4071]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_57_4073
                                                                    (force
                                                                    [f_ifThenElse_4122
                                                                    [f_nullList_4125
                                                                    v3_shape_tail_57_4073]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_59_4075
                                                                    (force
                                                                    [f_ifThenElse_4122
                                                                    [f_nullList_4125
                                                                    v3_shape_tail_59_4075]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_61_4077
                                                                    (force
                                                                    [f_ifThenElse_4122
                                                                    [f_nullList_4125
                                                                    v3_shape_tail_61_4077]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_63_4079
                                                                    (force
                                                                    [f_ifThenElse_4122
                                                                    [f_nullList_4125
                                                                    v3_shape_tail_63_4079]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_65_4081
                                                                    (force
                                                                    [f_ifThenElse_4122
                                                                    [f_nullList_4125
                                                                    v3_shape_tail_65_4081]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_67_4083
                                                                    (force
                                                                    [f_ifThenElse_4122
                                                                    [f_nullList_4125
                                                                    v3_shape_tail_67_4083]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4122
                                                                    [f_nullList_4125
                                                                    [f_tailList_4124
                                                                    v3_shape_tail_67_4083]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4122
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_4040
                                                                    (lam choose_data_case_4092
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4091
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4090
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4089
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4088
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4087
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_4095
                                                                    (force
                                                                    [f_ifThenElse_4122
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4126
                                                                    v3_si_pair_4095]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_4098
                                                                    (force
                                                                    [f_ifThenElse_4122
                                                                    [f_nullList_4125
                                                                    v3_si_fields_4098]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_18_4100
                                                                    [(lam CURRENT_SPENDING_UTXO_4101
                                                                    (force
                                                                    [f_ifThenElse_4122
                                                                    [f_nullList_4125
                                                                    v3_shape_tail_18_4100]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_20_4103
                                                                    [(lam v3_maybeDatum_4104
                                                                    (force
                                                                    [f_ifThenElse_4122
                                                                    [f_nullList_4125
                                                                    v3_shape_tail_20_4103]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4122
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_4104
                                                                    (lam choose_data_case_4111
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4110
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4109
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4108
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4107
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4106
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_4114
                                                                    (force
                                                                    [f_ifThenElse_4122
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4126
                                                                    v3_md_pair_4114]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_4117
                                                                    (force
                                                                    [f_ifThenElse_4122
                                                                    [f_nullList_4125
                                                                    v3_md_fields_4117]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_2_4119
                                                                    [(lam DUMMY_DATUM_4120
                                                                    (force
                                                                    [f_ifThenElse_4122
                                                                    [f_nullList_4125
                                                                    v3_shape_tail_2_4119]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4123
                                                                    v3_md_fields_4117]])
                                                                    [f_tailList_4124
                                                                    v3_md_fields_4117]])]))
                                                                    [f_sndPair_4127
                                                                    v3_md_pair_4114]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_4104]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4123
                                                                    v3_shape_tail_18_4100]])
                                                                    [f_tailList_4124
                                                                    v3_shape_tail_18_4100]])]))
                                                                    [f_headList_4123
                                                                    v3_si_fields_4098]])
                                                                    [f_tailList_4124
                                                                    v3_si_fields_4098]])]))
                                                                    [f_sndPair_4127
                                                                    v3_si_pair_4095]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_4040]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_4124
                                                                    v3_shape_tail_65_4081]])]))
                                                                    [f_tailList_4124
                                                                    v3_shape_tail_63_4079]])]))
                                                                    [f_tailList_4124
                                                                    v3_shape_tail_61_4077]])]))
                                                                    [f_tailList_4124
                                                                    v3_shape_tail_59_4075]])]))
                                                                    [f_tailList_4124
                                                                    v3_shape_tail_57_4073]])]))
                                                                    [f_tailList_4124
                                                                    v3_shape_tail_55_4071]])]))
                                                                    [f_tailList_4124
                                                                    v3_shape_tail_53_4069]])]))
                                                                    [f_tailList_4124
                                                                    v3_shape_tail_51_4067]])]))
                                                                    [f_tailList_4124
                                                                    v3_shape_tail_49_4065]])]))
                                                                    [f_tailList_4124
                                                                    v3_shape_tail_47_4063]])]))
                                                                    [f_tailList_4124
                                                                    v3_shape_tail_45_4061]])]))
                                                                    [f_tailList_4124
                                                                    v3_shape_tail_43_4059]])]))
                                                                    [f_tailList_4124
                                                                    v3_shape_tail_41_4057]])]))
                                                                    [f_tailList_4124
                                                                    v3_shape_tail_39_4055]])]))
                                                                    [f_tailList_4124
                                                                    v3_txinfo_fields_4053]])]))
                                                                    [f_sndPair_4127
                                                                    v3_txinfo_pair_4050]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    DUMMY_TRANSACTION_4034]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4123
                                                                    v3_shape_tail_116_4036]])
                                                                    [f_tailList_4124
                                                                    v3_shape_tail_116_4036]])]))
                                                             [f_headList_4123
                                                               v3_shape_tail_114_4033]])
                                                          [f_tailList_4124
                                                            v3_shape_tail_114_4033]])]))
                                                 [f_headList_4123
                                                   v3_ctx_fields_4031]])
                                              [f_tailList_4124
                                                v3_ctx_fields_4031]])]))
                                     [f_sndPair_4127 v3_ctx_pair_4028]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])