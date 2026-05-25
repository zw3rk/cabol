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
                                                             [(lam check_contains_25
                                                                [check_contains_25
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
                                                                    MULTISIG_CONTEXT]]]]]]]]]]]
                                                                  [(lam idx_find_10
                                                                    [(lam fnd_zi_22
                                                                    [idx_find_10
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MULTISIG_DATUM]]]
                                                                    fnd_zi_22])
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
                                                                    (lam fnd_lst_11
                                                                    (lam fnd_idx_12
                                                                    [(lam fnd_iz_13
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    fnd_iz_13
                                                                    (delay
                                                                    [(force
                                                                    (builtin headList))
                                                                    fnd_lst_11])
                                                                    (delay
                                                                    [(lam fnd_t_14
                                                                    [(lam fnd_dec_15
                                                                    [self
                                                                    fnd_t_14
                                                                    fnd_dec_15])
                                                                    [(builtin subtractInteger)
                                                                    fnd_idx_12
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    fnd_lst_11]])]))
                                                                    [(builtin equalsInteger)
                                                                    fnd_idx_12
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
                                                                   (lam lst_26
                                                                    (lam item_27
                                                                    [(lam is_null_33
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin equalsInteger)
                                                                    is_null_33
                                                                    (con integer 0)]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    [(lam head_34
                                                                    [(lam is_eq_35
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    is_eq_35
                                                                    (delay
                                                                    (con bool True))
                                                                    (delay
                                                                    [(lam tail_36
                                                                    [self
                                                                    tail_36
                                                                    item_27])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lst_26]])]))
                                                                    [(builtin equalsInteger)
                                                                    head_34
                                                                    item_27]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lst_26]])]))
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
                                                                    lst_26
                                                                    (con integer 0)]])))]]
                                                             (delay
                                                               [(lam add_result_38
                                                                  [(lam WS_SIGNER_INDEX
                                                                    [self
                                                                    WS_SIGNER_INDEX
                                                                    add_result_38])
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