(program 1.0.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam MULTISIG_CONTEXT
           [(lam v3_ctx_tail1
              [(lam v3_ctx_tail2
                 [(lam v3_scriptInfo
                    [(lam v3_si_pair
                       [(lam v3_si_fields
                          [(lam v3_si_tail
                             [(lam v3_maybeDatum
                                [(lam v3_md_pair
                                   [(lam v3_md_fields
                                      [(lam MULTISIG_DATUM
                                         [(lam loop_7
                                            [loop_7
                                              (con integer 1)
                                              (con integer 0)])
                                           [(lam f
                                              [(lam x [f (lam v [x x v])])
                                                (lam x [f (lam v [x x v])])])
                                             (lam self
                                               (lam WS_IDX
                                                 (lam WS_VALID_SIGS
                                                   (force
                                                     [(force
                                                        (builtin ifThenElse))
                                                       [(builtin lessThanInteger)
                                                         (con integer 7)
                                                         WS_IDX]
                                                       (delay
                                                         (force
                                                           [(force
                                                              (builtin ifThenElse))
                                                             [(lam y_2_int_5
                                                                [(builtin lessThanInteger)
                                                                  WS_VALID_SIGS
                                                                  y_2_int_5])
                                                               [(builtin unIData)
                                                                 [(force
                                                                    (builtin headList))
                                                                   [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MULTISIG_DATUM]]]]]]
                                                             (delay (error))
                                                             (delay
                                                               (con unit ()))]))
                                                       (delay
                                                         (force
                                                           [(force
                                                              (builtin ifThenElse))
                                                             [(lam pair_62
                                                                [(lam txfields_44
                                                                   [(lam tl_45
                                                                    [(lam tl_46
                                                                    [(lam tl_47
                                                                    [(lam tl_48
                                                                    [(lam tl_49
                                                                    [(lam tl_50
                                                                    [(lam tl_51
                                                                    [(lam tl_52
                                                                    [(lam fld_41
                                                                    [(lam fld_list_42
                                                                    [(lam check_contains_29
                                                                    [check_contains_29
                                                                    fld_list_42
                                                                    [(lam idx_find_14
                                                                    [(lam fnd_zi_26
                                                                    [idx_find_14
                                                                    [(builtin unListData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MULTISIG_DATUM]]]]
                                                                    fnd_zi_26])
                                                                    [(builtin subtractInteger)
                                                                    WS_IDX
                                                                    (con integer 1)]])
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
                                                                    (lam fnd_lst_15
                                                                    (lam fnd_idx_16
                                                                    [(lam fnd_iz_17
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    fnd_iz_17
                                                                    (delay
                                                                    [(force
                                                                    (builtin headList))
                                                                    fnd_lst_15])
                                                                    (delay
                                                                    [(lam fnd_t_18
                                                                    [(lam fnd_dec_19
                                                                    [self
                                                                    fnd_t_18
                                                                    fnd_dec_19])
                                                                    [(builtin subtractInteger)
                                                                    fnd_idx_16
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    fnd_lst_15]])]))
                                                                    [(builtin equalsInteger)
                                                                    fnd_idx_16
                                                                    (con integer 0)]])))]]])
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
                                                                    (lam lst_30
                                                                    (lam item_31
                                                                    [(lam is_null_37
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin equalsInteger)
                                                                    is_null_37
                                                                    (con integer 0)]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    [(lam head_38
                                                                    [(lam is_eq_39
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    is_eq_39
                                                                    (delay
                                                                    (con bool True))
                                                                    (delay
                                                                    [(lam tail_40
                                                                    [self
                                                                    tail_40
                                                                    item_31])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lst_30]])]))
                                                                    [(builtin equalsData)
                                                                    head_38
                                                                    item_31]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lst_30]])]))
                                                                    [(lam f
                                                                    [(lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])
                                                                    (lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])])
                                                                    (lam length_rec
                                                                    (lam lst
                                                                    (lam acc
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lst]
                                                                    (delay acc)
                                                                    (delay
                                                                    [length_rec
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lst]
                                                                    [(builtin addInteger)
                                                                    acc
                                                                    (con integer 1)]])]))))
                                                                    lst_30
                                                                    (con integer 0)]])))]])
                                                                    [(builtin unListData)
                                                                    fld_41]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_52]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_51]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_50]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_49]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_48]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_47]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_46]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_45]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_44]])
                                                                  [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_62]])
                                                               [(builtin unConstrData)
                                                                 MULTISIG_CONTEXT]]
                                                             (delay
                                                               [(lam add_result_66
                                                                  [(lam WS_IDX
                                                                    [self
                                                                    WS_IDX
                                                                    add_result_66])
                                                                    [(builtin addInteger)
                                                                    WS_IDX
                                                                    (con integer 1)]])
                                                                 [(builtin addInteger)
                                                                   WS_VALID_SIGS
                                                                   (con integer 1)]])
                                                             (delay
                                                               [(lam WS_IDX
                                                                  [self
                                                                    WS_IDX
                                                                    WS_VALID_SIGS])
                                                                 [(builtin addInteger)
                                                                   WS_IDX
                                                                   (con integer 1)]])]))]))))]])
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
             [(force (builtin tailList)) v3_ctx_fields]])
          [(force (builtin headList)) v3_ctx_fields]])
       [(force (force (builtin sndPair))) v3_ctx_pair]])
    [(builtin unConstrData) ctx]]))