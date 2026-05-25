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
                             [(lam nil_100
                                [(lam idx_d_101
                                   [(lam ref_list_102
                                      [(lam hash_d_103
                                         [(lam ref_fields_104
                                            [(lam MINT_AUTH_UTXO
                                               [(lam count_items_1
                                                  [(lam pair_25
                                                     [(lam txfields_23
                                                        [(lam fld_20
                                                           [(lam fld_list_21
                                                              [(lam WS_COUNT
                                                                 (force
                                                                   [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_32
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_32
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
                                                                    [(lam pair_73
                                                                    [(lam txfields_63
                                                                    [(lam tl_64
                                                                    [(lam tl_65
                                                                    [(lam tl_66
                                                                    [(lam tl_67
                                                                    [(lam mint_33
                                                                    [(lam mentries_34
                                                                    [(lam count_assets_35
                                                                    [(lam WS_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_80
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_80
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
                                                                    [(lam WS_QTY_uw_93
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_99
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_99
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_QTY_uw_93
                                                                    (con integer 1)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(builtin unIData)
                                                                    [(lam mentries_81
                                                                    [(lam elem_83
                                                                    [(lam inner_map_85
                                                                    [(lam inner_entries_86
                                                                    [(lam inner_head_87
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    inner_head_87])
                                                                    [(force
                                                                    (builtin headList))
                                                                    inner_entries_86]])
                                                                    [(builtin unMapData)
                                                                    inner_map_85]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    elem_83]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    mentries_81]])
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
                                                                    [count_assets_35
                                                                    mentries_34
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
                                                                    (lam entries_36
                                                                    (lam acc_37
                                                                    [(lam empty_38
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_38
                                                                    (delay
                                                                    acc_37)
                                                                    (delay
                                                                    [(lam entry_40
                                                                    [(lam epol_42
                                                                    [(lam rest_44
                                                                    [(lam match_46
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_46
                                                                    (delay
                                                                    [(lam imap_48
                                                                    [(lam ientries_50
                                                                    [(lam count_inner_52
                                                                    [(lam nacc_61
                                                                    [self
                                                                    rest_44
                                                                    nacc_61])
                                                                    [count_inner_52
                                                                    ientries_50
                                                                    acc_37]])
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
                                                                    (lam ilist_53
                                                                    (lam iacc_54
                                                                    [(lam iempty_55
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    iempty_55
                                                                    (delay
                                                                    iacc_54)
                                                                    (delay
                                                                    [(lam itail_57
                                                                    [(lam niacc_60
                                                                    [inner_self
                                                                    itail_57
                                                                    niacc_60])
                                                                    [(builtin addInteger)
                                                                    iacc_54
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    ilist_53]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    ilist_53]])))]])
                                                                    [(builtin unMapData)
                                                                    imap_48]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    entry_40]])
                                                                    (delay
                                                                    [self
                                                                    rest_44
                                                                    acc_37])]))
                                                                    [(builtin equalsData)
                                                                    epol_42
                                                                    CURRENT_POLICY_ID]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    entries_36]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    entry_40]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    entries_36]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    entries_36]])))]])
                                                                    [(builtin unMapData)
                                                                    mint_33]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_67]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_66]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_65]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_64]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_63]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_73]])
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
                                                                    MINT_AUTH_UTXO]])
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
                                                ref_fields_104]])
                                           [(force (builtin mkCons))
                                             hash_d_103
                                             ref_list_102]])
                                        [(builtin bData)
                                          (con bytestring #0123456789abcdef0123456789abcdef0123456789abcdef01234567)]])
                                     [(force (builtin mkCons))
                                       idx_d_101
                                       nil_100]])
                                  [(builtin iData) (con integer 1)]])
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