(program 1.0.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam SCRIPT_CONTEXT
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
                                            [(lam ignore_151
                                               [(lam ignore_150
                                                  [(lam ignore_148
                                                     [(lam WS_REMAINING
                                                        [(lam ignore_147
                                                           (con unit ()))
                                                          (force
                                                            [(force
                                                               (builtin ifThenElse))
                                                              [(builtin lessThanInteger)
                                                                (con integer 0)
                                                                WS_REMAINING]
                                                              (delay
                                                                [(lam pair_144
                                                                   [(lam txfields_138
                                                                    [(lam tl_139
                                                                    [(lam tl_140
                                                                    [(lam outputs_123
                                                                    [(lam tl_135
                                                                    [(lam txout_124
                                                                    [(lam pair_132
                                                                    [(lam outfields_125
                                                                    [(lam tl_129
                                                                    [(lam outvalue_126
                                                                    [(lam eq_127
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_127
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    outvalue_126
                                                                    WS_REMAINING]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_129]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_125]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_132]])
                                                                    [(builtin unConstrData)
                                                                    txout_124]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_135]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outputs_123]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_140]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_139]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_138]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_144]])
                                                                  [(builtin unConstrData)
                                                                    SCRIPT_CONTEXT]])
                                                              (delay
                                                                (con unit ()))])])
                                                       [(lam x_113_int_116
                                                          [(lam y_114_int_117
                                                             [(builtin subtractInteger)
                                                               x_113_int_116
                                                               y_114_int_117])
                                                            [(builtin unIData)
                                                              [(force
                                                                 (builtin headList))
                                                                [(force
                                                                   (force
                                                                    (builtin sndPair)))
                                                                  [(builtin unConstrData)
                                                                    VESTING_REDEEMER]]]]])
                                                         [(builtin unIData)
                                                           [(force
                                                              (builtin headList))
                                                             [(force
                                                                (builtin tailList))
                                                               [(force
                                                                  (force
                                                                    (builtin sndPair)))
                                                                 [(builtin unConstrData)
                                                                   VESTING_DATUM]]]]]]])
                                                    (force
                                                      [(force
                                                         (builtin ifThenElse))
                                                        [(lam x_107_int_110
                                                           [(builtin lessThanInteger)
                                                             (con integer 0)
                                                             x_107_int_110])
                                                          [(builtin unIData)
                                                            [(force
                                                               (builtin headList))
                                                              [(force
                                                                 (force
                                                                   (builtin sndPair)))
                                                                [(builtin unConstrData)
                                                                  VESTING_REDEEMER]]]]]
                                                        (delay (error))
                                                        (delay (con unit ()))])])
                                                 [(lam time_ctx_pair
                                                    [(lam time_ctx_fields
                                                       [(lam tl_49
                                                          [(lam tl_50
                                                             [(lam tl_51
                                                                [(lam tl_52
                                                                   [(lam tl_53
                                                                    [(lam tl_54
                                                                    [(lam tl_55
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
                                                                    [(lam deadline_34_int_35
                                                                    [(lam time_valid_37
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    time_valid_37
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin lessThanInteger)
                                                                    deadline_34_int_35
                                                                    time_range_start]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    VESTING_DATUM]]]]]]])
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
                                                                    tl_55]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_54]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_53]])
                                                                    [(force
                                                                    (builtin tailList))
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
                                                           time_ctx_fields]])
                                                      [(force
                                                         (force
                                                           (builtin sndPair)))
                                                        time_ctx_pair]])
                                                   [(builtin unConstrData)
                                                     SCRIPT_CONTEXT]]])
                                              [(lam pair_31
                                                 [(lam txfields_13
                                                    [(lam tl_14
                                                       [(lam tl_15
                                                          [(lam tl_16
                                                             [(lam tl_17
                                                                [(lam tl_18
                                                                   [(lam tl_19
                                                                    [(lam tl_20
                                                                    [(lam tl_21
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_3
                                                                    [check_sig_3
                                                                    sig_list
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
                                                                    (lam sigs_1
                                                                    (lam pkh_2
                                                                    [(lam empty_5
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_5
                                                                    (delay
                                                                    (error))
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
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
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
                                                                 tl_16]])
                                                            [(force
                                                               (builtin tailList))
                                                              tl_15]])
                                                         [(force
                                                            (builtin tailList))
                                                           tl_14]])
                                                      [(force
                                                         (builtin tailList))
                                                        txfields_13]])
                                                   [(force
                                                      (force (builtin sndPair)))
                                                     pair_31]])
                                                [(builtin unConstrData)
                                                  SCRIPT_CONTEXT]]])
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