(program 1.0.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam NFT_CONTEXT
           [(lam v3_ctx_tail1
              [(lam v3_ctx_tail2
                 [(lam v3_scriptInfo
                    [(lam v3_mint_pair
                       [(lam v3_mint_fields
                          [(lam CURRENT_POLICY_ID
                             [(lam nil_97
                                [(lam idx_d_98
                                   [(lam ref_list_99
                                      [(lam hash_d_100
                                         [(lam ref_fields_101
                                            [(lam MINT_AUTHORITY_UTXO
                                               [(lam count_items_1
                                                  [(lam pair_25
                                                     [(lam txfields_23
                                                        [(lam fld_20
                                                           [(lam fld_list_21
                                                              [(lam WS_MINTED_ASSET_COUNT
                                                                 (force
                                                                   [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_31
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_31
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_MINTED_ASSET_COUNT
                                                                    (con integer 1)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam pair_72
                                                                    [(lam txfields_62
                                                                    [(lam tl_63
                                                                    [(lam tl_64
                                                                    [(lam tl_65
                                                                    [(lam tl_66
                                                                    [(lam mint_32
                                                                    [(lam mentries_33
                                                                    [(lam count_assets_34
                                                                    [(lam WS_MINTED_ASSET_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_78
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_78
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_MINTED_ASSET_COUNT
                                                                    (con integer 1)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_MINTED_ASSET_QTY_int_91
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_96
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_96
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_MINTED_ASSET_QTY_int_91
                                                                    (con integer 1)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(builtin unIData)
                                                                    [(lam mentries_79
                                                                    [(lam elem_81
                                                                    [(lam inner_map_83
                                                                    [(lam inner_entries_84
                                                                    [(lam inner_head_85
                                                                    [(lam nmapsub_82
                                                                    nmapsub_82)
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    inner_head_85]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    inner_entries_84]])
                                                                    [(builtin unMapData)
                                                                    inner_map_83]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    elem_81]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    mentries_79]])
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
                                                                    [count_assets_34
                                                                    mentries_33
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
                                                                    (lam entries_35
                                                                    (lam acc_36
                                                                    [(lam empty_37
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_37
                                                                    (delay
                                                                    acc_36)
                                                                    (delay
                                                                    [(lam entry_39
                                                                    [(lam epol_41
                                                                    [(lam rest_43
                                                                    [(lam match_45
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_45
                                                                    (delay
                                                                    [(lam imap_47
                                                                    [(lam ientries_49
                                                                    [(lam count_inner_51
                                                                    [(lam nacc_60
                                                                    [self
                                                                    rest_43
                                                                    nacc_60])
                                                                    [count_inner_51
                                                                    ientries_49
                                                                    acc_36]])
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
                                                                    (lam ilist_52
                                                                    (lam iacc_53
                                                                    [(lam iempty_54
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    iempty_54
                                                                    (delay
                                                                    iacc_53)
                                                                    (delay
                                                                    [(lam itail_56
                                                                    [(lam niacc_59
                                                                    [inner_self
                                                                    itail_56
                                                                    niacc_59])
                                                                    [(builtin addInteger)
                                                                    iacc_53
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    ilist_52]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    ilist_52]])))]])
                                                                    [(builtin unMapData)
                                                                    imap_47]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    entry_39]])
                                                                    (delay
                                                                    [self
                                                                    rest_43
                                                                    acc_36])]))
                                                                    [(builtin equalsData)
                                                                    epol_41
                                                                    CURRENT_POLICY_ID]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    entries_35]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    entry_39]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    entries_35]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    entries_35]])))]])
                                                                    [(builtin unMapData)
                                                                    mint_32]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_66]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_65]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_64]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_63]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_62]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_72]])
                                                                    [(builtin unConstrData)
                                                                    NFT_CONTEXT]])]))
                                                                [count_items_1
                                                                  fld_list_21
                                                                  (con integer 0)]])
                                                             [(builtin unListData)
                                                               fld_20]])
                                                          [(force
                                                             (builtin headList))
                                                            txfields_23]])
                                                       [(force
                                                          (force
                                                            (builtin sndPair)))
                                                         pair_25]])
                                                    [(builtin unConstrData)
                                                      NFT_CONTEXT]])
                                                 [(lam f
                                                    [(lam x
                                                       [f (lam v [x x v])])
                                                      (lam x
                                                        [f (lam v [x x v])])])
                                                   (lam self
                                                     (lam lst_2
                                                       (lam acc_3
                                                         [(lam is_null_9
                                                            (force
                                                              [(force
                                                                 (builtin ifThenElse))
                                                                is_null_9
                                                                (delay acc_3)
                                                                (delay
                                                                  [(lam head_10
                                                                    [(lam ii_pair_14
                                                                    [(lam ii_fields_15
                                                                    [(lam ii_ref_16
                                                                    [(lam is_eq_11
                                                                    [(lam tail_12
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    is_eq_11
                                                                    (delay
                                                                    [(lam new_acc_13
                                                                    [self
                                                                    tail_12
                                                                    new_acc_13])
                                                                    [(builtin addInteger)
                                                                    acc_3
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [self
                                                                    tail_12
                                                                    acc_3])]))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lst_2]])
                                                                    [(builtin equalsData)
                                                                    ii_ref_16
                                                                    MINT_AUTHORITY_UTXO]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ii_fields_15]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ii_pair_14]])
                                                                    [(builtin unConstrData)
                                                                    head_10]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lst_2]])]))
                                                           [(force
                                                              (builtin nullList))
                                                             lst_2]])))]])
                                              [(builtin constrData)
                                                (con integer 0)
                                                ref_fields_101]])
                                           [(force (builtin mkCons))
                                             hash_d_100
                                             ref_list_99]])
                                        [(builtin bData)
                                          (con bytestring #b4a3c2d1e5f6789012345678901234567890123456789012345678901234)]])
                                     [(force (builtin mkCons)) idx_d_98 nil_97]])
                                  [(builtin iData) (con integer 0)]])
                               [(builtin mkNilData) (con unit ())]])
                            [(force (builtin headList)) v3_mint_fields]])
                         [(force (force (builtin sndPair))) v3_mint_pair]])
                      [(builtin unConstrData) v3_scriptInfo]])
                   [(force (builtin headList)) v3_ctx_tail2]])
                [(force (builtin tailList)) v3_ctx_tail1]])
             [(force (builtin tailList)) v3_ctx_fields]])
          [(force (builtin headList)) v3_ctx_fields]])
       [(force (force (builtin sndPair))) v3_ctx_pair]])
    [(builtin unConstrData) ctx]]))