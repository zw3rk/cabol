(program 1.0.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam v3txInfo
           [(lam v3_ctx_tail1
              [(lam v3redeemer
                 [(lam v3_ctx_tail2
                    [(lam v3_scriptInfo
                       [(lam v3_si_pair
                          [(lam v3_si_fields
                             [(lam v3_si_tail
                                [(lam v3_maybeDatum
                                   [(lam v3_md_pair
                                      [(lam v3_md_fields
                                         [(lam CALCULATION_DATUM
                                            [(lam ignore_14 (con unit ()))
                                              (force
                                                [(force (builtin ifThenElse))
                                                  [(lam x_1
                                                     [(lam y_2_int_4
                                                        [(builtin equalsInteger)
                                                          x_1
                                                          y_2_int_4])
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
                                                                   CALCULATION_DATUM]]]]]]])
                                                    [(lam x_7_int_10
                                                       [(lam y_8_int_11
                                                          [(lam result_9
                                                             result_9)
                                                            [(builtin addInteger)
                                                              x_7_int_10
                                                              y_8_int_11]])
                                                         [(builtin unIData)
                                                           [(force
                                                              (builtin headList))
                                                             [(force
                                                                (builtin tailList))
                                                               [(force
                                                                  (force
                                                                    (builtin sndPair)))
                                                                 [(builtin unConstrData)
                                                                   CALCULATION_DATUM]]]]]])
                                                      [(builtin unIData)
                                                        [(force
                                                           (builtin headList))
                                                          [(force
                                                             (force
                                                               (builtin sndPair)))
                                                            [(builtin unConstrData)
                                                              CALCULATION_DATUM]]]]]]
                                                  (delay (con unit ()))
                                                  (delay (error))])])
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
