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
                                      [(lam VESTING_DATUM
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
                                                                    VESTING_DATUM]]]])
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
                                             (delay
                                               [(lam time_ctx_pair
                                                  [(lam time_ctx_fields
                                                     [(lam tl_53
                                                        [(lam tl_54
                                                           [(lam tl_55
                                                              [(lam tl_56
                                                                 [(lam tl_57
                                                                    [(lam tl_58
                                                                    [(lam tl_59
                                                                    [(lam time_vr_data
                                                                    [(lam time_vr_pair
                                                                    [(lam time_vr_fields
                                                                    [(lam time_lb_data
                                                                    [(lam time_lb_pair
                                                                    [(lam time_lb_fields
                                                                    [(lam time_ext_data
                                                                    [(lam time_ext_pair
                                                                    [(lam time_ext_fields
                                                                    [(lam time_val_data
                                                                    [(lam time_range_start
                                                                    [(lam deadline_38_int_39
                                                                    [(lam time_valid_41
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    time_valid_41
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin lessThanInteger)
                                                                    deadline_38_int_39
                                                                    time_range_start]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    VESTING_DATUM]]]]]])
                                                                    [(builtin unIData)
                                                                    time_val_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    time_ext_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_ext_pair]])
                                                                    [(builtin unConstrData)
                                                                    time_ext_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    time_lb_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_lb_pair]])
                                                                    [(builtin unConstrData)
                                                                    time_lb_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    time_vr_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_vr_pair]])
                                                                    [(builtin unConstrData)
                                                                    time_vr_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_59]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_58]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_57]])
                                                                   [(force
                                                                    (builtin tailList))
                                                                    tl_56]])
                                                                [(force
                                                                   (builtin tailList))
                                                                  tl_55]])
                                                             [(force
                                                                (builtin tailList))
                                                               tl_54]])
                                                          [(force
                                                             (builtin tailList))
                                                            tl_53]])
                                                       [(force
                                                          (builtin tailList))
                                                         time_ctx_fields]])
                                                    [(force
                                                       (force
                                                         (builtin sndPair)))
                                                      time_ctx_pair]])
                                                 [(builtin unConstrData)
                                                   SCRIPT_CONTEXT]])]))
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