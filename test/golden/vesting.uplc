(program 1.0.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam VESTING_CONTEXT
           [(lam v3_ctx_tail1
              [(lam VESTING_REDEEMER
                 [(lam v3_ctx_tail2
                    [(lam v3_scriptInfo
                       [(lam v3_si_pair
                          [(lam v3_si_fields
                             [(lam v3_si_tail
                                [(lam v3_maybeDatum
                                   [(lam v3_md_pair
                                      [(lam v3_md_fields
                                         [(lam VESTING_DATUM
                                            [(lam check_sig_3
                                               [(lam ignore_61 (con unit ()))
                                                 [(lam time_ctx_pair
                                                    [(lam time_ctx_fields
                                                       [(lam tl_44
                                                          [(lam tl_45
                                                             [(lam tl_46
                                                                [(lam tl_47
                                                                   [(lam tl_48
                                                                    [(lam tl_49
                                                                    [(lam tl_50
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
                                                                    [(lam time_valid_33
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    time_valid_33
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin lessThanInteger)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    VESTING_DATUM]]]]
                                                                    time_range_start]])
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
                                                           time_ctx_fields]])
                                                      [(force
                                                         (force
                                                           (builtin sndPair)))
                                                        time_ctx_pair]])
                                                   [(builtin unConstrData)
                                                     VESTING_CONTEXT]]])
                                              [(lam f
                                                 [(lam x [f (lam v [x x v])])
                                                   (lam x [f (lam v [x x v])])])
                                                (lam self
                                                  (lam sigs_1
                                                    (lam pkh_2
                                                      [(lam empty_5
                                                         (force
                                                           [(force
                                                              (builtin ifThenElse))
                                                             empty_5
                                                             (delay (error))
                                                             (delay
                                                               [(lam sig_7
                                                                  [(lam match_9
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_9
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_11
                                                                    [self
                                                                    rest_11
                                                                    pkh_2])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_1]])]))
                                                                    [(builtin equalsData)
                                                                    sig_7
                                                                    pkh_2]])
                                                                 [(force
                                                                    (builtin headList))
                                                                   sigs_1]])]))
                                                        [(force
                                                           (builtin nullList))
                                                          sigs_1]])))]])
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