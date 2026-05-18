(program 1.0.0 (lam ctx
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
                              [loop_5 (con integer 1) (con integer 0)])
                              [(lam f
                                [(lam x
                                  [f (lam v
                                      [x x v])])
                                  (lam x
                                    [f (lam v
                                        [x x v])])])
                                (lam self
                                  (lam WS_SIGNER_INDEX
                                    (lam WS_SIGNATURE_COUNT
                                      (force [(force (builtin ifThenElse)) [(builtin lessThanInteger) (con integer 3) WS_SIGNER_INDEX] (delay (con unit ())) (delay (force [(force (builtin ifThenElse)) [(lam check_contains_18
                                            [check_contains_18 [(force (builtin headList)) [(force (force (builtin sndPair))) [(builtin unConstrData) MULTISIG_CONTEXT]]] [(lam elem_11
                                                [(lam epair_12
                                                  [(lam efields_13
                                                    [(force (builtin headList)) efields_13])
                                                    [(force (force (builtin sndPair))) epair_12]])
                                                  [(builtin unConstrData) elem_11]])
                                                [(force (builtin headList)) [(force (builtin headList)) [(force (force (builtin sndPair))) [(builtin unConstrData) MULTISIG_DATUM]]]]]])
                                            [(lam f
                                              [(lam x
                                                [f (lam v
                                                    [x x v])])
                                                (lam x
                                                  [f (lam v
                                                      [x x v])])])
                                              (lam self
                                                (lam lst_19
                                                  (lam item_20
                                                    [(lam is_null_26
                                                      (force [(force (builtin ifThenElse)) [(builtin equalsInteger) is_null_26 (con integer 0)] (delay (con bool False)) (delay [(lam head_27
                                                          [(lam is_eq_28
                                                            (force [(force (builtin ifThenElse)) is_eq_28 (delay (con bool True)) (delay [(lam tail_29
                                                                [self tail_29 item_20])
                                                                [(force (builtin tailList)) lst_19]])]))
                                                            [(builtin equalsInteger) head_27 item_20]])
                                                          [(force (builtin headList)) lst_19]])]))
                                                      [(lam f
                                                        [(lam x
                                                          [f (lam v
                                                              [x x v])])
                                                          (lam x
                                                            [f (lam v
                                                                [x x v])])])
                                                        (lam length_rec
                                                          (lam lst
                                                            (lam acc
                                                              (force [(force (builtin ifThenElse)) [(force (builtin nullList)) lst] (delay acc) (delay [length_rec [(force (builtin tailList)) lst] [(builtin addInteger) acc (con integer 1)]])]))))
                                                        lst_19
                                                        (con integer 0)]])))]] (delay [(lam add_result_31
                                            [(lam WS_SIGNER_INDEX
                                              [self WS_SIGNER_INDEX add_result_31])
                                              [(builtin addInteger) WS_SIGNER_INDEX (con integer 1)]])
                                            [(builtin addInteger) WS_SIGNATURE_COUNT (con integer 1)]]) (delay [(lam WS_SIGNER_INDEX
                                            [self WS_SIGNER_INDEX WS_SIGNATURE_COUNT])
                                            [(builtin addInteger) WS_SIGNER_INDEX (con integer 1)]])]))]))))]])
                            [(force (builtin headList)) v3_md_fields]])
                          [(force (force (builtin sndPair))) v3_md_pair]])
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