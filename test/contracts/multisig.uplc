(program 1.0.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam MULTISIG_CONTEXT
           [(lam v3_ctx_tail1
              [(lam MULTISIG_REDEEMER
                 [(lam v3_ctx_tail2
                    [(lam v3_scriptInfo
                       [(lam v3_si_pair
                          [(lam v3_si_fields
                             [(lam v3_si_tail
                                [(lam v3_maybeDatum
                                   [(lam v3_md_pair
                                      [(lam v3_md_fields
                                         [(lam MULTISIG_DATUM
                                            [(lam loop_1
                                               [(lam ignore_25 (con unit ()))
                                                 (force
                                                   [(force
                                                      (builtin ifThenElse))
                                                     [(builtin lessThanInteger)
                                                       WS_SIGNATURE_COUNT
                                                       (con integer 2)]
                                                     (delay (error))
                                                     (delay (con unit ()))])])
                                              [(lam f
                                                 [(lam x [f (lam v [x x v])])
                                                   (lam x [f (lam v [x x v])])])
                                                (lam self
                                                  (lam WS-SIGNER-INDEX
                                                    (force
                                                      [(force
                                                         (builtin ifThenElse))
                                                        [(builtin lessThanInteger)
                                                          (con integer 3)
                                                          WS_SIGNER_INDEX]
                                                        (delay (con unit ()))
                                                        (delay
                                                          [(lam body_result_21
                                                             [(lam WS_SIGNER_INDEX
                                                                [self
                                                                  WS_SIGNER_INDEX])
                                                               [(builtin addInteger)
                                                                 WS_SIGNER_INDEX
                                                                 (con integer 1)]])
                                                            (force
                                                              [(force
                                                                 (builtin ifThenElse))
                                                                [(lam check_contains_7
                                                                   [check_contains_7
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MULTISIG_CONTEXT]]]
                                                                    [(lam elem_6
                                                                    elem_6)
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
                                                                    (lam lst_8
                                                                    (lam item_9
                                                                    [(lam is_null_14
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin equalsInteger)
                                                                    is_null_14
                                                                    (con integer 0)]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    [(lam head_15
                                                                    [(lam is_eq_16
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    is_eq_16
                                                                    (delay
                                                                    (con bool True))
                                                                    (delay
                                                                    [(lam tail_17
                                                                    [self
                                                                    tail_17
                                                                    item_9])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lst_8]])]))
                                                                    [(builtin equalsInteger)
                                                                    head_15
                                                                    item_9]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lst_8]])]))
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
                                                                    lst_8
                                                                    (con integer 0)]])))]]
                                                                (delay
                                                                  [(lam add_result_19
                                                                    (con unit ()))
                                                                    [(builtin addInteger)
                                                                    WS_SIGNATURE_COUNT
                                                                    (con integer 1)]])
                                                                (delay
                                                                  (con unit ()))])])])))]])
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
                [(force (builtin headList)) v3_ctx_tail1]])
             [(force (builtin tailList)) v3_ctx_fields]])
          [(force (builtin headList)) v3_ctx_fields]])
       [(force (force (builtin sndPair))) v3_ctx_pair]])
    [(builtin unConstrData) ctx]]))