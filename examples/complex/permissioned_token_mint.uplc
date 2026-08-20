(program 1.1.0 (lam ctx
  [(lam CONTROL_SCRIPT
    [(lam v3_ctx_pair
      [(lam v3_ctx_tag
        [(lam v3_shape_tag_equal_181
          (force [(force (builtin ifThenElse)) v3_shape_tag_equal_181 (delay [(lam v3_ctx_fields
              [(lam v3_shape_tail_170
                [(lam PT_TRANSACTION
                  [(lam v3_shape_tail_171
                    [(lam v3_shape_tail_172
                      [(lam SCRIPT_INFO
                        [(lam v3_shape_is_null_173
                          (force [(force (builtin ifThenElse)) v3_shape_is_null_173 (delay [(lam v3_txinfo_pair
                              [(lam v3_txinfo_tag
                                [(lam v3_shape_tag_equal_165
                                  (force [(force (builtin ifThenElse)) v3_shape_tag_equal_165 (delay [(lam v3_txinfo_fields
                                      [(lam v3_shape_tail_131
                                        [(lam v3_shape_tail_132
                                          [(lam v3_shape_tail_133
                                            [(lam v3_shape_tail_134
                                              [(lam v3_shape_tail_135
                                                [(lam v3_shape_tail_136
                                                  [(lam v3_shape_tail_137
                                                    [(lam v3_shape_tail_138
                                                      [(lam v3_shape_tail_139
                                                        [(lam v3_shape_tail_140
                                                          [(lam v3_shape_tail_141
                                                            [(lam v3_shape_tail_142
                                                              [(lam v3_shape_tail_143
                                                                [(lam v3_shape_tail_144
                                                                  [(lam v3_shape_tail_145
                                                                    [(lam v3_shape_tail_146
                                                                      [(lam v3_shape_is_null_147
                                                                        (force [(force (builtin ifThenElse)) v3_shape_is_null_147 (delay [(lam v3_mint_pair
                                                                            [(lam v3_mint_tag
                                                                              [(lam v3_shape_tag_equal_126
                                                                                (force [(force (builtin ifThenElse)) v3_shape_tag_equal_126 (delay [(lam v3_mint_fields
                                                                                    [(lam v3_shape_tail_121
                                                                                      [(lam v3_mint_currency_data
                                                                                        [(lam v3_shape_is_null_122
                                                                                          (force [(force (builtin ifThenElse)) v3_shape_is_null_122 (delay [(lam v3_mint_currency_bytes
                                                                                              [(lam v3_mint_currency_roundtrip
                                                                                                [(lam v3_mint_currency_valid
                                                                                                  (force [(force (builtin ifThenElse)) v3_mint_currency_valid (delay [(lam WS_MINT_AMOUNT
                                                                                                      (force [(force (builtin ifThenElse)) [(builtin lessThanInteger) (con integer 0) WS_MINT_AMOUNT] (delay [(lam WS_CONTROL_INPUTS
                                                                                                          (force [(force (builtin ifThenElse)) [(builtin lessThanInteger) WS_CONTROL_INPUTS (con integer 1)] (delay (error)) (delay (con unit ()))]))
                                                                                                          [(lam pair_111
                                                                                                            [(lam txfields_109
                                                                                                              [(lam cti_ins_d_56
                                                                                                                [(lam cti_ins_l_57
                                                                                                                  [(lam cti_walker_58
                                                                                                                    [cti_walker_58 cti_ins_l_57 (con integer 0)])
                                                                                                                    [(lam f
                                                                                                                      [(lam x
                                                                                                                        [f (lam v
                                                                                                                            [x x v])])
                                                                                                                        (lam x
                                                                                                                          [f (lam v
                                                                                                                              [x x v])])])
                                                                                                                      (lam cti_self_59
                                                                                                                        (lam cti_lst_60
                                                                                                                          (lam cti_acc_61
                                                                                                                            [(lam cti_empty_77
                                                                                                                              (force [(force (builtin ifThenElse)) cti_empty_77 (delay cti_acc_61) (delay [(lam cti_head_64
                                                                                                                                  [(lam pair_104
                                                                                                                                    [(lam cti_iflds_65
                                                                                                                                      [(lam tl_101
                                                                                                                                        [(lam cti_txout_66
                                                                                                                                          [(lam pair_98
                                                                                                                                            [(lam cti_toflds_67
                                                                                                                                              [(lam cti_addr_68
                                                                                                                                                [(lam pair_94
                                                                                                                                                  [(lam cti_aflds_69
                                                                                                                                                    [(lam cti_cred_70
                                                                                                                                                      [(lam cti_cpair_71
                                                                                                                                                        [(lam cti_ctag_72
                                                                                                                                                          [(lam cti_isscr_78
                                                                                                                                                            (force [(force (builtin ifThenElse)) cti_isscr_78 (delay [(lam cti_cflds_73
                                                                                                                                                                [(lam cti_hash_74
                                                                                                                                                                  [(lam cti_hashe_79
                                                                                                                                                                    (force [(force (builtin ifThenElse)) cti_hashe_79 (delay [(lam cti_acc1_75
                                                                                                                                                                        [(lam cti_tail_76
                                                                                                                                                                          [cti_self_59 cti_tail_76 cti_acc1_75])
                                                                                                                                                                          [(force (builtin tailList)) cti_lst_60]])
                                                                                                                                                                        [(builtin addInteger) cti_acc_61 (con integer 1)]]) (delay [(lam cti_tail_76
                                                                                                                                                                        [cti_self_59 cti_tail_76 cti_acc_61])
                                                                                                                                                                        [(force (builtin tailList)) cti_lst_60]])]))
                                                                                                                                                                    [(builtin equalsData) cti_hash_74 CONTROL_SCRIPT]])
                                                                                                                                                                  [(force (builtin headList)) cti_cflds_73]])
                                                                                                                                                                [(force (force (builtin sndPair))) cti_cpair_71]]) (delay [(lam cti_tail_76
                                                                                                                                                                [cti_self_59 cti_tail_76 cti_acc_61])
                                                                                                                                                                [(force (builtin tailList)) cti_lst_60]])]))
                                                                                                                                                            [(builtin equalsInteger) cti_ctag_72 (con integer 1)]])
                                                                                                                                                          [(force (force (builtin fstPair))) cti_cpair_71]])
                                                                                                                                                        [(builtin unConstrData) cti_cred_70]])
                                                                                                                                                      [(force (builtin headList)) cti_aflds_69]])
                                                                                                                                                    [(force (force (builtin sndPair))) pair_94]])
                                                                                                                                                  [(builtin unConstrData) cti_addr_68]])
                                                                                                                                                [(force (builtin headList)) cti_toflds_67]])
                                                                                                                                              [(force (force (builtin sndPair))) pair_98]])
                                                                                                                                            [(builtin unConstrData) cti_txout_66]])
                                                                                                                                          [(force (builtin headList)) tl_101]])
                                                                                                                                        [(force (builtin tailList)) cti_iflds_65]])
                                                                                                                                      [(force (force (builtin sndPair))) pair_104]])
                                                                                                                                    [(builtin unConstrData) cti_head_64]])
                                                                                                                                  [(force (builtin headList)) cti_lst_60]])]))
                                                                                                                              [(force (builtin nullList)) cti_lst_60]])))]])
                                                                                                                  [(builtin unListData) cti_ins_d_56]])
                                                                                                                [(force (builtin headList)) txfields_109]])
                                                                                                              [(force (force (builtin sndPair))) pair_111]])
                                                                                                            [(builtin unConstrData) PT_TRANSACTION]]]) (delay (con unit ()))]))
                                                                                                      [(lam voa_outer_p_19
                                                                                                        [(lam lookup_fn_39
                                                                                                          [lookup_fn_39 voa_outer_p_19])
                                                                                                          [(lam f
                                                                                                            [(lam x
                                                                                                              [f (lam v
                                                                                                                  [x x v])])
                                                                                                              (lam x
                                                                                                                [f (lam v
                                                                                                                    [x x v])])])
                                                                                                            (lam lookup_self
                                                                                                              (lam lookup_lst_40
                                                                                                                [(lam lookup_empty_41
                                                                                                                  (force [(force (builtin ifThenElse)) lookup_empty_41 (delay (con integer 0)) (delay [(lam lookup_head_p_42
                                                                                                                      [(lam lookup_key_43
                                                                                                                        [(lam lookup_match_44
                                                                                                                          (force [(force (builtin ifThenElse)) lookup_match_44 (delay [(lam voa_inner_m_20
                                                                                                                              [(lam voa_inner_p_21
                                                                                                                                [(lam lookup_fn_25
                                                                                                                                  [lookup_fn_25 voa_inner_p_21])
                                                                                                                                  [(lam f
                                                                                                                                    [(lam x
                                                                                                                                      [f (lam v
                                                                                                                                          [x x v])])
                                                                                                                                      (lam x
                                                                                                                                        [f (lam v
                                                                                                                                            [x x v])])])
                                                                                                                                    (lam lookup_self
                                                                                                                                      (lam lookup_lst_26
                                                                                                                                        [(lam lookup_empty_27
                                                                                                                                          (force [(force (builtin ifThenElse)) lookup_empty_27 (delay (con integer 0)) (delay [(lam lookup_head_p_28
                                                                                                                                              [(lam lookup_key_29
                                                                                                                                                [(lam lookup_match_30
                                                                                                                                                  (force [(force (builtin ifThenElse)) lookup_match_30 (delay [(lam voa_amount_d_22
                                                                                                                                                      [(builtin unIData) voa_amount_d_22])
                                                                                                                                                      [(force (force (builtin sndPair))) lookup_head_p_28]]) (delay [(lam lookup_tail_31
                                                                                                                                                      [lookup_self lookup_tail_31])
                                                                                                                                                      [(force (builtin tailList)) lookup_lst_26]])]))
                                                                                                                                                  [(builtin equalsData) lookup_key_29 [(builtin bData) (con bytestring #544b)]]])
                                                                                                                                                [(force (force (builtin fstPair))) lookup_head_p_28]])
                                                                                                                                              [(force (builtin headList)) lookup_lst_26]])]))
                                                                                                                                          [(force (builtin nullList)) lookup_lst_26]]))]])
                                                                                                                                [(builtin unMapData) voa_inner_m_20]])
                                                                                                                              [(force (force (builtin sndPair))) lookup_head_p_42]]) (delay [(lam lookup_tail_45
                                                                                                                              [lookup_self lookup_tail_45])
                                                                                                                              [(force (builtin tailList)) lookup_lst_40]])]))
                                                                                                                          [(builtin equalsData) lookup_key_43 v3_mint_currency_roundtrip]])
                                                                                                                        [(force (force (builtin fstPair))) lookup_head_p_42]])
                                                                                                                      [(force (builtin headList)) lookup_lst_40]])]))
                                                                                                                  [(force (builtin nullList)) lookup_lst_40]]))]])
                                                                                                        [(lam pair_16
                                                                                                          [(lam txfields_6
                                                                                                            [(lam tl_7
                                                                                                              [(lam tl_8
                                                                                                                [(lam tl_9
                                                                                                                  [(lam tl_10
                                                                                                                    [(lam vom_mint_d_3
                                                                                                                      [(builtin unMapData) vom_mint_d_3])
                                                                                                                      [(force (builtin headList)) tl_10]])
                                                                                                                    [(force (builtin tailList)) tl_9]])
                                                                                                                  [(force (builtin tailList)) tl_8]])
                                                                                                                [(force (builtin tailList)) tl_7]])
                                                                                                              [(force (builtin tailList)) txfields_6]])
                                                                                                            [(force (force (builtin sndPair))) pair_16]])
                                                                                                          [(builtin unConstrData) PT_TRANSACTION]]]]) (delay (error))]))
                                                                                                  [(builtin equalsData) v3_mint_currency_data v3_mint_currency_roundtrip]])
                                                                                                [(builtin bData) v3_mint_currency_bytes]])
                                                                                              [(builtin unBData) v3_mint_currency_data]]) (delay (error))]))
                                                                                          [(force (builtin nullList)) v3_shape_tail_121]])
                                                                                        [(force (builtin headList)) v3_mint_fields]])
                                                                                      [(force (builtin tailList)) v3_mint_fields]])
                                                                                    [(force (force (builtin sndPair))) v3_mint_pair]]) (delay (error))]))
                                                                                [(builtin equalsInteger) v3_mint_tag (con integer 0)]])
                                                                              [(force (force (builtin fstPair))) v3_mint_pair]])
                                                                            [(builtin unConstrData) SCRIPT_INFO]]) (delay (error))]))
                                                                        [(force (builtin nullList)) v3_shape_tail_146]])
                                                                      [(force (builtin tailList)) v3_shape_tail_145]])
                                                                    [(force (builtin tailList)) v3_shape_tail_144]])
                                                                  [(force (builtin tailList)) v3_shape_tail_143]])
                                                                [(force (builtin tailList)) v3_shape_tail_142]])
                                                              [(force (builtin tailList)) v3_shape_tail_141]])
                                                            [(force (builtin tailList)) v3_shape_tail_140]])
                                                          [(force (builtin tailList)) v3_shape_tail_139]])
                                                        [(force (builtin tailList)) v3_shape_tail_138]])
                                                      [(force (builtin tailList)) v3_shape_tail_137]])
                                                    [(force (builtin tailList)) v3_shape_tail_136]])
                                                  [(force (builtin tailList)) v3_shape_tail_135]])
                                                [(force (builtin tailList)) v3_shape_tail_134]])
                                              [(force (builtin tailList)) v3_shape_tail_133]])
                                            [(force (builtin tailList)) v3_shape_tail_132]])
                                          [(force (builtin tailList)) v3_shape_tail_131]])
                                        [(force (builtin tailList)) v3_txinfo_fields]])
                                      [(force (force (builtin sndPair))) v3_txinfo_pair]]) (delay (error))]))
                                  [(builtin equalsInteger) v3_txinfo_tag (con integer 0)]])
                                [(force (force (builtin fstPair))) v3_txinfo_pair]])
                              [(builtin unConstrData) PT_TRANSACTION]]) (delay (error))]))
                          [(force (builtin nullList)) v3_shape_tail_172]])
                        [(force (builtin headList)) v3_shape_tail_171]])
                      [(force (builtin tailList)) v3_shape_tail_171]])
                    [(force (builtin tailList)) v3_shape_tail_170]])
                  [(force (builtin headList)) v3_ctx_fields]])
                [(force (builtin tailList)) v3_ctx_fields]])
              [(force (force (builtin sndPair))) v3_ctx_pair]]) (delay (error))]))
          [(builtin equalsInteger) v3_ctx_tag (con integer 0)]])
        [(force (force (builtin fstPair))) v3_ctx_pair]])
      [(builtin unConstrData) ctx]])
    [(builtin bData) (con bytestring #abababababababababababababababababababababcafe66666666)]]))