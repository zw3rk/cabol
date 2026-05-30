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
                                                                    [(lam cc_unwrapped_118
                                                                    [(builtin equalsInteger)
                                                                    cc_unwrapped_118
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
                                                                    [(lam ignore_114
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam gt_result_113
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_113
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    WS_QTY_uw_61]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam pair_106
                                                                    [(lam txfields_88
                                                                    [(lam tl_89
                                                                    [(lam tl_90
                                                                    [(lam tl_91
                                                                    [(lam tl_92
                                                                    [(lam tl_93
                                                                    [(lam tl_94
                                                                    [(lam tl_95
                                                                    [(lam tl_96
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_78
                                                                    [check_sig_78
                                                                    sig_list
                                                                    [(builtin bData)
                                                                    (con bytestring #deadbeefdeadbeefdeadbeefdeadbeefdeadbeefdeadbeefdeadbeef)]])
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
                                                                    (lam sigs_76
                                                                    (lam pkh_77
                                                                    [(lam empty_80
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_80
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_82
                                                                    [(lam match_84
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_84
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_86
                                                                    [self
                                                                    rest_86
                                                                    pkh_77])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_76]])]))
                                                                    [(builtin equalsData)
                                                                    sig_82
                                                                    pkh_77]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_76]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_76]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_96]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_95]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_94]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_93]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_92]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_91]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_90]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_89]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_88]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_106]])
                                                                    [(builtin unConstrData)
                                                                    NFT_CONTEXT]]])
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
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam lt_result_67
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lt_result_67
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    WS_QTY_uw_61
                                                                    (con integer 0)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    (delay
                                                                    (error))]))]))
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
                                                    [(force (builtin headList))
                                                      tl_35]])
                                                 [(force (builtin tailList))
                                                   tl_34]])
                                              [(force (builtin tailList))
                                                tl_33]])
                                           [(force (builtin tailList)) tl_32]])
                                        [(force (builtin tailList))
                                          txfields_31]])
                                     [(force (force (builtin sndPair)))
                                       pair_41]])
                                  [(builtin unConstrData) NFT_CONTEXT]])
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