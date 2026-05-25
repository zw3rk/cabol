(program 1.0.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam NFT_CONTEXT
           [(lam v3_ctx_tail1
              [(lam MINT_REDEEMER
                 [(lam v3_ctx_tail2
                    [(lam v3_scriptInfo
                       [(lam v3_mint_pair
                          [(lam v3_mint_fields
                             [(lam CURRENT_POLICY_ID
                                [(lam nil_186
                                   [(lam idx_d_187
                                      [(lam ref_list_188
                                         [(lam hash_d_189
                                            [(lam ref_fields_190
                                               [(lam MINT_AUTH_UTXO
                                                  (force
                                                    [(force
                                                       (builtin ifThenElse))
                                                      [(lam cc_unwrapped_184
                                                         [(builtin equalsInteger)
                                                           cc_unwrapped_184
                                                           (con integer 0)])
                                                        [(builtin unIData)
                                                          [(force
                                                             (builtin headList))
                                                            [(force
                                                               (force
                                                                 (builtin sndPair)))
                                                              [(builtin unConstrData)
                                                                MINT_REDEEMER]]]]]
                                                      (delay
                                                        [(lam count_items_82
                                                           [(lam pair_106
                                                              [(lam txfields_104
                                                                 [(lam fld_101
                                                                    [(lam fld_list_102
                                                                    [(lam WS_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_113
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_113
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_COUNT
                                                                    (con integer 1)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam pair_154
                                                                    [(lam txfields_144
                                                                    [(lam tl_145
                                                                    [(lam tl_146
                                                                    [(lam tl_147
                                                                    [(lam tl_148
                                                                    [(lam mint_114
                                                                    [(lam mentries_115
                                                                    [(lam count_assets_116
                                                                    [(lam WS_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_161
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_161
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_COUNT
                                                                    (con integer 1)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_QTY_uw_174
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_180
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_180
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_QTY_uw_174
                                                                    (con integer 1)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(builtin unIData)
                                                                    [(lam mentries_162
                                                                    [(lam elem_164
                                                                    [(lam inner_map_166
                                                                    [(lam inner_entries_167
                                                                    [(lam inner_head_168
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    inner_head_168])
                                                                    [(force
                                                                    (builtin headList))
                                                                    inner_entries_167]])
                                                                    [(builtin unMapData)
                                                                    inner_map_166]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    elem_164]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    mentries_162]])
                                                                    [(builtin unMapData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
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
                                                                    NFT_CONTEXT]]]]]]]]]]])]))
                                                                    [count_assets_116
                                                                    mentries_115
                                                                    (con integer 0)]])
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
                                                                    (lam entries_117
                                                                    (lam acc_118
                                                                    [(lam empty_119
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_119
                                                                    (delay
                                                                    acc_118)
                                                                    (delay
                                                                    [(lam entry_121
                                                                    [(lam epol_123
                                                                    [(lam rest_125
                                                                    [(lam match_127
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_127
                                                                    (delay
                                                                    [(lam imap_129
                                                                    [(lam ientries_131
                                                                    [(lam count_inner_133
                                                                    [(lam nacc_142
                                                                    [self
                                                                    rest_125
                                                                    nacc_142])
                                                                    [count_inner_133
                                                                    ientries_131
                                                                    acc_118]])
                                                                    [(lam f
                                                                    [(lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])
                                                                    (lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])])
                                                                    (lam inner_self
                                                                    (lam ilist_134
                                                                    (lam iacc_135
                                                                    [(lam iempty_136
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    iempty_136
                                                                    (delay
                                                                    iacc_135)
                                                                    (delay
                                                                    [(lam itail_138
                                                                    [(lam niacc_141
                                                                    [inner_self
                                                                    itail_138
                                                                    niacc_141])
                                                                    [(builtin addInteger)
                                                                    iacc_135
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    ilist_134]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    ilist_134]])))]])
                                                                    [(builtin unMapData)
                                                                    imap_129]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    entry_121]])
                                                                    (delay
                                                                    [self
                                                                    rest_125
                                                                    acc_118])]))
                                                                    [(builtin equalsData)
                                                                    epol_123
                                                                    CURRENT_POLICY_ID]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    entries_117]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    entry_121]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    entries_117]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    entries_117]])))]])
                                                                    [(builtin unMapData)
                                                                    mint_114]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_148]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_147]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_146]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_145]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_144]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_154]])
                                                                    [(builtin unConstrData)
                                                                    NFT_CONTEXT]])]))
                                                                    [count_items_82
                                                                    fld_list_102
                                                                    (con integer 0)]])
                                                                    [(builtin unListData)
                                                                    fld_101]])
                                                                   [(force
                                                                    (builtin headList))
                                                                    txfields_104]])
                                                                [(force
                                                                   (force
                                                                    (builtin sndPair)))
                                                                  pair_106]])
                                                             [(builtin unConstrData)
                                                               NFT_CONTEXT]])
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
                                                              (lam lst_83
                                                                (lam acc_84
                                                                  [(lam is_null_90
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    is_null_90
                                                                    (delay
                                                                    acc_84)
                                                                    (delay
                                                                    [(lam head_91
                                                                    [(lam ii_pair_95
                                                                    [(lam ii_fields_96
                                                                    [(lam ii_ref_97
                                                                    [(lam is_eq_92
                                                                    [(lam tail_93
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    is_eq_92
                                                                    (delay
                                                                    [(lam new_acc_94
                                                                    [self
                                                                    tail_93
                                                                    new_acc_94])
                                                                    [(builtin addInteger)
                                                                    acc_84
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [self
                                                                    tail_93
                                                                    acc_84])]))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lst_83]])
                                                                    [(builtin equalsData)
                                                                    ii_ref_97
                                                                    MINT_AUTH_UTXO]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ii_fields_96]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ii_pair_95]])
                                                                    [(builtin unConstrData)
                                                                    head_91]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lst_83]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lst_83]])))]])
                                                      (delay
                                                        (force
                                                          [(force
                                                             (builtin ifThenElse))
                                                            [(lam cc_unwrapped_80
                                                               [(builtin equalsInteger)
                                                                 cc_unwrapped_80
                                                                 (con integer 1)])
                                                              [(builtin unIData)
                                                                [(force
                                                                   (builtin headList))
                                                                  [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MINT_REDEEMER]]]]]
                                                            (delay
                                                              [(lam pair_46
                                                                 [(lam txfields_36
                                                                    [(lam tl_37
                                                                    [(lam tl_38
                                                                    [(lam tl_39
                                                                    [(lam tl_40
                                                                    [(lam mint_6
                                                                    [(lam mentries_7
                                                                    [(lam count_assets_8
                                                                    [(lam WS_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_53
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_53
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_COUNT
                                                                    (con integer 1)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_QTY_uw_66
                                                                    [(lam WS_QTY_PLUS_ONE
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_76
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_76
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_QTY_PLUS_ONE
                                                                    (con integer 0)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(builtin addInteger)
                                                                    WS_QTY_uw_66
                                                                    (con integer 1)]])
                                                                    [(builtin unIData)
                                                                    [(lam mentries_54
                                                                    [(lam elem_56
                                                                    [(lam inner_map_58
                                                                    [(lam inner_entries_59
                                                                    [(lam inner_head_60
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    inner_head_60])
                                                                    [(force
                                                                    (builtin headList))
                                                                    inner_entries_59]])
                                                                    [(builtin unMapData)
                                                                    inner_map_58]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    elem_56]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    mentries_54]])
                                                                    [(builtin unMapData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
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
                                                                    NFT_CONTEXT]]]]]]]]]]])]))
                                                                    [count_assets_8
                                                                    mentries_7
                                                                    (con integer 0)]])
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
                                                                    (lam entries_9
                                                                    (lam acc_10
                                                                    [(lam empty_11
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_11
                                                                    (delay
                                                                    acc_10)
                                                                    (delay
                                                                    [(lam entry_13
                                                                    [(lam epol_15
                                                                    [(lam rest_17
                                                                    [(lam match_19
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_19
                                                                    (delay
                                                                    [(lam imap_21
                                                                    [(lam ientries_23
                                                                    [(lam count_inner_25
                                                                    [(lam nacc_34
                                                                    [self
                                                                    rest_17
                                                                    nacc_34])
                                                                    [count_inner_25
                                                                    ientries_23
                                                                    acc_10]])
                                                                    [(lam f
                                                                    [(lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])
                                                                    (lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])])
                                                                    (lam inner_self
                                                                    (lam ilist_26
                                                                    (lam iacc_27
                                                                    [(lam iempty_28
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    iempty_28
                                                                    (delay
                                                                    iacc_27)
                                                                    (delay
                                                                    [(lam itail_30
                                                                    [(lam niacc_33
                                                                    [inner_self
                                                                    itail_30
                                                                    niacc_33])
                                                                    [(builtin addInteger)
                                                                    iacc_27
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    ilist_26]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    ilist_26]])))]])
                                                                    [(builtin unMapData)
                                                                    imap_21]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    entry_13]])
                                                                    (delay
                                                                    [self
                                                                    rest_17
                                                                    acc_10])]))
                                                                    [(builtin equalsData)
                                                                    epol_15
                                                                    CURRENT_POLICY_ID]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    entries_9]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    entry_13]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    entries_9]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    entries_9]])))]])
                                                                    [(builtin unMapData)
                                                                    mint_6]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_40]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_39]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_38]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_37]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_36]])
                                                                   [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_46]])
                                                                [(builtin unConstrData)
                                                                  NFT_CONTEXT]])
                                                            (delay
                                                              (force
                                                                [(force
                                                                   (builtin ifThenElse))
                                                                  [(lam cc_unwrapped_4
                                                                    [(builtin equalsInteger)
                                                                    cc_unwrapped_4
                                                                    (con integer 2)])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MINT_REDEEMER]]]]]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    (error))]))]))]))
                                                 [(builtin constrData)
                                                   (con integer 0)
                                                   ref_fields_190]])
                                              [(force (builtin mkCons))
                                                hash_d_189
                                                ref_list_188]])
                                           [(builtin bData)
                                             (con bytestring #1234567890123456789012345678901234567890123456789012345678901234)]])
                                        [(force (builtin mkCons))
                                          idx_d_187
                                          nil_186]])
                                     [(builtin iData) (con integer 0)]])
                                  [(builtin mkNilData) (con unit ())]])
                               [(force (builtin headList)) v3_mint_fields]])
                            [(force (force (builtin sndPair))) v3_mint_pair]])
                         [(builtin unConstrData) v3_scriptInfo]])
                      [(force (builtin headList)) v3_ctx_tail2]])
                   [(force (builtin tailList)) v3_ctx_tail1]])
                [(force (builtin headList)) v3_ctx_tail1]])
             [(force (builtin tailList)) v3_ctx_fields]])
          [(force (builtin headList)) v3_ctx_fields]])
       [(force (force (builtin sndPair))) v3_ctx_pair]])
    [(builtin unConstrData) ctx]]))