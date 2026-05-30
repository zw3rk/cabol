(program 1.1.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam STAKING_CONTEXT
           [(lam v3_ctx_tail1
              [(lam STAKING_REDEEMER
                 [(lam v3_ctx_tail2
                    [(lam v3_scriptInfo
                       [(lam v3_si_pair
                          [(lam v3_si_fields
                             [(lam v3_si_tail
                                [(lam v3_maybeDatum
                                   [(lam v3_md_pair
                                      [(lam v3_md_fields
                                         [(lam STAKING_DATUM
                                            (force
                                              [(force (builtin ifThenElse))
                                                [(lam cc_unwrapped_66
                                                   [(builtin equalsInteger)
                                                     cc_unwrapped_66
                                                     (con integer 0)])
                                                  [(builtin unIData)
                                                    [(force (builtin headList))
                                                      [(force
                                                         (force
                                                           (builtin sndPair)))
                                                        [(builtin unConstrData)
                                                          STAKING_REDEEMER]]]]]
                                                (delay
                                                  (force
                                                    [(force
                                                       (builtin ifThenElse))
                                                      [(lam x_1_int_5
                                                         [(lam y_2_int_6
                                                            [(builtin lessThanInteger)
                                                              x_1_int_5
                                                              y_2_int_6])
                                                           [(builtin unIData)
                                                             [(force
                                                                (builtin headList))
                                                               [(force
                                                                  (builtin tailList))
                                                                 [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                   [(builtin unConstrData)
                                                                    STAKING_DATUM]]]]]])
                                                        [(builtin unIData)
                                                          [(force
                                                             (builtin headList))
                                                            [(force
                                                               (force
                                                                 (builtin sndPair)))
                                                              [(builtin unConstrData)
                                                                STAKING_DATUM]]]]]
                                                      (delay (error))
                                                      (delay (con unit ()))]))
                                                (delay
                                                  (force
                                                    [(force
                                                       (builtin ifThenElse))
                                                      [(lam cc_unwrapped_61
                                                         [(builtin equalsInteger)
                                                           cc_unwrapped_61
                                                           (con integer 1)])
                                                        [(builtin unIData)
                                                          [(force
                                                             (builtin headList))
                                                            [(force
                                                               (force
                                                                 (builtin sndPair)))
                                                              [(builtin unConstrData)
                                                                STAKING_REDEEMER]]]]]
                                                      (delay
                                                        [(lam WS_UNLOCK_TIME
                                                           [(lam time_ctx_pair
                                                              [(lam time_ctx_fields
                                                                 [(lam tl_30
                                                                    [(lam tl_31
                                                                    [(lam tl_32
                                                                    [(lam tl_33
                                                                    [(lam tl_34
                                                                    [(lam tl_35
                                                                    [(lam tl_36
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
                                                                    [(lam time_valid_19
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    time_valid_19
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin lessThanInteger)
                                                                    WS_UNLOCK_TIME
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
                                                                    tl_36]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_35]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_34]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_33]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_32]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_31]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_30]])
                                                                   [(force
                                                                    (builtin tailList))
                                                                    time_ctx_fields]])
                                                                [(force
                                                                   (force
                                                                    (builtin sndPair)))
                                                                  time_ctx_pair]])
                                                             [(builtin unConstrData)
                                                               STAKING_CONTEXT]])
                                                          [(lam x_10_int_13
                                                             [(lam y_11_int_14
                                                                [(builtin addInteger)
                                                                  x_10_int_13
                                                                  y_11_int_14])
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
                                                                    STAKING_DATUM]]]]]]]])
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
                                                                    STAKING_DATUM]]]]]]]])
                                                      (delay
                                                        (force
                                                          [(force
                                                             (builtin ifThenElse))
                                                            [(lam cc_unwrapped_56
                                                               [(builtin equalsInteger)
                                                                 cc_unwrapped_56
                                                                 (con integer 2)])
                                                              [(builtin unIData)
                                                                [(force
                                                                   (builtin headList))
                                                                  [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    STAKING_REDEEMER]]]]]
                                                            (delay
                                                              (force
                                                                [(force
                                                                   (builtin ifThenElse))
                                                                  [(lam x_47_int_51
                                                                    [(builtin lessThanInteger)
                                                                    x_47_int_51
                                                                    (con integer 1)])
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
                                                                    STAKING_DATUM]]]]]]]]]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    (con unit ()))]))
                                                            (delay (error))]))]))]))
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