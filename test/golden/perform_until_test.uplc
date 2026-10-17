(program 1.1.0
[(lam f_ifThenElse_5130
   [(lam f_headList_5131
      [(lam f_tailList_5132
         [(lam f_nullList_5133
            [(lam f_fstPair_5134
               [(lam f_sndPair_5135
                  (lam ctx_0
                    (force
                      [f_ifThenElse_5130
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_5019 (con integer 0))
                            (lam choose_data_case_5018 (con integer 1))
                            (lam choose_data_case_5017 (con integer 2))
                            (lam choose_data_case_5016 (con integer 3))
                            (lam choose_data_case_5015 (con integer 4))
                            (lam choose_data_case_5014 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_5022
                             (force
                               [f_ifThenElse_5130
                                 [(builtin equalsInteger)
                                   [f_fstPair_5134 v3_ctx_pair_5022]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_5025
                                      (force
                                        [f_ifThenElse_5130
                                          [f_nullList_5133 v3_ctx_fields_5025]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_126_5027
                                               [(lam v3txInfo_5028
                                                  (force
                                                    [f_ifThenElse_5130
                                                      [f_nullList_5133
                                                        v3_shape_tail_126_5027]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_128_5030
                                                           [(lam v3redeemer_5031
                                                              (force
                                                                [f_ifThenElse_5130
                                                                  [f_nullList_5133
                                                                    v3_shape_tail_128_5030]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_130_5033
                                                                    [(lam SCRIPT_INFO_5034
                                                                    (force
                                                                    [f_ifThenElse_5130
                                                                    [f_nullList_5133
                                                                    v3_shape_tail_130_5033]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5130
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3txInfo_5028
                                                                    (lam choose_data_case_5041
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5040
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5039
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5038
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5037
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5036
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_5044
                                                                    (force
                                                                    [f_ifThenElse_5130
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_5134
                                                                    v3_txinfo_pair_5044]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_5047
                                                                    (force
                                                                    [f_ifThenElse_5130
                                                                    [f_nullList_5133
                                                                    v3_txinfo_fields_5047]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_51_5049
                                                                    (force
                                                                    [f_ifThenElse_5130
                                                                    [f_nullList_5133
                                                                    v3_shape_tail_51_5049]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_53_5051
                                                                    (force
                                                                    [f_ifThenElse_5130
                                                                    [f_nullList_5133
                                                                    v3_shape_tail_53_5051]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_55_5053
                                                                    (force
                                                                    [f_ifThenElse_5130
                                                                    [f_nullList_5133
                                                                    v3_shape_tail_55_5053]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_57_5055
                                                                    (force
                                                                    [f_ifThenElse_5130
                                                                    [f_nullList_5133
                                                                    v3_shape_tail_57_5055]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_59_5057
                                                                    (force
                                                                    [f_ifThenElse_5130
                                                                    [f_nullList_5133
                                                                    v3_shape_tail_59_5057]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_61_5059
                                                                    (force
                                                                    [f_ifThenElse_5130
                                                                    [f_nullList_5133
                                                                    v3_shape_tail_61_5059]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_63_5061
                                                                    (force
                                                                    [f_ifThenElse_5130
                                                                    [f_nullList_5133
                                                                    v3_shape_tail_63_5061]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_65_5063
                                                                    (force
                                                                    [f_ifThenElse_5130
                                                                    [f_nullList_5133
                                                                    v3_shape_tail_65_5063]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_67_5065
                                                                    (force
                                                                    [f_ifThenElse_5130
                                                                    [f_nullList_5133
                                                                    v3_shape_tail_67_5065]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_69_5067
                                                                    (force
                                                                    [f_ifThenElse_5130
                                                                    [f_nullList_5133
                                                                    v3_shape_tail_69_5067]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_71_5069
                                                                    (force
                                                                    [f_ifThenElse_5130
                                                                    [f_nullList_5133
                                                                    v3_shape_tail_71_5069]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_73_5071
                                                                    (force
                                                                    [f_ifThenElse_5130
                                                                    [f_nullList_5133
                                                                    v3_shape_tail_73_5071]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_75_5073
                                                                    (force
                                                                    [f_ifThenElse_5130
                                                                    [f_nullList_5133
                                                                    v3_shape_tail_75_5073]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_77_5075
                                                                    (force
                                                                    [f_ifThenElse_5130
                                                                    [f_nullList_5133
                                                                    v3_shape_tail_77_5075]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_79_5077
                                                                    (force
                                                                    [f_ifThenElse_5130
                                                                    [f_nullList_5133
                                                                    v3_shape_tail_79_5077]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5130
                                                                    [f_nullList_5133
                                                                    [f_tailList_5132
                                                                    v3_shape_tail_79_5077]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5130
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_5034
                                                                    (lam choose_data_case_5086
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5085
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5084
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5083
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5082
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5081
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_5089
                                                                    (force
                                                                    [f_ifThenElse_5130
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_5134
                                                                    v3_si_pair_5089]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_5092
                                                                    (force
                                                                    [f_ifThenElse_5130
                                                                    [f_nullList_5133
                                                                    v3_si_fields_5092]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_30_5094
                                                                    [(lam CURRENT_SPENDING_UTXO_5095
                                                                    (force
                                                                    [f_ifThenElse_5130
                                                                    [f_nullList_5133
                                                                    v3_shape_tail_30_5094]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_32_5097
                                                                    [(lam v3_maybeDatum_5098
                                                                    (force
                                                                    [f_ifThenElse_5130
                                                                    [f_nullList_5133
                                                                    v3_shape_tail_32_5097]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5130
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_5098
                                                                    (lam choose_data_case_5105
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5104
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5103
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5102
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5101
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5100
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_5108
                                                                    (force
                                                                    [f_ifThenElse_5130
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_5134
                                                                    v3_md_pair_5108]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_5111
                                                                    (force
                                                                    [f_ifThenElse_5130
                                                                    [f_nullList_5133
                                                                    v3_md_fields_5111]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_14_5113
                                                                    [(lam TEST_DATUM_5114
                                                                    (force
                                                                    [f_ifThenElse_5130
                                                                    [f_nullList_5133
                                                                    v3_shape_tail_14_5113]
                                                                    (delay
                                                                    [(lam f_5124
                                                                    [(lam x_5127
                                                                    [f_5124
                                                                    (lam v_5128
                                                                    [x_5127
                                                                    x_5127
                                                                    v_5128])])
                                                                    (lam x_5125
                                                                    [f_5124
                                                                    (lam v_5126
                                                                    [x_5125
                                                                    x_5125
                                                                    v_5126])])])
                                                                    (lam self_2_5116
                                                                    (lam COUNTER_5117
                                                                    (lam TOTAL_5118
                                                                    (force
                                                                    [f_ifThenElse_5130
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_5131
                                                                    [f_sndPair_5135
                                                                    [(builtin unConstrData)
                                                                    TEST_DATUM_5114]]]]
                                                                    COUNTER_5117]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam add_result_10_5119
                                                                    [self_2_5116
                                                                    add_result_10_5119
                                                                    [(builtin addInteger)
                                                                    TOTAL_5118
                                                                    add_result_10_5119]])
                                                                    [(builtin addInteger)
                                                                    COUNTER_5117
                                                                    (con integer 1)]])]))))
                                                                    (con integer 0)
                                                                    (con integer 0)])
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_5131
                                                                    v3_md_fields_5111]])
                                                                    [f_tailList_5132
                                                                    v3_md_fields_5111]])]))
                                                                    [f_sndPair_5135
                                                                    v3_md_pair_5108]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_5098]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_5131
                                                                    v3_shape_tail_30_5094]])
                                                                    [f_tailList_5132
                                                                    v3_shape_tail_30_5094]])]))
                                                                    [f_headList_5131
                                                                    v3_si_fields_5092]])
                                                                    [f_tailList_5132
                                                                    v3_si_fields_5092]])]))
                                                                    [f_sndPair_5135
                                                                    v3_si_pair_5089]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_5034]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_5132
                                                                    v3_shape_tail_77_5075]])]))
                                                                    [f_tailList_5132
                                                                    v3_shape_tail_75_5073]])]))
                                                                    [f_tailList_5132
                                                                    v3_shape_tail_73_5071]])]))
                                                                    [f_tailList_5132
                                                                    v3_shape_tail_71_5069]])]))
                                                                    [f_tailList_5132
                                                                    v3_shape_tail_69_5067]])]))
                                                                    [f_tailList_5132
                                                                    v3_shape_tail_67_5065]])]))
                                                                    [f_tailList_5132
                                                                    v3_shape_tail_65_5063]])]))
                                                                    [f_tailList_5132
                                                                    v3_shape_tail_63_5061]])]))
                                                                    [f_tailList_5132
                                                                    v3_shape_tail_61_5059]])]))
                                                                    [f_tailList_5132
                                                                    v3_shape_tail_59_5057]])]))
                                                                    [f_tailList_5132
                                                                    v3_shape_tail_57_5055]])]))
                                                                    [f_tailList_5132
                                                                    v3_shape_tail_55_5053]])]))
                                                                    [f_tailList_5132
                                                                    v3_shape_tail_53_5051]])]))
                                                                    [f_tailList_5132
                                                                    v3_shape_tail_51_5049]])]))
                                                                    [f_tailList_5132
                                                                    v3_txinfo_fields_5047]])]))
                                                                    [f_sndPair_5135
                                                                    v3_txinfo_pair_5044]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3txInfo_5028]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_5131
                                                                    v3_shape_tail_128_5030]])
                                                                    [f_tailList_5132
                                                                    v3_shape_tail_128_5030]])]))
                                                             [f_headList_5131
                                                               v3_shape_tail_126_5027]])
                                                          [f_tailList_5132
                                                            v3_shape_tail_126_5027]])]))
                                                 [f_headList_5131
                                                   v3_ctx_fields_5025]])
                                              [f_tailList_5132
                                                v3_ctx_fields_5025]])]))
                                     [f_sndPair_5135 v3_ctx_pair_5022]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])