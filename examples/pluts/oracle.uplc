(program 1.0.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam SCRIPT_CONTEXT
           [(lam v3_ctx_tail1
              [(lam ORACLE_REDEEMER
                 [(lam v3_ctx_tail2
                    [(lam v3_scriptInfo
                       [(lam v3_si_pair
                          [(lam v3_si_fields
                             [(lam v3_si_tail
                                [(lam v3_maybeDatum
                                   [(lam v3_md_pair
                                      [(lam v3_md_fields
                                         [(lam ORACLE_DATUM
                                            (force
                                              [(force (builtin ifThenElse))
                                                [(lam cc_unwrapped_68
                                                   [(builtin equalsInteger)
                                                     cc_unwrapped_68
                                                     (con integer 0)])
                                                  [(builtin unIData)
                                                    [(force (builtin headList))
                                                      [(force
                                                         (force
                                                           (builtin sndPair)))
                                                        [(builtin unConstrData)
                                                          ORACLE_REDEEMER]]]]]
                                                (delay
                                                  [(lam ignore_64
                                                     (force
                                                       [(force
                                                          (builtin ifThenElse))
                                                         [(lam x_39_int_43
                                                            [(lam y_40_int_44
                                                               [(lam gt_result_45
                                                                  (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_45
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                 [(builtin lessThanInteger)
                                                                   y_40_int_44
                                                                   x_39_int_43]])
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
                                                                    ORACLE_DATUM]]]]]]])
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
                                                                    ORACLE_REDEEMER]]]]]]]
                                                         (delay (error))
                                                         (delay
                                                           (force
                                                             [(force
                                                                (builtin ifThenElse))
                                                               [(lam x_48_int_52
                                                                  [(lam y_49_int_53
                                                                    [(builtin lessThanInteger)
                                                                    x_48_int_52
                                                                    y_49_int_53])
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
                                                                    ORACLE_DATUM]]]]]]]])
                                                                 [(builtin unIData)
                                                                   [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    ORACLE_REDEEMER]]]]]]
                                                               (delay (error))
                                                               (delay
                                                                 (force
                                                                   [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_56_int_60
                                                                    [(lam y_57_int_61
                                                                    [(builtin lessThanInteger)
                                                                    y_57_int_61
                                                                    x_56_int_60])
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
                                                                    ORACLE_DATUM]]]]]]]]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    ORACLE_REDEEMER]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))]))]))
                                                    [(lam pair_36
                                                       [(lam txfields_18
                                                          [(lam tl_19
                                                             [(lam tl_20
                                                                [(lam tl_21
                                                                   [(lam tl_22
                                                                    [(lam tl_23
                                                                    [(lam tl_24
                                                                    [(lam tl_25
                                                                    [(lam tl_26
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_8
                                                                    [check_sig_8
                                                                    sig_list
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    ORACLE_DATUM]]]])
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
                                                                    (lam sigs_6
                                                                    (lam pkh_7
                                                                    [(lam empty_10
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_10
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_12
                                                                    [(lam match_14
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_14
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_16
                                                                    [self
                                                                    rest_16
                                                                    pkh_7])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_6]])]))
                                                                    [(builtin equalsData)
                                                                    sig_12
                                                                    pkh_7]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_6]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_6]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_26]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_25]])
                                                                    [(force
                                                                    (builtin tailList))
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
                                                              txfields_18]])
                                                         [(force
                                                            (force
                                                              (builtin sndPair)))
                                                           pair_36]])
                                                      [(builtin unConstrData)
                                                        SCRIPT_CONTEXT]]])
                                                (delay
                                                  (force
                                                    [(force
                                                       (builtin ifThenElse))
                                                      [(lam cc_unwrapped_4
                                                         [(builtin equalsInteger)
                                                           cc_unwrapped_4
                                                           (con integer 1)])
                                                        [(builtin unIData)
                                                          [(force
                                                             (builtin headList))
                                                            [(force
                                                               (force
                                                                 (builtin sndPair)))
                                                              [(builtin unConstrData)
                                                                ORACLE_REDEEMER]]]]]
                                                      (delay (con unit ()))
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