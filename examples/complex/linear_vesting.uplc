(program 1.1.0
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
                                            [(lam ignore_107
                                               [(lam WS_NOW
                                                  (force
                                                    [(force
                                                       (builtin ifThenElse))
                                                      [(lam y_63_int_66
                                                         [(builtin lessThanInteger)
                                                           WS_NOW
                                                           y_63_int_66])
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
                                                                    VESTING_DATUM]]]]]]]
                                                      (delay (error))
                                                      (delay
                                                        (force
                                                          [(force
                                                             (builtin ifThenElse))
                                                            [(lam y_69_int_72
                                                               [(lam lt_result_73
                                                                  (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lt_result_73
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                 [(builtin lessThanInteger)
                                                                   WS_NOW
                                                                   y_69_int_72]])
                                                              [(builtin unIData)
                                                                [(force
                                                                   (builtin headList))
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
                                                                    VESTING_DATUM]]]]]]]]
                                                            (delay
                                                              [(lam WS_UNLOCKED_uw_75
                                                                 (force
                                                                   [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_101_int_105
                                                                    [(builtin lessThanInteger)
                                                                    WS_UNLOCKED_uw_75
                                                                    x_101_int_105])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    VESTING_REDEEMER]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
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
                                                            (delay
                                                              [(lam WS_ELAPSED
                                                                 [(lam WS_DURATION
                                                                    [(lam WS_UNLOCKED
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_101_int_105
                                                                    [(builtin lessThanInteger)
                                                                    WS_UNLOCKED
                                                                    x_101_int_105])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    VESTING_REDEEMER]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam x_92
                                                                    [(builtin divideInteger)
                                                                    x_92
                                                                    WS_DURATION])
                                                                    [(lam x_96_int_99
                                                                    [(builtin multiplyInteger)
                                                                    x_96_int_99
                                                                    WS_ELAPSED])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    VESTING_DATUM]]]]]]]])
                                                                   [(lam x_84_int_87
                                                                    [(lam y_85_int_88
                                                                    [(builtin subtractInteger)
                                                                    x_84_int_87
                                                                    y_85_int_88])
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
                                                                    [(force
                                                                    (builtin headList))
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
                                                                    VESTING_DATUM]]]]]]]]])
                                                                [(lam y_79_int_81
                                                                   [(builtin subtractInteger)
                                                                    WS_NOW
                                                                    y_79_int_81])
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
                                                                    VESTING_DATUM]]]]]]]])]))]))
                                                 [(lam vf_ctx_pair
                                                    [(lam vf_ctx_fields
                                                       [(lam tl_45
                                                          [(lam tl_46
                                                             [(lam tl_47
                                                                [(lam tl_48
                                                                   [(lam tl_49
                                                                    [(lam tl_50
                                                                    [(lam tl_51
                                                                    [(lam vf_vr_data
                                                                    [(lam vf_vr_pair
                                                                    [(lam vf_vr_fields
                                                                    [(lam vf_lb_data
                                                                    [(lam vf_lb_pair
                                                                    [(lam vf_lb_fields
                                                                    [(lam vf_ext_data
                                                                    [(lam vf_ext_pair
                                                                    [(lam vf_ext_fields
                                                                    [(lam vf_val_data
                                                                    [(builtin unIData)
                                                                    vf_val_data])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vf_ext_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vf_ext_pair]])
                                                                    [(builtin unConstrData)
                                                                    vf_ext_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vf_lb_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vf_lb_pair]])
                                                                    [(builtin unConstrData)
                                                                    vf_lb_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vf_vr_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vf_vr_pair]])
                                                                    [(builtin unConstrData)
                                                                    vf_vr_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_51]])
                                                                    [(force
                                                                    (builtin tailList))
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
                                                           vf_ctx_fields]])
                                                      [(force
                                                         (force
                                                           (builtin sndPair)))
                                                        vf_ctx_pair]])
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