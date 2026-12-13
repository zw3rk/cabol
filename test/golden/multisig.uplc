(program 1.1.0 [(lam Z_131
  (lam cir_ctx_0
    (case [(builtin unConstrData) cir_ctx_0] (lam pv11_pair_a_149
      (lam pv11_pair_b_150
        (case pv11_pair_a_149 (case pv11_pair_b_150 (lam cir_hd_289_4
          (lam cir_tl_290_5
            (case cir_tl_290_5 (lam cir_hd_291_6
              (lam cir_tl_292_7
                (case cir_tl_292_7 (lam cir_hd_293_8
                  (lam cir_tl_294_9
                    (case cir_tl_294_9 (error) (case [(builtin unConstrData) cir_hd_289_4] (lam pv11_pair_a_147
                      (lam pv11_pair_b_148
                        (case pv11_pair_a_147 (case [(force (builtin tailList)) [(force (builtin dropList)) (con integer 15) pv11_pair_b_148]] (error) [(lam cir_tx_8_30
                          [(lam cir_lst_240_31
                            (case [(builtin unConstrData) cir_hd_293_8] (lam pv11_pair_a_145
                              (lam pv11_pair_b_146
                                (case pv11_pair_a_145 (error) (case pv11_pair_b_146 (lam cir_hd_214_35
                                  (lam cir_tl_215_36
                                    (case cir_tl_215_36 (lam cir_hd_216_37
                                      (lam cir_tl_217_38
                                        (case cir_tl_217_38 (error) (case [(builtin unConstrData) cir_hd_214_35] (lam pv11_pair_a_143
                                          (lam pv11_pair_b_144
                                            (case pv11_pair_a_143 (case pv11_pair_b_144 (lam cir_hd_232_42
                                              (lam cir_tl_233_43
                                                (case cir_tl_233_43 (lam cir_hd_234_44
                                                  (lam cir_tl_235_45
                                                    (case cir_tl_235_45 (error) [(lam cir_probe_238_46
                                                      [(lam cir_probe_236_47
                                                        (case [(builtin unConstrData) cir_hd_216_37] (lam pv11_pair_a_141
                                                          (lam pv11_pair_b_142
                                                            (case pv11_pair_a_141 (case pv11_pair_b_142 (lam cir_hd_224_51
                                                              (lam cir_tl_225_52
                                                                (case cir_tl_225_52 (error) (case [(builtin unConstrData) cir_hd_224_51] (lam pv11_pair_a_139
                                                                  (lam pv11_pair_b_140
                                                                    (case pv11_pair_a_139 (case [(force (builtin tailList)) pv11_pair_b_140] (error) (case pv11_pair_b_140 (lam cir_hd_20_60
                                                                      (lam cir_tl_21_61
                                                                        (case cir_tl_21_61 (error) [Z_131 (lam cir_self_71_71
                                                                            (lam cir_i_72_72
                                                                              (lam cir_acc_73_73
                                                                                (case [(builtin lessThanEqualsInteger) (con integer 3) cir_i_72_72] [(lam k_cirjoin_k_86_81
                                                                                  [(lam cir_probe_100_82
                                                                                    [Z_131 (lam cir_self_109_89
                                                                                        (lam cir_lxs_110_90
                                                                                          (lam cir_lacc_111_91
                                                                                            (case cir_lxs_110_90 (lam cir_hd_114_92
                                                                                              (lam cir_tl_115_93
                                                                                                [(lam cir_bs_118_94
                                                                                                  [cir_self_109_89 cir_self_109_89 cir_tl_115_93 [(builtin addInteger) cir_lacc_111_91 (con integer 1)]])
                                                                                                  [(builtin unBData) cir_hd_114_92]])) (case [(builtin equalsInteger) cir_lacc_111_91 (con integer 3)] (error) [(lam cir_n_147_99
                                                                                              (case [(builtin lessThanInteger) cir_n_147_99 (con integer 0)] (case [(force (builtin dropList)) cir_n_147_99 cir_probe_100_82] (lam cir_hd_159_105
                                                                                                (lam cir_tl_160_106
                                                                                                  [(lam cir_bs_164_107
                                                                                                    [Z_131 (lam cir_self_174_115
                                                                                                        (lam cir_lxs_175_116
                                                                                                          (case cir_lxs_175_116 (lam cir_hd_176_117
                                                                                                            (lam cir_tl_177_118
                                                                                                              (case [(builtin equalsData) cir_hd_176_117 [(builtin bData) cir_bs_164_107]] [cir_self_174_115 cir_self_174_115 cir_tl_177_118] [k_cirjoin_k_86_81 (con bool True)]))) [k_cirjoin_k_86_81 (con bool False)]))) cir_lst_240_31])
                                                                                                    [(builtin unBData) cir_hd_159_105]])) (error)) (error)))
                                                                                              [(builtin subtractInteger) [(builtin addInteger) (con integer 1) cir_i_72_72] (con integer 1)]]))))) cir_probe_100_82 (con integer 0)])
                                                                                    [(builtin unListData) cir_hd_20_60]])
                                                                                  (lam cir_jx_87_76
                                                                                    [(lam k_cirjoin_k_181_79
                                                                                      (force [(force (builtin ifThenElse)) cir_jx_87_76 (delay [k_cirjoin_k_181_79 [(builtin addInteger) cir_acc_73_73 (con integer 1)]]) (delay [k_cirjoin_k_181_79 cir_acc_73_73])]))
                                                                                      (lam cir_jx_182_77
                                                                                        [cir_self_71_71 cir_self_71_71 [(builtin addInteger) cir_i_72_72 (con integer 1)] cir_jx_182_77])])] (case [(builtin lessThanInteger) cir_acc_73_73 (con integer 2)] (con unit ()) (error)))))) (con integer 0) (con integer 0)]))))))))))))))))))
                                                        [(builtin unIData) cir_hd_234_44]])
                                                      [(builtin unBData) cir_hd_232_42]])))))))))))))))))))))))
                            [(builtin unListData) cir_tx_8_30]])
                          [(force (builtin headList)) [(force (builtin dropList)) (con integer 8) pv11_pair_b_148]]])))))))))))))))))))))
  (lam rec_151
    [rec_151 rec_151])])