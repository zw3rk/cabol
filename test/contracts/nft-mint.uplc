(program 1.0.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam NFT_CONTEXT
           [(lam v3_ctx_tail1
              [(lam MINT_REDEEMER
                 [(lam v3_ctx_tail2
                    [(lam v3_scriptInfo
                       [(lam v3_si_pair
                          [(lam v3_si_fields
                             [(lam v3_si_tail
                                [(lam v3_maybeDatum
                                   [(lam v3_md_pair
                                      [(lam v3_md_fields
                                         [(lam MINT_DATUM
                                            [(lam count_items_1
                                               [(lam ignore_32
                                                  [(lam ignore_31
                                                     [(lam WS_MINTED_ASSET_QTY
                                                        [(lam ignore_30
                                                           (con unit ()))
                                                          (force
                                                            [(builtin ifThenElse)
                                                              [(lam eq_result_29
                                                                 (force
                                                                   [(builtin ifThenElse)
                                                                    eq_result_29
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                [(builtin equalsInteger)
                                                                  WS_MINTED_ASSET_QTY
                                                                  (con integer 1)]]
                                                              (delay (error))
                                                              (delay
                                                                (con unit ()))])])
                                                       [(lam tail_23
                                                          [(builtin headList)
                                                            tail_23])
                                                         [(builtin tailList)
                                                           [(builtin headList)
                                                             [(builtin tailList)
                                                               [(builtin tailList)
                                                                 [(builtin sndPair)
                                                                   [(builtin unConstrData)
                                                                    NFT_CONTEXT]]]]]]]])
                                                    (force
                                                      [(builtin ifThenElse)
                                                        [(lam eq_result_21
                                                           (force
                                                             [(builtin ifThenElse)
                                                               eq_result_21
                                                               (delay
                                                                 (con bool False))
                                                               (delay
                                                                 (con bool True))]))
                                                          [(builtin equalsInteger)
                                                            (con integer 1)
                                                            (con integer 1)]]
                                                        (delay (error))
                                                        (delay (con unit ()))])])
                                                 (force
                                                   [(builtin ifThenElse)
                                                     [(lam eq_result_17
                                                        (force
                                                          [(builtin ifThenElse)
                                                            eq_result_17
                                                            (delay
                                                              (con bool False))
                                                            (delay
                                                              (con bool True))]))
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
                                                           [(builtin ifThenElse)
                                                             [(builtin equalsInteger)
                                                               is_null_9
                                                               (con integer 0)]
                                                             (delay acc_3)
                                                             (delay
                                                               [(lam head_10
                                                                  [(lam is_eq_11
                                                                    [(lam tail_12
                                                                    (force
                                                                    [(builtin ifThenElse)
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
                                                                    [(builtin tailList)
                                                                    lst_2]])
                                                                    [(builtin equalsInteger)
                                                                    head_10
                                                                    MINT_AUTHORITY_UTXO]])
                                                                 [(builtin headList)
                                                                   lst_2]])]))
                                                        [(lam f
                                                           [(lam x [f [x x]])
                                                             (lam x [f [x x]])])
                                                          (lam length_rec
                                                            (lam lst
                                                              (lam acc
                                                                [(force
                                                                   (builtin ifThenElse))
                                                                  [(force
                                                                    (builtin nullList))
                                                                    lst]
                                                                  acc
                                                                  [length_rec
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lst]
                                                                    [(force
                                                                    (builtin addInteger))
                                                                    acc
                                                                    (con integer 1)]]])))
                                                          lst_2
                                                          (con integer 0)]])))]])
                                           [(builtin headList) v3_md_fields]])
                                        [(builtin sndPair) v3_md_pair]])
                                     [(builtin unConstrData) v3_maybeDatum]])
                                  [(builtin headList) v3_si_tail]])
                               [(builtin tailList) v3_si_fields]])
                            [(builtin sndPair) v3_si_pair]])
                         [(builtin unConstrData) v3_scriptInfo]])
                      [(builtin headList) v3_ctx_tail2]])
                   [(builtin tailList) v3_ctx_tail1]])
                [(builtin headList) v3_ctx_tail1]])
             [(builtin tailList) v3_ctx_fields]])
          [(builtin headList) v3_ctx_fields]])
       [(builtin sndPair) v3_ctx_pair]])
    [(builtin unConstrData) ctx]]))