(program 1.1.0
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
                                [(lam nil_177
                                   [(lam idx_d_178
                                      [(lam ref_list_179
                                         [(lam hash_d_180
                                            [(lam ref_fields_181
                                               [(lam MINT_AUTH_UTXO
                                                  (force
                                                    [(force
                                                       (builtin ifThenElse))
                                                      [(lam cc_unwrapped_175
                                                         [(builtin equalsInteger)
                                                           cc_unwrapped_175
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
                                                        [(lam count_items_73
                                                           [(lam pair_97
                                                              [(lam txfields_95
                                                                 [(lam fld_92
                                                                    [(lam fld_list_93
                                                                    [(lam WS_COUNT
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
                                                                    WS_COUNT
                                                                    (con integer 1)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam pair_145
                                                                    [(lam txfields_135
                                                                    [(lam tl_136
                                                                    [(lam tl_137
                                                                    [(lam tl_138
                                                                    [(lam tl_139
                                                                    [(lam mint_105
                                                                    [(lam mentries_106
                                                                    [(lam count_assets_107
                                                                    [(lam WS_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_152
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_152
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
                                                                    [(lam WS_QTY_uw_165
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_171
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_171
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_QTY_uw_165
                                                                    (con integer 1)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(builtin unIData)
                                                                    [(lam mentries_153
                                                                    [(lam elem_155
                                                                    [(lam inner_map_157
                                                                    [(lam inner_entries_158
                                                                    [(lam inner_head_159
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    inner_head_159])
                                                                    [(force
                                                                    (builtin headList))
                                                                    inner_entries_158]])
                                                                    [(builtin unMapData)
                                                                    inner_map_157]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    elem_155]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    mentries_153]])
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
                                                                    [count_assets_107
                                                                    mentries_106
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
                                                                    (lam entries_108
                                                                    (lam acc_109
                                                                    [(lam empty_110
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_110
                                                                    (delay
                                                                    acc_109)
                                                                    (delay
                                                                    [(lam entry_112
                                                                    [(lam epol_114
                                                                    [(lam rest_116
                                                                    [(lam match_118
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_118
                                                                    (delay
                                                                    [(lam imap_120
                                                                    [(lam ientries_122
                                                                    [(lam count_inner_124
                                                                    [(lam nacc_133
                                                                    [self
                                                                    rest_116
                                                                    nacc_133])
                                                                    [count_inner_124
                                                                    ientries_122
                                                                    acc_109]])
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
                                                                    (lam ilist_125
                                                                    (lam iacc_126
                                                                    [(lam iempty_127
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    iempty_127
                                                                    (delay
                                                                    iacc_126)
                                                                    (delay
                                                                    [(lam itail_129
                                                                    [(lam niacc_132
                                                                    [inner_self
                                                                    itail_129
                                                                    niacc_132])
                                                                    [(builtin addInteger)
                                                                    iacc_126
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    ilist_125]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    ilist_125]])))]])
                                                                    [(builtin unMapData)
                                                                    imap_120]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    entry_112]])
                                                                    (delay
                                                                    [self
                                                                    rest_116
                                                                    acc_109])]))
                                                                    [(builtin equalsData)
                                                                    epol_114
                                                                    CURRENT_POLICY_ID]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    entries_108]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    entry_112]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    entries_108]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    entries_108]])))]])
                                                                    [(builtin unMapData)
                                                                    mint_105]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_139]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_138]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_137]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_136]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_135]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_145]])
                                                                    [(builtin unConstrData)
                                                                    NFT_CONTEXT]])]))
                                                                    [count_items_73
                                                                    fld_list_93
                                                                    (con integer 0)]])
                                                                    [(builtin unListData)
                                                                    fld_92]])
                                                                   [(force
                                                                    (builtin headList))
                                                                    txfields_95]])
                                                                [(force
                                                                   (force
                                                                    (builtin sndPair)))
                                                                  pair_97]])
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
                                                              (lam lst_74
                                                                (lam acc_75
                                                                  [(lam is_null_81
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    is_null_81
                                                                    (delay
                                                                    acc_75)
                                                                    (delay
                                                                    [(lam head_82
                                                                    [(lam ii_pair_86
                                                                    [(lam ii_fields_87
                                                                    [(lam ii_ref_88
                                                                    [(lam is_eq_83
                                                                    [(lam tail_84
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    is_eq_83
                                                                    (delay
                                                                    [(lam new_acc_85
                                                                    [self
                                                                    tail_84
                                                                    new_acc_85])
                                                                    [(builtin addInteger)
                                                                    acc_75
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [self
                                                                    tail_84
                                                                    acc_75])]))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lst_74]])
                                                                    [(builtin equalsData)
                                                                    ii_ref_88
                                                                    MINT_AUTH_UTXO]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ii_fields_87]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ii_pair_86]])
                                                                    [(builtin unConstrData)
                                                                    head_82]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lst_74]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lst_74]])))]])
                                                      (delay
                                                        (force
                                                          [(force
                                                             (builtin ifThenElse))
                                                            [(lam cc_unwrapped_71
                                                               [(builtin equalsInteger)
                                                                 cc_unwrapped_71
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
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_67
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_67
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_QTY_uw_61
                                                                    (con integer -1)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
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
                                                   ref_fields_181]])
                                              [(force (builtin mkCons))
                                                hash_d_180
                                                ref_list_179]])
                                           [(builtin bData)
                                             (con bytestring #abcdef0123456789abcdef0123456789abcdef0123456789abcdef01)]])
                                        [(force (builtin mkCons))
                                          idx_d_178
                                          nil_177]])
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