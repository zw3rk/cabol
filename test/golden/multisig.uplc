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
                                         [(lam loop_5
                                            [loop_5
                                              (con integer 1)
                                              (con integer 0)])
                                           [(lam f
                                              [(lam x [f (lam v [x x v])])
                                                (lam x [f (lam v [x x v])])])
                                             (lam self
                                               (lam WS_SIGNER_INDEX
                                                 (lam WS_SIGNATURE_COUNT
                                                   (force
                                                     [(force
                                                        (builtin ifThenElse))
                                                       [(builtin lessThanInteger)
                                                         (con integer 3)
                                                         WS_SIGNER_INDEX]
                                                       (delay
                                                         (force
                                                           [(force
                                                              (builtin ifThenElse))
                                                             [(builtin lessThanInteger)
                                                               WS_SIGNATURE_COUNT
                                                               (con integer 2)]
                                                             (delay (error))
                                                             (delay
                                                               (con unit ()))]))
                                                       (delay
                                                         (force
                                                           [(force
                                                              (builtin ifThenElse))
                                                             [(lam pair_60
                                                                [(lam txfields_42
                                                                   [(lam tl_43
                                                                    [(lam tl_44
                                                                    [(lam tl_45
                                                                    [(lam tl_46
                                                                    [(lam tl_47
                                                                    [(lam tl_48
                                                                    [(lam tl_49
                                                                    [(lam tl_50
                                                                    [(lam fld_39
                                                                    [(lam fld_list_40
                                                                    [(lam check_contains_27
                                                                    [check_contains_27
                                                                    fld_list_40
                                                                    [(lam idx_find_12
                                                                    [(lam fnd_zi_24
                                                                    [idx_find_12
                                                                    [(builtin unListData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MULTISIG_DATUM]]]]
                                                                    fnd_zi_24])
                                                                    [(builtin subtractInteger)
                                                                    WS_SIGNER_INDEX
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
                                                                    (lam fnd_lst_13
                                                                    (lam fnd_idx_14
                                                                    [(lam fnd_iz_15
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    fnd_iz_15
                                                                    (delay
                                                                    [(force
                                                                    (builtin headList))
                                                                    fnd_lst_13])
                                                                    (delay
                                                                    [(lam fnd_t_16
                                                                    [(lam fnd_dec_17
                                                                    [self
                                                                    fnd_t_16
                                                                    fnd_dec_17])
                                                                    [(builtin subtractInteger)
                                                                    fnd_idx_14
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    fnd_lst_13]])]))
                                                                    [(builtin equalsInteger)
                                                                    fnd_idx_14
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
                                                                    (lam lst_28
                                                                    (lam item_29
                                                                    [(lam is_null_35
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin equalsInteger)
                                                                    is_null_35
                                                                    (con integer 0)]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    [(lam head_36
                                                                    [(lam is_eq_37
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    is_eq_37
                                                                    (delay
                                                                    (con bool True))
                                                                    (delay
                                                                    [(lam tail_38
                                                                    [self
                                                                    tail_38
                                                                    item_29])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lst_28]])]))
                                                                    [(builtin equalsData)
                                                                    head_36
                                                                    item_29]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lst_28]])]))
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
                                                                    lst_28
                                                                    (con integer 0)]])))]])
                                                                    [(builtin unListData)
                                                                    fld_39]])
                                                                    [(force
                                                                    (builtin headList))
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
                                                                    tl_44]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_43]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_42]])
                                                                  [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_60]])
                                                               [(builtin unConstrData)
                                                                 MULTISIG_CONTEXT]]
                                                             (delay
                                                               [(lam add_result_64
                                                                  [(lam WS_SIGNER_INDEX
                                                                    [self
                                                                    WS_SIGNER_INDEX
                                                                    add_result_64])
                                                                    [(builtin addInteger)
                                                                    WS_SIGNER_INDEX
                                                                    (con integer 1)]])
                                                                 [(builtin addInteger)
                                                                   WS_SIGNATURE_COUNT
                                                                   (con integer 1)]])
                                                             (delay
                                                               [(lam WS_SIGNER_INDEX
                                                                  [self
                                                                    WS_SIGNER_INDEX
                                                                    WS_SIGNATURE_COUNT])
                                                                 [(builtin addInteger)
                                                                   WS_SIGNER_INDEX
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