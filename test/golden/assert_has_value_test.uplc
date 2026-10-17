(program 1.1.0
[(lam f_ifThenElse_5096
   [(lam f_headList_5097
      [(lam f_tailList_5098
         [(lam f_nullList_5099
            [(lam f_fstPair_5100
               [(lam f_sndPair_5101
                  (lam ctx_0
                    (force
                      [f_ifThenElse_5096
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_4986 (con integer 0))
                            (lam choose_data_case_4985 (con integer 1))
                            (lam choose_data_case_4984 (con integer 2))
                            (lam choose_data_case_4983 (con integer 3))
                            (lam choose_data_case_4982 (con integer 4))
                            (lam choose_data_case_4981 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_4989
                             (force
                               [f_ifThenElse_5096
                                 [(builtin equalsInteger)
                                   [f_fstPair_5100 v3_ctx_pair_4989]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_4992
                                      (force
                                        [f_ifThenElse_5096
                                          [f_nullList_5099 v3_ctx_fields_4992]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_140_4994
                                               [(lam D_TRANSACTION_4995
                                                  (force
                                                    [f_ifThenElse_5096
                                                      [f_nullList_5099
                                                        v3_shape_tail_140_4994]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_142_4997
                                                           [(lam D_REDEEMER_4998
                                                              (force
                                                                [f_ifThenElse_5096
                                                                  [f_nullList_5099
                                                                    v3_shape_tail_142_4997]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_144_5000
                                                                    [(lam SCRIPT_INFO_5001
                                                                    (force
                                                                    [f_ifThenElse_5096
                                                                    [f_nullList_5099
                                                                    v3_shape_tail_144_5000]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5096
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    D_TRANSACTION_4995
                                                                    (lam choose_data_case_5008
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5007
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5006
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5005
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5004
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5003
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_5011
                                                                    (force
                                                                    [f_ifThenElse_5096
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_5100
                                                                    v3_txinfo_pair_5011]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_5014
                                                                    (force
                                                                    [f_ifThenElse_5096
                                                                    [f_nullList_5099
                                                                    v3_txinfo_fields_5014]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_65_5016
                                                                    (force
                                                                    [f_ifThenElse_5096
                                                                    [f_nullList_5099
                                                                    v3_shape_tail_65_5016]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_67_5018
                                                                    (force
                                                                    [f_ifThenElse_5096
                                                                    [f_nullList_5099
                                                                    v3_shape_tail_67_5018]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_69_5020
                                                                    (force
                                                                    [f_ifThenElse_5096
                                                                    [f_nullList_5099
                                                                    v3_shape_tail_69_5020]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_71_5022
                                                                    (force
                                                                    [f_ifThenElse_5096
                                                                    [f_nullList_5099
                                                                    v3_shape_tail_71_5022]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_73_5024
                                                                    (force
                                                                    [f_ifThenElse_5096
                                                                    [f_nullList_5099
                                                                    v3_shape_tail_73_5024]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_75_5026
                                                                    (force
                                                                    [f_ifThenElse_5096
                                                                    [f_nullList_5099
                                                                    v3_shape_tail_75_5026]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_77_5028
                                                                    (force
                                                                    [f_ifThenElse_5096
                                                                    [f_nullList_5099
                                                                    v3_shape_tail_77_5028]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_79_5030
                                                                    (force
                                                                    [f_ifThenElse_5096
                                                                    [f_nullList_5099
                                                                    v3_shape_tail_79_5030]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_81_5032
                                                                    (force
                                                                    [f_ifThenElse_5096
                                                                    [f_nullList_5099
                                                                    v3_shape_tail_81_5032]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_83_5034
                                                                    (force
                                                                    [f_ifThenElse_5096
                                                                    [f_nullList_5099
                                                                    v3_shape_tail_83_5034]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_85_5036
                                                                    (force
                                                                    [f_ifThenElse_5096
                                                                    [f_nullList_5099
                                                                    v3_shape_tail_85_5036]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_87_5038
                                                                    (force
                                                                    [f_ifThenElse_5096
                                                                    [f_nullList_5099
                                                                    v3_shape_tail_87_5038]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_89_5040
                                                                    (force
                                                                    [f_ifThenElse_5096
                                                                    [f_nullList_5099
                                                                    v3_shape_tail_89_5040]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_91_5042
                                                                    (force
                                                                    [f_ifThenElse_5096
                                                                    [f_nullList_5099
                                                                    v3_shape_tail_91_5042]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_93_5044
                                                                    (force
                                                                    [f_ifThenElse_5096
                                                                    [f_nullList_5099
                                                                    v3_shape_tail_93_5044]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5096
                                                                    [f_nullList_5099
                                                                    [f_tailList_5098
                                                                    v3_shape_tail_93_5044]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5096
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_5001
                                                                    (lam choose_data_case_5053
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5052
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5051
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5050
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5049
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5048
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_5056
                                                                    (force
                                                                    [f_ifThenElse_5096
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_5100
                                                                    v3_si_pair_5056]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_5059
                                                                    (force
                                                                    [f_ifThenElse_5096
                                                                    [f_nullList_5099
                                                                    v3_si_fields_5059]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_44_5061
                                                                    [(lam CURRENT_SPENDING_UTXO_5062
                                                                    (force
                                                                    [f_ifThenElse_5096
                                                                    [f_nullList_5099
                                                                    v3_shape_tail_44_5061]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_46_5064
                                                                    [(lam v3_maybeDatum_5065
                                                                    (force
                                                                    [f_ifThenElse_5096
                                                                    [f_nullList_5099
                                                                    v3_shape_tail_46_5064]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5096
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_5065
                                                                    (lam choose_data_case_5072
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5071
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5070
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5069
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5068
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5067
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_5075
                                                                    (force
                                                                    [f_ifThenElse_5096
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_5100
                                                                    v3_md_pair_5075]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_5078
                                                                    (force
                                                                    [f_ifThenElse_5096
                                                                    [f_nullList_5099
                                                                    v3_md_fields_5078]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_28_5080
                                                                    [(lam D_DATUM_5081
                                                                    (force
                                                                    [f_ifThenElse_5096
                                                                    [f_nullList_5099
                                                                    v3_shape_tail_28_5080]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5096
                                                                    [(builtin equalsData)
                                                                    [f_headList_5097
                                                                    [f_tailList_5098
                                                                    [f_sndPair_5101
                                                                    [(builtin unConstrData)
                                                                    [f_headList_5097
                                                                    [(builtin unListData)
                                                                    [f_headList_5097
                                                                    [f_tailList_5098
                                                                    [f_tailList_5098
                                                                    [f_sndPair_5101
                                                                    [(builtin unConstrData)
                                                                    D_TRANSACTION_4995]]]]]]]]]]]
                                                                    D_REDEEMER_4998]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_5097
                                                                    v3_md_fields_5078]])
                                                                    [f_tailList_5098
                                                                    v3_md_fields_5078]])]))
                                                                    [f_sndPair_5101
                                                                    v3_md_pair_5075]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_5065]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_5097
                                                                    v3_shape_tail_44_5061]])
                                                                    [f_tailList_5098
                                                                    v3_shape_tail_44_5061]])]))
                                                                    [f_headList_5097
                                                                    v3_si_fields_5059]])
                                                                    [f_tailList_5098
                                                                    v3_si_fields_5059]])]))
                                                                    [f_sndPair_5101
                                                                    v3_si_pair_5056]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_5001]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_5098
                                                                    v3_shape_tail_91_5042]])]))
                                                                    [f_tailList_5098
                                                                    v3_shape_tail_89_5040]])]))
                                                                    [f_tailList_5098
                                                                    v3_shape_tail_87_5038]])]))
                                                                    [f_tailList_5098
                                                                    v3_shape_tail_85_5036]])]))
                                                                    [f_tailList_5098
                                                                    v3_shape_tail_83_5034]])]))
                                                                    [f_tailList_5098
                                                                    v3_shape_tail_81_5032]])]))
                                                                    [f_tailList_5098
                                                                    v3_shape_tail_79_5030]])]))
                                                                    [f_tailList_5098
                                                                    v3_shape_tail_77_5028]])]))
                                                                    [f_tailList_5098
                                                                    v3_shape_tail_75_5026]])]))
                                                                    [f_tailList_5098
                                                                    v3_shape_tail_73_5024]])]))
                                                                    [f_tailList_5098
                                                                    v3_shape_tail_71_5022]])]))
                                                                    [f_tailList_5098
                                                                    v3_shape_tail_69_5020]])]))
                                                                    [f_tailList_5098
                                                                    v3_shape_tail_67_5018]])]))
                                                                    [f_tailList_5098
                                                                    v3_shape_tail_65_5016]])]))
                                                                    [f_tailList_5098
                                                                    v3_txinfo_fields_5014]])]))
                                                                    [f_sndPair_5101
                                                                    v3_txinfo_pair_5011]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    D_TRANSACTION_4995]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_5097
                                                                    v3_shape_tail_142_4997]])
                                                                    [f_tailList_5098
                                                                    v3_shape_tail_142_4997]])]))
                                                             [f_headList_5097
                                                               v3_shape_tail_140_4994]])
                                                          [f_tailList_5098
                                                            v3_shape_tail_140_4994]])]))
                                                 [f_headList_5097
                                                   v3_ctx_fields_4992]])
                                              [f_tailList_5098
                                                v3_ctx_fields_4992]])]))
                                     [f_sndPair_5101 v3_ctx_pair_4989]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])