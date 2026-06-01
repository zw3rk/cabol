(program 1.1.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam REF_CONTEXT
           [(lam v3_ctx_tail1
              [(lam REF_REDEEMER
                 [(lam v3_ctx_tail2
                    [(lam v3_scriptInfo
                       [(lam v3_si_pair
                          [(lam v3_si_fields
                             [(lam v3_si_tail
                                [(lam v3_maybeDatum
                                   [(lam v3_md_pair
                                      [(lam v3_md_fields
                                         [(lam REF_DATUM
                                            [(lam REFERENCE_SCRIPT
                                               (force
                                                 [(force (builtin ifThenElse))
                                                   [(lam not_result_6
                                                      (force
                                                        [(force
                                                           (builtin ifThenElse))
                                                          not_result_6
                                                          (delay
                                                            (con bool False))
                                                          (delay
                                                            (con bool True))]))
                                                     [(lam cc_unwrapped_4
                                                        [(builtin equalsInteger)
                                                          cc_unwrapped_4
                                                          (con integer 0)])
                                                       [(builtin unIData)
                                                         [(force
                                                            (builtin headList))
                                                           [(force
                                                              (force
                                                                (builtin sndPair)))
                                                             [(builtin unConstrData)
                                                               REF_REDEEMER]]]]]]
                                                   (delay (error))
                                                   (delay
                                                     [(lam ignore_196
                                                        [(lam WS_NEW_META_VERSION
                                                           [(lam WS_OUT_COUNT
                                                              (force
                                                                [(force
                                                                   (builtin ifThenElse))
                                                                  [(lam eq_result_104
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_104
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_OUT_COUNT
                                                                    (con integer 1)]]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam pair_142
                                                                    [(lam txfields_136
                                                                    [(lam tl_137
                                                                    [(lam tl_138
                                                                    [(lam ash_outs_d_106
                                                                    [(lam ash_outs_l_107
                                                                    [(lam ash_out_108
                                                                    [(lam pair_131
                                                                    [(lam ash_out_fields_109
                                                                    [(lam ash_addr_110
                                                                    [(lam ash_addr_pair_111
                                                                    [(lam ash_addr_fields_112
                                                                    [(lam ash_pc_113
                                                                    [(lam ash_pc_pair_114
                                                                    [(lam ash_pc_tag_115
                                                                    [(lam ash_is_script_118
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_118
                                                                    (delay
                                                                    [(lam ash_pc_fields_116
                                                                    [(lam ash_hash_117
                                                                    [(lam ash_hash_eq_119
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_119
                                                                    (delay
                                                                    [(lam adatum_f_162
                                                                    [(lam adatum_nil_153
                                                                    [(lam adatum_l_163
                                                                    [(lam adatum_l_164
                                                                    [(lam adatum_l_165
                                                                    [(lam adatum_l_166
                                                                    [(lam adatum_exp_156
                                                                    [(lam pair_186
                                                                    [(lam txfields_180
                                                                    [(lam tl_181
                                                                    [(lam tl_182
                                                                    [(lam outputs_d_145
                                                                    [(lam outputs_l_146
                                                                    [(lam txout_147
                                                                    [(lam pair_175
                                                                    [(lam outfields_148
                                                                    [(lam tl_170
                                                                    [(lam tl_171
                                                                    [(lam outdatum_149
                                                                    [(lam dpair_150
                                                                    [(lam dfields_151
                                                                    [(lam adatum_152
                                                                    [(lam eq_157
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_157
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_152
                                                                    adatum_exp_156]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_151]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_150]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_149]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_171]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_170]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_148]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_175]])
                                                                    [(builtin unConstrData)
                                                                    txout_147]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_146]])
                                                                    [(builtin unListData)
                                                                    outputs_d_145]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_182]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_181]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_180]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_186]])
                                                                    [(builtin unConstrData)
                                                                    REF_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_166]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    REF_DATUM]]]
                                                                    adatum_l_165]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    REF_REDEEMER]]]]
                                                                    adatum_l_164]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    REF_REDEEMER]]]]]
                                                                    adatum_l_163]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_162
                                                                    adatum_nil_153]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_META_VERSION]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_117
                                                                    REFERENCE_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_116]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_114]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_115
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_114]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_113]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_112]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_111]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_110]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_109]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_131]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_108]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_107]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_106]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_138]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_137]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_136]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_142]])
                                                                    [(builtin unConstrData)
                                                                    REF_CONTEXT]])]))
                                                             [(lam pair_97
                                                                [(lam txfields_91
                                                                   [(lam tl_92
                                                                    [(lam tl_93
                                                                    [(lam cto_outs_d_46
                                                                    [(lam cto_outs_l_47
                                                                    [(lam cto_walker_48
                                                                    [cto_walker_48
                                                                    cto_outs_l_47
                                                                    (con integer 0)])
                                                                    [(lam f
                                                                    [(lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])
                                                                    (lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])])
                                                                    (lam cto_self_49
                                                                    (lam cto_lst_50
                                                                    (lam cto_acc_51
                                                                    [(lam cto_empty_65
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_65
                                                                    (delay
                                                                    cto_acc_51)
                                                                    (delay
                                                                    [(lam cto_head_54
                                                                    [(lam pair_86
                                                                    [(lam cto_toflds_55
                                                                    [(lam cto_addr_56
                                                                    [(lam pair_82
                                                                    [(lam cto_aflds_57
                                                                    [(lam cto_cred_58
                                                                    [(lam cto_cpair_59
                                                                    [(lam cto_ctag_60
                                                                    [(lam cto_isscr_66
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_66
                                                                    (delay
                                                                    [(lam cto_cflds_61
                                                                    [(lam cto_hash_62
                                                                    [(lam cto_hashe_67
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_67
                                                                    (delay
                                                                    [(lam cto_acc1_63
                                                                    [(lam cto_tail_64
                                                                    [cto_self_49
                                                                    cto_tail_64
                                                                    cto_acc1_63])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_50]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_51
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_64
                                                                    [cto_self_49
                                                                    cto_tail_64
                                                                    cto_acc_51])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_50]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_62
                                                                    REFERENCE_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_61]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_59]])
                                                                    (delay
                                                                    [(lam cto_tail_64
                                                                    [cto_self_49
                                                                    cto_tail_64
                                                                    cto_acc_51])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_50]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_60
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_59]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_58]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_57]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_82]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_56]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_55]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_86]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_54]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_50]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_50]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_46]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_93]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_92]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_91]])
                                                                  [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_97]])
                                                               [(builtin unConstrData)
                                                                 REF_CONTEXT]]])
                                                          [(lam x_41_int_44
                                                             [(builtin addInteger)
                                                               x_41_int_44
                                                               (con integer 1)])
                                                            [(builtin unIData)
                                                              [(force
                                                                 (builtin headList))
                                                                [(force
                                                                   (builtin tailList))
                                                                  [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    REF_DATUM]]]]]]]]])
                                                       [(lam pair_37
                                                          [(lam txfields_19
                                                             [(lam tl_20
                                                                [(lam tl_21
                                                                   [(lam tl_22
                                                                    [(lam tl_23
                                                                    [(lam tl_24
                                                                    [(lam tl_25
                                                                    [(lam tl_26
                                                                    [(lam tl_27
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_9
                                                                    [check_sig_9
                                                                    sig_list
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    REF_DATUM]]]])
                                                                    [(lam f
                                                                    [(lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])
                                                                    (lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])])
                                                                    (lam self
                                                                    (lam sigs_7
                                                                    (lam pkh_8
                                                                    [(lam empty_11
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_11
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_13
                                                                    [(lam match_15
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_15
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_17
                                                                    [self
                                                                    rest_17
                                                                    pkh_8])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_7]])]))
                                                                    [(builtin equalsData)
                                                                    sig_13
                                                                    pkh_8]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_7]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_7]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_27]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_26]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_25]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_24]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_23]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_22]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_21]])
                                                                  [(force
                                                                    (builtin tailList))
                                                                    tl_20]])
                                                               [(force
                                                                  (builtin tailList))
                                                                 txfields_19]])
                                                            [(force
                                                               (force
                                                                 (builtin sndPair)))
                                                              pair_37]])
                                                         [(builtin unConstrData)
                                                           REF_CONTEXT]]])]))
                                              [(builtin bData)
                                                (con bytestring #abababababababababababababababababababababcafeaaaaaaaa)]])
                                           [(force (builtin headList))
                                             v3_md_fields]])
                                        [(force (force (builtin sndPair)))
                                          v3_md_pair]])
                                     [(builtin unConstrData) v3_maybeDatum]])
                                  [(force (builtin headList)) v3_si_tail]])
                               [(force (builtin tailList)) v3_si_fields]])
                            [(force (force (builtin sndPair))) v3_si_pair]])
                         [(builtin unConstrData) v3_scriptInfo]])
                      [(force (builtin headList)) v3_ctx_tail2]])
                   [(force (builtin tailList)) v3_ctx_tail1]])
                [(force (builtin headList)) v3_ctx_tail1]])
             [(force (builtin tailList)) v3_ctx_fields]])
          [(force (builtin headList)) v3_ctx_fields]])
       [(force (force (builtin sndPair))) v3_ctx_pair]])
    [(builtin unConstrData) ctx]]))