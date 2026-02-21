(program 1.0.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam CALCULATION_CONTEXT
           [(lam v3_ctx_tail1
              [(lam CALCULATION_REDEEMER
                 [(lam v3_ctx_tail2
                    [(lam v3_scriptInfo
                       [(lam v3_si_pair
                          [(lam v3_si_fields
                             [(lam v3_si_tail
                                [(lam v3_maybeDatum
                                   [(lam v3_md_pair
                                      [(lam v3_md_fields
                                         [(lam CALCULATION_DATUM
                                            [(lam TOTAL_PRICE
                                               [(lam ignore_16 (con unit ()))
                                                 (force
                                                   [(force
                                                      (builtin ifThenElse))
                                                     [(builtin lessThanInteger)
                                                       [(force
                                                          (builtin headList))
                                                         [(force
                                                            (force
                                                              (builtin sndPair)))
                                                           [(builtin unConstrData)
                                                             CALCULATION_REDEEMER]]]
                                                       TOTAL_PRICE]
                                                     (delay (error))
                                                     (delay (con unit ()))])])
                                              [(lam y_3
                                                 [(builtin addInteger)
                                                   [(force (builtin headList))
                                                     [(force
                                                        (force
                                                          (builtin sndPair)))
                                                       [(builtin unConstrData)
                                                         CALCULATION_DATUM]]]
                                                   y_3])
                                                [(lam x_6
                                                   [(builtin divideInteger)
                                                     x_6
                                                     (con integer 100)])
                                                  [(builtin multiplyInteger)
                                                    [(force (builtin headList))
                                                      [(force
                                                         (force
                                                           (builtin sndPair)))
                                                        [(builtin unConstrData)
                                                          CALCULATION_DATUM]]]
                                                    [(force (builtin headList))
                                                      [(force
                                                         (builtin tailList))
                                                        [(force
                                                           (force
                                                             (builtin sndPair)))
                                                          [(builtin unConstrData)
                                                            CALCULATION_DATUM]]]]]]]])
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