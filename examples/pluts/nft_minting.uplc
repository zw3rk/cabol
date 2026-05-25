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
                                [(lam nil_181
                                   [(lam idx_d_182
                                      [(lam ref_list_183
                                         [(lam hash_d_184
                                            [(lam ref_fields_185
                                               [(lam MINT_AUTH_UTXO
                                                  (force
                                                    [(force
                                                       (builtin ifThenElse))
                                                      [(lam cc_unwrapped_179
                                                         [(builtin equalsInteger)
                                                           cc_unwrapped_179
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
                                                        [(lam count_items_77
                                                           [(lam pair_101
                                                              [(lam txfields_99
                                                                 [(lam fld_96
                                                                    [(lam fld_list_97
                                                                    [(lam WS_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_108
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_108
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
                                                                    [(lam pair_149
                                                                    [(lam txfields_139
                                                                    [(lam tl_140
                                                                    [(lam tl_141
                                                                    [(lam tl_142
                                                                    [(lam tl_143
                                                                    [(lam mint_109
                                                                    [(lam mentries_110
                                                                    [(lam count_assets_111
                                                                    [(lam WS_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_156
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_156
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
                                                                    [(lam WS_QTY_uw_169
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_175
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_175
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_QTY_uw_169
                                                                    (con integer 1)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(builtin unIData)
                                                                    [(lam mentries_157
                                                                    [(lam elem_159
                                                                    [(lam inner_map_161
                                                                    [(lam inner_entries_162
                                                                    [(lam inner_head_163
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    inner_head_163])
                                                                    [(force
                                                                    (builtin headList))
                                                                    inner_entries_162]])
                                                                    [(builtin unMapData)
                                                                    inner_map_161]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    elem_159]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    mentries_157]])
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
                                                                    [count_assets_111
                                                                    mentries_110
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
                                                                    (lam entries_112
                                                                    (lam acc_113
                                                                    [(lam empty_114
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_114
                                                                    (delay
                                                                    acc_113)
                                                                    (delay
                                                                    [(lam entry_116
                                                                    [(lam epol_118
                                                                    [(lam rest_120
                                                                    [(lam match_122
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_122
                                                                    (delay
                                                                    [(lam imap_124
                                                                    [(lam ientries_126
                                                                    [(lam count_inner_128
                                                                    [(lam nacc_137
                                                                    [self
                                                                    rest_120
                                                                    nacc_137])
                                                                    [count_inner_128
                                                                    ientries_126
                                                                    acc_113]])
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
                                                                    (lam ilist_129
                                                                    (lam iacc_130
                                                                    [(lam iempty_131
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    iempty_131
                                                                    (delay
                                                                    iacc_130)
                                                                    (delay
                                                                    [(lam itail_133
                                                                    [(lam niacc_136
                                                                    [inner_self
                                                                    itail_133
                                                                    niacc_136])
                                                                    [(builtin addInteger)
                                                                    iacc_130
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    ilist_129]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    ilist_129]])))]])
                                                                    [(builtin unMapData)
                                                                    imap_124]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    entry_116]])
                                                                    (delay
                                                                    [self
                                                                    rest_120
                                                                    acc_113])]))
                                                                    [(builtin equalsData)
                                                                    epol_118
                                                                    CURRENT_POLICY_ID]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    entries_112]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    entry_116]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    entries_112]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    entries_112]])))]])
                                                                    [(builtin unMapData)
                                                                    mint_109]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_143]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_142]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_141]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_140]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_139]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_149]])
                                                                    [(builtin unConstrData)
                                                                    NFT_CONTEXT]])]))
                                                                    [count_items_77
                                                                    fld_list_97
                                                                    (con integer 0)]])
                                                                    [(builtin unListData)
                                                                    fld_96]])
                                                                   [(force
                                                                    (builtin headList))
                                                                    txfields_99]])
                                                                [(force
                                                                   (force
                                                                    (builtin sndPair)))
                                                                  pair_101]])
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
                                                              (lam lst_78
                                                                (lam acc_79
                                                                  [(lam is_null_85
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    is_null_85
                                                                    (delay
                                                                    acc_79)
                                                                    (delay
                                                                    [(lam head_86
                                                                    [(lam ii_pair_90
                                                                    [(lam ii_fields_91
                                                                    [(lam ii_ref_92
                                                                    [(lam is_eq_87
                                                                    [(lam tail_88
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    is_eq_87
                                                                    (delay
                                                                    [(lam new_acc_89
                                                                    [self
                                                                    tail_88
                                                                    new_acc_89])
                                                                    [(builtin addInteger)
                                                                    acc_79
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [self
                                                                    tail_88
                                                                    acc_79])]))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lst_78]])
                                                                    [(builtin equalsData)
                                                                    ii_ref_92
                                                                    MINT_AUTH_UTXO]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ii_fields_91]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ii_pair_90]])
                                                                    [(builtin unConstrData)
                                                                    head_86]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lst_78]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lst_78]])))]])
                                                      (delay
                                                        (force
                                                          [(force
                                                             (builtin ifThenElse))
                                                            [(lam cc_unwrapped_75
                                                               [(builtin equalsInteger)
                                                                 cc_unwrapped_75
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
                                                              [(lam pair_41
                                                                 [(lam txfields_31
                                                                    [(lam tl_32
                                                                    [(lam tl_33
                                                                    [(lam tl_34
                                                                    [(lam tl_35
                                                                    [(lam mint_1
                                                                    [(lam mentries_2
                                                                    [(lam count_assets_3
                                                                    [(lam WS_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_48
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_48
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
                                                                    [(lam WS_QTY_uw_61
                                                                    [(lam WS_QTY_PLUS_ONE
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_71
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_71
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
                                                                    WS_QTY_uw_61
                                                                    (con integer 1)]])
                                                                    [(builtin unIData)
                                                                    [(lam mentries_49
                                                                    [(lam elem_51
                                                                    [(lam inner_map_53
                                                                    [(lam inner_entries_54
                                                                    [(lam inner_head_55
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    inner_head_55])
                                                                    [(force
                                                                    (builtin headList))
                                                                    inner_entries_54]])
                                                                    [(builtin unMapData)
                                                                    inner_map_53]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    elem_51]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    mentries_49]])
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
                                                                    [count_assets_3
                                                                    mentries_2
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
                                                                    (lam entries_4
                                                                    (lam acc_5
                                                                    [(lam empty_6
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_6
                                                                    (delay
                                                                    acc_5)
                                                                    (delay
                                                                    [(lam entry_8
                                                                    [(lam epol_10
                                                                    [(lam rest_12
                                                                    [(lam match_14
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_14
                                                                    (delay
                                                                    [(lam imap_16
                                                                    [(lam ientries_18
                                                                    [(lam count_inner_20
                                                                    [(lam nacc_29
                                                                    [self
                                                                    rest_12
                                                                    nacc_29])
                                                                    [count_inner_20
                                                                    ientries_18
                                                                    acc_5]])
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
                                                                    (lam ilist_21
                                                                    (lam iacc_22
                                                                    [(lam iempty_23
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    iempty_23
                                                                    (delay
                                                                    iacc_22)
                                                                    (delay
                                                                    [(lam itail_25
                                                                    [(lam niacc_28
                                                                    [inner_self
                                                                    itail_25
                                                                    niacc_28])
                                                                    [(builtin addInteger)
                                                                    iacc_22
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    ilist_21]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    ilist_21]])))]])
                                                                    [(builtin unMapData)
                                                                    imap_16]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    entry_8]])
                                                                    (delay
                                                                    [self
                                                                    rest_12
                                                                    acc_5])]))
                                                                    [(builtin equalsData)
                                                                    epol_10
                                                                    CURRENT_POLICY_ID]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    entries_4]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    entry_8]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    entries_4]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    entries_4]])))]])
                                                                    [(builtin unMapData)
                                                                    mint_1]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_35]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_34]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_33]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_32]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_31]])
                                                                   [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_41]])
                                                                [(builtin unConstrData)
                                                                  NFT_CONTEXT]])
                                                            (delay (error))]))]))
                                                 [(builtin constrData)
                                                   (con integer 0)
                                                   ref_fields_185]])
                                              [(force (builtin mkCons))
                                                hash_d_184
                                                ref_list_183]])
                                           [(builtin bData)
                                             (con bytestring #abcdef0123456789abcdef0123456789abcdef0123456789abcdef01)]])
                                        [(force (builtin mkCons))
                                          idx_d_182
                                          nil_181]])
                                     [(builtin iData) (con integer 3)]])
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