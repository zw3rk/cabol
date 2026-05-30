(program 1.1.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam SCRIPT_CONTEXT
           [(lam v3_ctx_tail1
              [(lam v3_ctx_tail2
                 [(lam v3_scriptInfo
                    [(lam v3_si_pair
                       [(lam v3_si_fields
                          [(lam v3_si_tail
                             [(lam v3_maybeDatum
                                [(lam v3_md_pair
                                   [(lam v3_md_fields
                                      [(lam GIFT_DATUM
                                         (force
                                           [(force (builtin ifThenElse))
                                             [(lam not_result_37
                                                (force
                                                  [(force (builtin ifThenElse))
                                                    not_result_37
                                                    (delay (con bool False))
                                                    (delay (con bool True))]))
                                               [(lam pair_34
                                                  [(lam txfields_16
                                                     [(lam tl_17
                                                        [(lam tl_18
                                                           [(lam tl_19
                                                              [(lam tl_20
                                                                 [(lam tl_21
                                                                    [(lam tl_22
                                                                    [(lam tl_23
                                                                    [(lam tl_24
                                                                    [(lam fld_13
                                                                    [(lam fld_list_14
                                                                    [(lam check_contains_1
                                                                    [check_contains_1
                                                                    fld_list_14
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    GIFT_DATUM]]]])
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
                                                                    (lam lst_2
                                                                    (lam item_3
                                                                    [(lam is_null_9
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin equalsInteger)
                                                                    is_null_9
                                                                    (con integer 0)]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    [(lam head_10
                                                                    [(lam is_eq_11
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    is_eq_11
                                                                    (delay
                                                                    (con bool True))
                                                                    (delay
                                                                    [(lam tail_12
                                                                    [self
                                                                    tail_12
                                                                    item_3])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lst_2]])]))
                                                                    [(builtin equalsData)
                                                                    head_10
                                                                    item_3]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lst_2]])]))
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
                                                                    lst_2
                                                                    (con integer 0)]])))]])
                                                                    [(builtin unListData)
                                                                    fld_13]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_24]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_23]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_22]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_21]])
                                                                   [(force
                                                                    (builtin tailList))
                                                                    tl_20]])
                                                                [(force
                                                                   (builtin tailList))
                                                                  tl_19]])
                                                             [(force
                                                                (builtin tailList))
                                                               tl_18]])
                                                          [(force
                                                             (builtin tailList))
                                                            tl_17]])
                                                       [(force
                                                          (builtin tailList))
                                                         txfields_16]])
                                                    [(force
                                                       (force
                                                         (builtin sndPair)))
                                                      pair_34]])
                                                 [(builtin unConstrData)
                                                   SCRIPT_CONTEXT]]]
                                             (delay (error))
                                             (delay (con unit ()))]))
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