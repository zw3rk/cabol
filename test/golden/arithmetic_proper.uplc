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
                                               [(lam ignore_24 (con unit ()))
                                                 (force
                                                   [(force
                                                      (builtin ifThenElse))
                                                     [(lam x_19_int_22
                                                        [(builtin lessThanInteger)
                                                          x_19_int_22
                                                          TOTAL_PRICE])
                                                       [(builtin unIData)
                                                         [(force
                                                            (builtin headList))
                                                           [(force
                                                              (force
                                                                (builtin sndPair)))
                                                             [(builtin unConstrData)
                                                               CALCULATION_REDEEMER]]]]]
                                                     (delay (error))
                                                     (delay (con unit ()))])])
                                              [(lam y_3
                                                 [(lam x_2_int_5
                                                    [(builtin addInteger)
                                                      x_2_int_5
                                                      y_3])
                                                   [(builtin unIData)
                                                     [(force
                                                        (builtin headList))
                                                       [(force
                                                          (force
                                                            (builtin sndPair)))
                                                         [(builtin unConstrData)
                                                           CALCULATION_DATUM]]]]])
                                                [(lam x_8
                                                   [(builtin divideInteger)
                                                     x_8
                                                     (con integer 100)])
                                                  [(lam x_12_int_15
                                                     [(lam y_13_int_16
                                                        [(builtin multiplyInteger)
                                                          x_12_int_15
                                                          y_13_int_16])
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
