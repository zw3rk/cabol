(program 1.0.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam v3_ctx_tail1
           [(lam v3_ctx_tail2
              [(lam v3_scriptInfo
                 [(lam v3_si_pair
                    [(lam v3_si_fields
                       [(lam v3_si_tail
                          [(lam v3_maybeDatum
                             [(lam v3_md_pair
                                [(lam v3_md_fields
                                   [(lam LOOP_DATUM
                                      [(lam ignore_31 (con unit ()))
                                        (force
                                          [(force (builtin ifThenElse))
                                            [(lam y_11
                                               [(lam x_10_int_13
                                                  [(builtin equalsInteger)
                                                    x_10_int_13
                                                    y_11])
                                                 [(builtin unIData)
                                                   [(force (builtin headList))
                                                     [(force
                                                        (builtin tailList))
                                                       [(force
                                                          (force
                                                            (builtin sndPair)))
                                                         [(builtin unConstrData)
                                                           LOOP_DATUM]]]]]])
                                              [(lam x_16
                                                 [(lam result_18 result_18)
                                                   [(builtin divideInteger)
                                                     x_16
                                                     (con integer 2)]])
                                                [(lam y_21
                                                   [(lam x_20_int_23
                                                      [(lam result_22
                                                         result_22)
                                                        [(builtin multiplyInteger)
                                                          x_20_int_23
                                                          y_21]])
                                                     [(builtin unIData)
                                                       [(force
                                                          (builtin headList))
                                                         [(force
                                                            (force
                                                              (builtin sndPair)))
                                                           [(builtin unConstrData)
                                                             LOOP_DATUM]]]]])
                                                  [(lam x_26_int_29
                                                     [(lam result_28 result_28)
                                                       [(builtin addInteger)
                                                         x_26_int_29
                                                         (con integer 1)]])
                                                    [(builtin unIData)
                                                      [(force
                                                         (builtin headList))
                                                        [(force
                                                           (force
                                                             (builtin sndPair)))
                                                          [(builtin unConstrData)
                                                            LOOP_DATUM]]]]]]]]
                                            (delay (con unit ()))
                                            (delay (error))])])
                                     [(force (builtin headList)) v3_md_fields]])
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
       [(force (force (builtin sndPair))) v3_ctx_pair]])
    [(builtin unConstrData) ctx]]))