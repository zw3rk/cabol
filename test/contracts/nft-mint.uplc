(program 1.0.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam NFT_CONTEXT
           [(lam v3_ctx_tail1
              [(lam MINT_REDEEMER
                 [(lam v3_ctx_tail2
                    [(lam v3_scriptInfo
                       [(lam count_items_1
                          [(lam ignore_76
                             [(lam ignore_75
                                [(lam ignore_74
                                   [(lam WS_MINTED_ASSET_QTY
                                      [(lam ignore_73 (con unit ()))
                                        (force
                                          [(force (builtin ifThenElse))
                                            [(lam eq_result_72
                                               (force
                                                 [(force (builtin ifThenElse))
                                                   eq_result_72
                                                   (delay (con bool False))
                                                   (delay (con bool True))]))
                                              [(builtin equalsInteger)
                                                WS_MINTED_ASSET_QTY
                                                (con integer 1)]]
                                            (delay (error))
                                            (delay (con unit ()))])])
                                     [(lam tail_66
                                        [(force (builtin headList)) tail_66])
                                       [(force (builtin tailList))
                                         [(force (builtin headList))
                                           [(force (builtin tailList))
                                             [(force (builtin tailList))
                                               [(force
                                                  (force (builtin sndPair)))
                                                 [(builtin unConstrData)
                                                   NFT_CONTEXT]]]]]]]])
                                  (force
                                    [(force (builtin ifThenElse))
                                      [(lam eq_result_64
                                         (force
                                           [(force (builtin ifThenElse))
                                             eq_result_64
                                             (delay (con bool False))
                                             (delay (con bool True))]))
                                        [(builtin equalsInteger)
                                          (con integer 0)
                                          (con integer 1)]]
                                      (delay (error))
                                      (delay (con unit ()))])])
                               [(lam pair_58
                                  [(lam txfields_48
                                     [(lam tl_49
                                        [(lam tl_50
                                           [(lam tl_51
                                              [(lam tl_52
                                                 [(lam mint_18
                                                    [(lam mentries_19
                                                       [(lam count_assets_20
                                                          [(lam WS_MINTED_ASSET_COUNT
                                                             (con unit ()))
                                                            [count_assets_20
                                                              mentries_19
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
                                                             (lam entries_21
                                                               (lam acc_22
                                                                 [(lam empty_23
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_23
                                                                    (delay
                                                                    acc_22)
                                                                    (delay
                                                                    [(lam entry_25
                                                                    [(lam epol_27
                                                                    [(lam rest_29
                                                                    [(lam match_31
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_31
                                                                    (delay
                                                                    [(lam imap_33
                                                                    [(lam ientries_35
                                                                    [(lam count_inner_37
                                                                    [(lam nacc_46
                                                                    [self
                                                                    rest_29
                                                                    nacc_46])
                                                                    [count_inner_37
                                                                    ientries_35
                                                                    acc_22]])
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
                                                                    (lam ilist_38
                                                                    (lam iacc_39
                                                                    [(lam iempty_40
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    iempty_40
                                                                    (delay
                                                                    iacc_39)
                                                                    (delay
                                                                    [(lam itail_42
                                                                    [(lam niacc_45
                                                                    [inner_self
                                                                    itail_42
                                                                    niacc_45])
                                                                    [(builtin addInteger)
                                                                    iacc_39
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    ilist_38]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    ilist_38]])))]])
                                                                    [(builtin unMapData)
                                                                    imap_33]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    entry_25]])
                                                                    (delay
                                                                    [self
                                                                    rest_29
                                                                    acc_22])]))
                                                                    [(builtin equalsData)
                                                                    epol_27
                                                                    CURRENT_POLICY_ID]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    entries_21]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    entry_25]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    entries_21]])]))
                                                                   [(force
                                                                    (builtin nullList))
                                                                    entries_21]])))]])
                                                      [(builtin unMapData)
                                                        mint_18]])
                                                   [(force (builtin headList))
                                                     tl_52]])
                                                [(force (builtin tailList))
                                                  tl_51]])
                                             [(force (builtin tailList)) tl_50]])
                                          [(force (builtin tailList)) tl_49]])
                                       [(force (builtin tailList)) txfields_48]])
                                    [(force (force (builtin sndPair))) pair_58]])
                                 [(builtin unConstrData) NFT_CONTEXT]]])
                            (force
                              [(force (builtin ifThenElse))
                                [(lam eq_result_17
                                   (force
                                     [(force (builtin ifThenElse))
                                       eq_result_17
                                       (delay (con bool False))
                                       (delay (con bool True))]))
                                  [(builtin equalsInteger)
                                    WS_MINTED_ASSET_COUNT
                                    (con integer 1)]]
                                (delay (error))
                                (delay (con unit ()))])])
                         [(lam f
                            [(lam x [f (lam v [x x v])])
                              (lam x [f (lam v [x x v])])])
                           (lam self
                             (lam lst_2
                               (lam acc_3
                                 [(lam is_null_9
                                    (force
                                      [(force (builtin ifThenElse))
                                        [(builtin equalsInteger)
                                          is_null_9
                                          (con integer 0)]
                                        (delay acc_3)
                                        (delay
                                          [(lam head_10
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
                                                         [self tail_12 acc_3])]))
                                                  [(force (builtin tailList))
                                                    lst_2]])
                                               [(builtin equalsInteger)
                                                 head_10
                                                 MINT_AUTHORITY_UTXO]])
                                            [(force (builtin headList)) lst_2]])]))
                                   [(lam f
                                      [(lam x [f (lam v [x x v])])
                                        (lam x [f (lam v [x x v])])])
                                     (lam length_rec
                                       (lam lst
                                         (lam acc
                                           (force
                                             [(force (builtin ifThenElse))
                                               [(force (builtin nullList)) lst]
                                               (delay acc)
                                               (delay
                                                 [length_rec
                                                   [(force (builtin tailList))
                                                     lst]
                                                   [(builtin addInteger)
                                                     acc
                                                     (con integer 1)]])]))))
                                     lst_2
                                     (con integer 0)]])))]])
                      [(force (builtin headList)) v3_ctx_tail2]])
                   [(force (builtin tailList)) v3_ctx_tail1]])
                [(force (builtin headList)) v3_ctx_tail1]])
             [(force (builtin tailList)) v3_ctx_fields]])
          [(force (builtin headList)) v3_ctx_fields]])
       [(force (force (builtin sndPair))) v3_ctx_pair]])
    [(builtin unConstrData) ctx]]))