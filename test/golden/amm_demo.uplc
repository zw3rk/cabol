(program 1.0.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam v3_ctx_tail1
           [(lam AMM_REDEEMER
              [(lam v3_ctx_tail2
                 [(lam v3_scriptInfo
                    [(lam v3_si_pair
                       [(lam v3_si_fields
                          [(lam v3_si_tail
                             [(lam v3_maybeDatum
                                [(lam v3_md_pair
                                   [(lam v3_md_fields
                                      [(lam AMM_DATUM
                                         [(lam WS_X_int_1
                                            [(lam WS_Y_int_3
                                               [(lam WS_DX_int_5
                                                  (force
                                                    [(force
                                                       (builtin ifThenElse))
                                                      [(lam gt_result_11
                                                         (force
                                                           [(force
                                                              (builtin ifThenElse))
                                                             gt_result_11
                                                             (delay
                                                               (con bool False))
                                                             (delay
                                                               (con bool True))]))
                                                        [(builtin lessThanInteger)
                                                          (con integer 0)
                                                          WS_DX_int_5]]
                                                      (delay (error))
                                                      (delay
                                                        [(lam WS_DX_FEE
                                                           (force
                                                             [(force
                                                                (builtin ifThenElse))
                                                               [(lam cc_unwrapped_72
                                                                  [(builtin equalsInteger)
                                                                    cc_unwrapped_72
                                                                    (con integer 0)])
                                                                 [(builtin unIData)
                                                                   [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    AMM_REDEEMER]]]]]
                                                               (delay
                                                                 [(lam WS_NUM
                                                                    [(lam WS_DEN
                                                                    [(lam WS_DY
                                                                    [(lam WS_X_NEW
                                                                    [(lam WS_Y_NEW
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_75_int_78
                                                                    [(builtin lessThanInteger)
                                                                    WS_DY
                                                                    y_75_int_78])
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
                                                                    AMM_REDEEMER]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_K_OLD
                                                                    [(lam WS_K_NEW
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin lessThanInteger)
                                                                    WS_K_NEW
                                                                    WS_K_OLD]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_92_int_96
                                                                    [(lam eq_result_97
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_97
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    x_92_int_96
                                                                    WS_X_NEW]])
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
                                                                    AMM_REDEEMER]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_99_int_103
                                                                    [(lam eq_result_104
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_104
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    x_99_int_103
                                                                    WS_Y_NEW]])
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
                                                                    AMM_REDEEMER]]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))]))]))
                                                                    [(builtin multiplyInteger)
                                                                    WS_X_NEW
                                                                    WS_Y_NEW]])
                                                                    [(builtin multiplyInteger)
                                                                    WS_X_int_1
                                                                    WS_Y_int_3]])]))
                                                                    [(builtin subtractInteger)
                                                                    WS_Y_int_3
                                                                    WS_DY]])
                                                                    [(builtin addInteger)
                                                                    WS_X_int_1
                                                                    WS_DX_int_5]])
                                                                    [(builtin divideInteger)
                                                                    WS_NUM
                                                                    WS_DEN]])
                                                                    [(lam x_50
                                                                    [(builtin addInteger)
                                                                    x_50
                                                                    WS_DX_FEE])
                                                                    [(builtin multiplyInteger)
                                                                    WS_X_int_1
                                                                    (con integer 1000)]]])
                                                                   [(builtin multiplyInteger)
                                                                    WS_Y_int_3
                                                                    WS_DX_FEE]])
                                                               (delay
                                                                 (force
                                                                   [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam cc_unwrapped_43
                                                                    [(builtin equalsInteger)
                                                                    cc_unwrapped_43
                                                                    (con integer 1)])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    AMM_REDEEMER]]]]]
                                                                    (delay
                                                                    [(lam WS_NUM
                                                                    [(lam WS_DEN
                                                                    [(lam WS_DY
                                                                    [(lam WS_Y_NEW
                                                                    [(lam WS_X_NEW
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_75_int_78
                                                                    [(builtin lessThanInteger)
                                                                    WS_DY
                                                                    y_75_int_78])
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
                                                                    AMM_REDEEMER]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_K_OLD
                                                                    [(lam WS_K_NEW
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin lessThanInteger)
                                                                    WS_K_NEW
                                                                    WS_K_OLD]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_92_int_96
                                                                    [(lam eq_result_97
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_97
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    x_92_int_96
                                                                    WS_X_NEW]])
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
                                                                    AMM_REDEEMER]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_99_int_103
                                                                    [(lam eq_result_104
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_104
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    x_99_int_103
                                                                    WS_Y_NEW]])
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
                                                                    AMM_REDEEMER]]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))]))]))
                                                                    [(builtin multiplyInteger)
                                                                    WS_X_NEW
                                                                    WS_Y_NEW]])
                                                                    [(builtin multiplyInteger)
                                                                    WS_X_int_1
                                                                    WS_Y_int_3]])]))
                                                                    [(builtin subtractInteger)
                                                                    WS_X_int_1
                                                                    WS_DY]])
                                                                    [(builtin addInteger)
                                                                    WS_Y_int_3
                                                                    WS_DX_int_5]])
                                                                    [(builtin divideInteger)
                                                                    WS_NUM
                                                                    WS_DEN]])
                                                                    [(lam x_21
                                                                    [(builtin addInteger)
                                                                    x_21
                                                                    WS_DX_FEE])
                                                                    [(builtin multiplyInteger)
                                                                    WS_Y_int_3
                                                                    (con integer 1000)]]])
                                                                    [(builtin multiplyInteger)
                                                                    WS_X_int_1
                                                                    WS_DX_FEE]])
                                                                    (delay
                                                                    (error))]))]))
                                                          [(builtin multiplyInteger)
                                                            WS_DX_int_5
                                                            (con integer 997)]])]))
                                                 [(builtin unIData)
                                                   [(force (builtin headList))
                                                     [(force
                                                        (builtin tailList))
                                                       [(force
                                                          (force
                                                            (builtin sndPair)))
                                                         [(builtin unConstrData)
                                                           AMM_REDEEMER]]]]]])
                                              [(builtin unIData)
                                                [(force (builtin headList))
                                                  [(force (builtin tailList))
                                                    [(force
                                                       (force
                                                         (builtin sndPair)))
                                                      [(builtin unConstrData)
                                                        AMM_DATUM]]]]]])
                                           [(builtin unIData)
                                             [(force (builtin headList))
                                               [(force
                                                  (force (builtin sndPair)))
                                                 [(builtin unConstrData)
                                                   AMM_DATUM]]]]])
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
       [(force (force (builtin sndPair))) v3_ctx_pair]])
    [(builtin unConstrData) ctx]]))