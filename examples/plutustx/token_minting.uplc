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
                                [(lam ignore_116
                                   [(lam pair_74
                                      [(lam txfields_64
                                         [(lam tl_65
                                            [(lam tl_66
                                               [(lam tl_67
                                                  [(lam tl_68
                                                     [(lam mint_34
                                                        [(lam mentries_35
                                                           [(lam count_assets_36
                                                              [(lam WS_COUNT
                                                                 (force
                                                                   [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_81
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_81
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
                                                                    [(lam WS_QTY_uw_94
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam cc_unwrapped_114
                                                                    [(builtin equalsInteger)
                                                                    cc_unwrapped_114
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
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam gt_result_110
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_110
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    WS_QTY_uw_94]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam cc_unwrapped_104
                                                                    [(builtin equalsInteger)
                                                                    cc_unwrapped_104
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
                                                                    [(lam lt_result_100
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lt_result_100
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    WS_QTY_uw_94
                                                                    (con integer 0)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [(builtin unIData)
                                                                    [(lam mentries_82
                                                                    [(lam elem_84
                                                                    [(lam inner_map_86
                                                                    [(lam inner_entries_87
                                                                    [(lam inner_head_88
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    inner_head_88])
                                                                    [(force
                                                                    (builtin headList))
                                                                    inner_entries_87]])
                                                                    [(builtin unMapData)
                                                                    inner_map_86]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    elem_84]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    mentries_82]])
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
                                                                [count_assets_36
                                                                  mentries_35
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
                                                                 (lam entries_37
                                                                   (lam acc_38
                                                                    [(lam empty_39
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_39
                                                                    (delay
                                                                    acc_38)
                                                                    (delay
                                                                    [(lam entry_41
                                                                    [(lam epol_43
                                                                    [(lam rest_45
                                                                    [(lam match_47
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_47
                                                                    (delay
                                                                    [(lam imap_49
                                                                    [(lam ientries_51
                                                                    [(lam count_inner_53
                                                                    [(lam nacc_62
                                                                    [self
                                                                    rest_45
                                                                    nacc_62])
                                                                    [count_inner_53
                                                                    ientries_51
                                                                    acc_38]])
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
                                                                    (lam ilist_54
                                                                    (lam iacc_55
                                                                    [(lam iempty_56
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    iempty_56
                                                                    (delay
                                                                    iacc_55)
                                                                    (delay
                                                                    [(lam itail_58
                                                                    [(lam niacc_61
                                                                    [inner_self
                                                                    itail_58
                                                                    niacc_61])
                                                                    [(builtin addInteger)
                                                                    iacc_55
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    ilist_54]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    ilist_54]])))]])
                                                                    [(builtin unMapData)
                                                                    imap_49]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    entry_41]])
                                                                    (delay
                                                                    [self
                                                                    rest_45
                                                                    acc_38])]))
                                                                    [(builtin equalsData)
                                                                    epol_43
                                                                    CURRENT_POLICY_ID]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    entries_37]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    entry_41]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    entries_37]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    entries_37]])))]])
                                                          [(builtin unMapData)
                                                            mint_34]])
                                                       [(force
                                                          (builtin headList))
                                                         tl_68]])
                                                    [(force (builtin tailList))
                                                      tl_67]])
                                                 [(force (builtin tailList))
                                                   tl_66]])
                                              [(force (builtin tailList))
                                                tl_65]])
                                           [(force (builtin tailList))
                                             txfields_64]])
                                        [(force (force (builtin sndPair)))
                                          pair_74]])
                                     [(builtin unConstrData) NFT_CONTEXT]])
                                  [(lam pair_31
                                     [(lam txfields_13
                                        [(lam tl_14
                                           [(lam tl_15
                                              [(lam tl_16
                                                 [(lam tl_17
                                                    [(lam tl_18
                                                       [(lam tl_19
                                                          [(lam tl_20
                                                             [(lam tl_21
                                                                [(lam sig_data
                                                                   [(lam sig_list
                                                                    [(lam check_sig_3
                                                                    [check_sig_3
                                                                    sig_list
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MINT_REDEEMER]]]]])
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
                                                                    (lam sigs_1
                                                                    (lam pkh_2
                                                                    [(lam empty_5
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_5
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_7
                                                                    [(lam match_9
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_9
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_11
                                                                    [self
                                                                    rest_11
                                                                    pkh_2])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_1]])]))
                                                                    [(builtin equalsData)
                                                                    sig_7
                                                                    pkh_2]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_1]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_1]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                  [(force
                                                                    (builtin headList))
                                                                    tl_21]])
                                                               [(force
                                                                  (builtin tailList))
                                                                 tl_20]])
                                                            [(force
                                                               (builtin tailList))
                                                              tl_19]])
                                                         [(force
                                                            (builtin tailList))
                                                           tl_18]])
                                                      [(force
                                                         (builtin tailList))
                                                        tl_17]])
                                                   [(force (builtin tailList))
                                                     tl_16]])
                                                [(force (builtin tailList))
                                                  tl_15]])
                                             [(force (builtin tailList)) tl_14]])
                                          [(force (builtin tailList))
                                            txfields_13]])
                                       [(force (force (builtin sndPair)))
                                         pair_31]])
                                    [(builtin unConstrData) NFT_CONTEXT]]])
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