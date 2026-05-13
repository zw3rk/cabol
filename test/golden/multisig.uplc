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
                                         [(lam loop_4
                                            [loop_4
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
                                                       (delay (con unit ()))
                                                       (delay
                                                         (force
                                                           [(force
                                                              (builtin ifThenElse))
                                                             [(lam check_contains_16
                                                                [check_contains_16
                                                                  [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MULTISIG_CONTEXT]]]
                                                                  [(lam elem_9
                                                                    [(lam epair_10
                                                                    [(lam efields_11
                                                                    [(lam subfield_12
                                                                    subfield_12)
                                                                    [(force
                                                                    (builtin headList))
                                                                    efields_11]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    epair_10]])
                                                                    [(builtin unConstrData)
                                                                    elem_9]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MULTISIG_DATUM]]]]]])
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
                                                                   (lam lst_17
                                                                    (lam item_18
                                                                    [(lam is_null_23
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin equalsInteger)
                                                                    is_null_23
                                                                    (con integer 0)]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    [(lam head_24
                                                                    [(lam is_eq_25
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    is_eq_25
                                                                    (delay
                                                                    (con bool True))
                                                                    (delay
                                                                    [(lam tail_26
                                                                    [self
                                                                    tail_26
                                                                    item_18])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lst_17]])]))
                                                                    [(builtin equalsInteger)
                                                                    head_24
                                                                    item_18]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lst_17]])]))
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
                                                                    lst_17
                                                                    (con integer 0)]])))]]
                                                             (delay
                                                               [(lam add_result_28
                                                                  [(lam WS_SIGNER_INDEX
                                                                    [self
                                                                    WS_SIGNER_INDEX
                                                                    add_result_28])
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