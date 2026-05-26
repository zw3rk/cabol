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
                                [(lam nil_182
                                   [(lam idx_d_183
                                      [(lam ref_list_184
                                         [(lam hash_d_185
                                            [(lam ref_fields_186
                                               [(lam MINT_AUTH_UTXO
                                                  (force
                                                    [(force
                                                       (builtin ifThenElse))
                                                      [(lam cc_unwrapped_180
                                                         [(builtin equalsInteger)
                                                           cc_unwrapped_180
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
                                                        [(lam count_items_78
                                                           [(lam pair_102
                                                              [(lam txfields_100
                                                                 [(lam fld_97
                                                                    [(lam fld_list_98
                                                                    [(lam WS_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_109
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_109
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
                                                                    [(lam pair_150
                                                                    [(lam txfields_140
                                                                    [(lam tl_141
                                                                    [(lam tl_142
                                                                    [(lam tl_143
                                                                    [(lam tl_144
                                                                    [(lam mint_110
                                                                    [(lam mentries_111
                                                                    [(lam count_assets_112
                                                                    [(lam WS_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_157
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_157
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
                                                                    [(lam WS_QTY_uw_170
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_176
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_176
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_QTY_uw_170
                                                                    (con integer 1)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(builtin unIData)
                                                                    [(lam mentries_158
                                                                    [(lam elem_160
                                                                    [(lam inner_map_162
                                                                    [(lam inner_entries_163
                                                                    [(lam inner_head_164
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    inner_head_164])
                                                                    [(force
                                                                    (builtin headList))
                                                                    inner_entries_163]])
                                                                    [(builtin unMapData)
                                                                    inner_map_162]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    elem_160]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    mentries_158]])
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
                                                                    [count_assets_112
                                                                    mentries_111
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
                                                                    (lam entries_113
                                                                    (lam acc_114
                                                                    [(lam empty_115
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_115
                                                                    (delay
                                                                    acc_114)
                                                                    (delay
                                                                    [(lam entry_117
                                                                    [(lam epol_119
                                                                    [(lam rest_121
                                                                    [(lam match_123
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_123
                                                                    (delay
                                                                    [(lam imap_125
                                                                    [(lam ientries_127
                                                                    [(lam count_inner_129
                                                                    [(lam nacc_138
                                                                    [self
                                                                    rest_121
                                                                    nacc_138])
                                                                    [count_inner_129
                                                                    ientries_127
                                                                    acc_114]])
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
                                                                    (lam ilist_130
                                                                    (lam iacc_131
                                                                    [(lam iempty_132
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    iempty_132
                                                                    (delay
                                                                    iacc_131)
                                                                    (delay
                                                                    [(lam itail_134
                                                                    [(lam niacc_137
                                                                    [inner_self
                                                                    itail_134
                                                                    niacc_137])
                                                                    [(builtin addInteger)
                                                                    iacc_131
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    ilist_130]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    ilist_130]])))]])
                                                                    [(builtin unMapData)
                                                                    imap_125]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    entry_117]])
                                                                    (delay
                                                                    [self
                                                                    rest_121
                                                                    acc_114])]))
                                                                    [(builtin equalsData)
                                                                    epol_119
                                                                    CURRENT_POLICY_ID]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    entries_113]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    entry_117]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    entries_113]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    entries_113]])))]])
                                                                    [(builtin unMapData)
                                                                    mint_110]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_144]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_143]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_142]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_141]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_140]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_150]])
                                                                    [(builtin unConstrData)
                                                                    NFT_CONTEXT]])]))
                                                                    [count_items_78
                                                                    fld_list_98
                                                                    (con integer 0)]])
                                                                    [(builtin unListData)
                                                                    fld_97]])
                                                                   [(force
                                                                    (builtin headList))
                                                                    txfields_100]])
                                                                [(force
                                                                   (force
                                                                    (builtin sndPair)))
                                                                  pair_102]])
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
                                                              (lam lst_79
                                                                (lam acc_80
                                                                  [(lam is_null_86
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    is_null_86
                                                                    (delay
                                                                    acc_80)
                                                                    (delay
                                                                    [(lam head_87
                                                                    [(lam ii_pair_91
                                                                    [(lam ii_fields_92
                                                                    [(lam ii_ref_93
                                                                    [(lam is_eq_88
                                                                    [(lam tail_89
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    is_eq_88
                                                                    (delay
                                                                    [(lam new_acc_90
                                                                    [self
                                                                    tail_89
                                                                    new_acc_90])
                                                                    [(builtin addInteger)
                                                                    acc_80
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [self
                                                                    tail_89
                                                                    acc_80])]))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lst_79]])
                                                                    [(builtin equalsData)
                                                                    ii_ref_93
                                                                    MINT_AUTH_UTXO]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ii_fields_92]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ii_pair_91]])
                                                                    [(builtin unConstrData)
                                                                    head_87]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lst_79]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lst_79]])))]])
                                                      (delay
                                                        (force
                                                          [(force
                                                             (builtin ifThenElse))
                                                            [(lam cc_unwrapped_76
                                                               [(builtin equalsInteger)
                                                                 cc_unwrapped_76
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
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_72
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_72
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_QTY_uw_66
                                                                    (con integer -1)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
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
                                                   ref_fields_186]])
                                              [(force (builtin mkCons))
                                                hash_d_185
                                                ref_list_184]])
                                           [(builtin bData)
                                             (con bytestring #1234567890123456789012345678901234567890123456789012345678901234)]])
                                        [(force (builtin mkCons))
                                          idx_d_183
                                          nil_182]])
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