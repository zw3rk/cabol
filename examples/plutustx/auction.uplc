(program 1.0.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam SCRIPT_CONTEXT
           [(lam v3_ctx_tail1
              [(lam AUCTION_REDEEMER
                 [(lam v3_ctx_tail2
                    [(lam v3_scriptInfo
                       [(lam v3_si_pair
                          [(lam v3_si_fields
                             [(lam v3_si_tail
                                [(lam v3_maybeDatum
                                   [(lam v3_md_pair
                                      [(lam v3_md_fields
                                         [(lam AUCTION_DATUM
                                            (force
                                              [(force (builtin ifThenElse))
                                                [(lam cc_unwrapped_124
                                                   [(builtin equalsInteger)
                                                     cc_unwrapped_124
                                                     (con integer 0)])
                                                  [(builtin unIData)
                                                    [(force (builtin headList))
                                                      [(force
                                                         (force
                                                           (builtin sndPair)))
                                                        [(builtin unConstrData)
                                                          AUCTION_REDEEMER]]]]]
                                                (delay
                                                  (force
                                                    [(force
                                                       (builtin ifThenElse))
                                                      [(lam x_71_int_75
                                                         [(lam y_72_int_76
                                                            [(lam gt_result_77
                                                               (force
                                                                 [(force
                                                                    (builtin ifThenElse))
                                                                   gt_result_77
                                                                   (delay
                                                                    (con bool False))
                                                                   (delay
                                                                    (con bool True))]))
                                                              [(builtin lessThanInteger)
                                                                y_72_int_76
                                                                x_71_int_75]])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    AUCTION_DATUM]]]]]]]]])
                                                        [(builtin unIData)
                                                          [(force
                                                             (builtin headList))
                                                            [(force
                                                               (builtin tailList))
                                                              [(force
                                                                 (force
                                                                   (builtin sndPair)))
                                                                [(builtin unConstrData)
                                                                  AUCTION_REDEEMER]]]]]]
                                                      (delay (error))
                                                      (delay
                                                        (force
                                                          [(force
                                                             (builtin ifThenElse))
                                                            [(lam x_80_int_84
                                                               [(lam y_81_int_85
                                                                  [(builtin lessThanInteger)
                                                                    x_80_int_84
                                                                    y_81_int_85])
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
                                                                    AUCTION_DATUM]]]]]]])
                                                              [(builtin unIData)
                                                                [(force
                                                                   (builtin headList))
                                                                  [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    AUCTION_REDEEMER]]]]]]
                                                            (delay (error))
                                                            (delay
                                                              [(lam time_ctx_pair
                                                                 [(lam time_ctx_fields
                                                                    [(lam tl_104
                                                                    [(lam tl_105
                                                                    [(lam tl_106
                                                                    [(lam tl_107
                                                                    [(lam tl_108
                                                                    [(lam tl_109
                                                                    [(lam tl_110
                                                                    [(lam time_vr_data
                                                                    [(lam time_vr_pair
                                                                    [(lam time_vr_fields
                                                                    [(lam time_ub_tail
                                                                    [(lam time_ub_data
                                                                    [(lam time_ub_pair
                                                                    [(lam time_ub_fields
                                                                    [(lam time_ext_data
                                                                    [(lam time_ext_pair
                                                                    [(lam time_ext_fields
                                                                    [(lam time_val_data
                                                                    [(lam time_range_end
                                                                    [(lam expiry_88_int_89
                                                                    [(lam time_valid_91
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    time_valid_91
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin lessThanInteger)
                                                                    time_range_end
                                                                    expiry_88_int_89]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    AUCTION_DATUM]]]]]])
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
                                                                    time_ub_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_ub_pair]])
                                                                    [(builtin unConstrData)
                                                                    time_ub_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    time_ub_tail]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    time_vr_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_vr_pair]])
                                                                    [(builtin unConstrData)
                                                                    time_vr_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_110]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_109]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_108]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_107]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_106]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_105]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_104]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    time_ctx_fields]])
                                                                   [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_ctx_pair]])
                                                                [(builtin unConstrData)
                                                                  SCRIPT_CONTEXT]])]))]))
                                                (delay
                                                  (force
                                                    [(force
                                                       (builtin ifThenElse))
                                                      [(lam cc_unwrapped_69
                                                         [(builtin equalsInteger)
                                                           cc_unwrapped_69
                                                           (con integer 1)])
                                                        [(builtin unIData)
                                                          [(force
                                                             (builtin headList))
                                                            [(force
                                                               (force
                                                                 (builtin sndPair)))
                                                              [(builtin unConstrData)
                                                                AUCTION_REDEEMER]]]]]
                                                      (delay
                                                        [(lam time_ctx_pair
                                                           [(lam time_ctx_fields
                                                              [(lam tl_16
                                                                 [(lam tl_17
                                                                    [(lam tl_18
                                                                    [(lam tl_19
                                                                    [(lam tl_20
                                                                    [(lam tl_21
                                                                    [(lam tl_22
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
                                                                    [(lam deadline_1_int_2
                                                                    [(lam time_valid_4
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    time_valid_4
                                                                    (delay
                                                                    [(lam pair_63
                                                                    [(lam txfields_45
                                                                    [(lam tl_46
                                                                    [(lam tl_47
                                                                    [(lam tl_48
                                                                    [(lam tl_49
                                                                    [(lam tl_50
                                                                    [(lam tl_51
                                                                    [(lam tl_52
                                                                    [(lam tl_53
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_35
                                                                    [check_sig_35
                                                                    sig_list
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    AUCTION_DATUM]]]])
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
                                                                    (lam sigs_33
                                                                    (lam pkh_34
                                                                    [(lam empty_37
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_37
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_39
                                                                    [(lam match_41
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_41
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_43
                                                                    [self
                                                                    rest_43
                                                                    pkh_34])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_33]])]))
                                                                    [(builtin equalsData)
                                                                    sig_39
                                                                    pkh_34]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_33]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_33]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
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
                                                                    tl_48]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_47]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_46]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_45]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_63]])
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_CONTEXT]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin lessThanInteger)
                                                                    deadline_1_int_2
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
                                                                    AUCTION_DATUM]]]]]])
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
                                                                    tl_16]])
                                                                [(force
                                                                   (builtin tailList))
                                                                  time_ctx_fields]])
                                                             [(force
                                                                (force
                                                                  (builtin sndPair)))
                                                               time_ctx_pair]])
                                                          [(builtin unConstrData)
                                                            SCRIPT_CONTEXT]])
                                                      (delay (error))]))]))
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