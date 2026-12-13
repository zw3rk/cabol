(program 1.1.0 [(lam Z_128
  (lam cir_ctx_0
    (case [(builtin unConstrData) cir_ctx_0] (lam pv11_pair_a_150
      (lam pv11_pair_b_151
        (case pv11_pair_a_150 (case pv11_pair_b_151 (lam cir_hd_276_4
          (lam cir_tl_277_5
            (case cir_tl_277_5 (lam cir_hd_278_6
              (lam cir_tl_279_7
                (case cir_tl_279_7 (lam cir_hd_280_8
                  (lam cir_tl_281_9
                    (case cir_tl_281_9 (error) (case [(builtin unConstrData) cir_hd_276_4] (lam pv11_pair_a_148
                      (lam pv11_pair_b_149
                        (case pv11_pair_a_148 (case [(force (builtin tailList)) [(force (builtin dropList)) (con integer 15) pv11_pair_b_149]] (error) [(lam cir_tx_8_30
                          [(lam cir_lst_227_31
                            (case [(builtin unConstrData) cir_hd_280_8] (lam pv11_pair_a_146
                              (lam pv11_pair_b_147
                                (case [(builtin equalsInteger) pv11_pair_a_146 (con integer 1)] (error) (case pv11_pair_b_147 (lam cir_hd_195_36
                                  (lam cir_tl_196_37
                                    (case cir_tl_196_37 (lam cir_hd_197_38
                                      (lam cir_tl_198_39
                                        (case cir_tl_198_39 (error) (case [(builtin unConstrData) cir_hd_195_36] (lam pv11_pair_a_144
                                          (lam pv11_pair_b_145
                                            (case pv11_pair_a_144 (case pv11_pair_b_145 (lam cir_hd_217_43
                                              (lam cir_tl_218_44
                                                (case cir_tl_218_44 (lam cir_hd_219_45
                                                  (lam cir_tl_220_46
                                                    (case cir_tl_220_46 (error) [(lam cir_probe_223_47
                                                      [(lam cir_probe_221_48
                                                        (case pv11_pair_b_147 (lam cir_hd_199_49
                                                          (lam cir_tl_200_50
                                                            (case [(builtin unConstrData) [(force (builtin headList)) cir_tl_200_50]] (lam pv11_pair_a_142
                                                              (lam pv11_pair_b_143
                                                                (case pv11_pair_a_142 (case pv11_pair_b_143 (lam cir_hd_209_55
                                                                  (lam cir_tl_210_56
                                                                    (case cir_tl_210_56 (error) (case [(builtin unConstrData) cir_hd_209_55] (lam pv11_pair_a_140
                                                                      (lam pv11_pair_b_141
                                                                        (case pv11_pair_a_140 (case [(force (builtin tailList)) pv11_pair_b_141] (error) (case [(builtin unConstrData) cir_hd_209_55] (lam pv11_pair_a_138
                                                                          (lam pv11_pair_b_139
                                                                            (case pv11_pair_a_138 (case pv11_pair_b_139 (lam cir_hd_20_64
                                                                              (lam cir_tl_21_65
                                                                                (case cir_tl_21_65 (error) [Z_128 (lam cir_self_71_75
                                                                                    (lam cir_i_72_76
                                                                                      (lam cir_acc_73_77
                                                                                        (case [(builtin lessThanEqualsInteger) (con integer 3) cir_i_72_76] [(lam k_cirjoin_k_86_85
                                                                                          [(lam cir_probe_96_86
                                                                                            [(lam cir_n_110_89
                                                                                              (case [(builtin lessThanInteger) cir_n_110_89 (con integer 0)] (case [(force (builtin dropList)) cir_n_110_89 [(builtin unListData) cir_hd_20_64]] (lam cir_hd_122_95
                                                                                                (lam cir_tl_123_96
                                                                                                  (case [(builtin unConstrData) cir_hd_122_95] (lam pv11_pair_a_136
                                                                                                    (lam pv11_pair_b_137
                                                                                                      (case pv11_pair_a_136 (case [(force (builtin tailList)) pv11_pair_b_137] (error) (case [(builtin unConstrData) cir_hd_122_95] (lam pv11_pair_a_134
                                                                                                        (lam pv11_pair_b_135
                                                                                                          (case pv11_pair_a_134 [(lam cir_bs_145_105
                                                                                                            [Z_128 (lam cir_self_155_113
                                                                                                                (lam cir_lxs_156_114
                                                                                                                  (case cir_lxs_156_114 (lam cir_hd_157_115
                                                                                                                    (lam cir_tl_158_116
                                                                                                                      (case [(builtin equalsData) cir_hd_157_115 [(builtin bData) cir_bs_145_105]] [cir_self_155_113 cir_tl_158_116] [k_cirjoin_k_86_85 (con bool True)]))) [k_cirjoin_k_86_85 (con bool False)]))) [(builtin unListData) cir_tx_8_30]])
                                                                                                            [(builtin unBData) [(force (builtin headList)) pv11_pair_b_135]]]))))))))))) (error)) (error)))
                                                                                              [(builtin subtractInteger) [(builtin addInteger) (con integer 1) cir_i_72_76] (con integer 1)]])
                                                                                            [(builtin unListData) cir_hd_20_64]])
                                                                                          (lam cir_jx_87_80
                                                                                            [(lam k_cirjoin_k_162_83
                                                                                              (force [(force (builtin ifThenElse)) cir_jx_87_80 (delay [k_cirjoin_k_162_83 [(builtin addInteger) cir_acc_73_77 (con integer 1)]]) (delay [k_cirjoin_k_162_83 cir_acc_73_77])]))
                                                                                              (lam cir_jx_163_81
                                                                                                [cir_self_71_75 [(builtin addInteger) cir_i_72_76 (con integer 1)] cir_jx_163_81])])] (case [(builtin lessThanInteger) cir_acc_73_77 (con integer 2)] (con unit ()) (error)))))) (con integer 0) (con integer 0)])))))))))))))))))))))))))
                                                        [(builtin unIData) cir_hd_219_45]])
                                                      [(builtin unBData) cir_hd_217_43]])))))))))))))))))))))))
                            [(builtin unListData) cir_tx_8_30]])
                          [(force (builtin headList)) [(force (builtin dropList)) (con integer 8) pv11_pair_b_149]]])))))))))))))))))))))
  (lam f_129
    [(lam x_130
      [f_129 (lam v_131
          [x_130 x_130 v_131])])
      (lam x_132
        [f_129 (lam v_133
            [x_132 x_132 v_133])])])])