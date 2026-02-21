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
                                         [(lam CONTRACT_DATUM
                                            [(lam X
                                               [(lam ignore_31 (con unit ()))
                                                 (force
                                                   [(force
                                                      (builtin ifThenElse))
                                                     [(lam x_7_int_10
                                                        [(builtin lessThanInteger)
                                                          (con integer 10)
                                                          x_7_int_10])
                                                       [(builtin unIData)
                                                         [(force
                                                            (builtin headList))
                                                           [(force
                                                              (force
                                                                (builtin sndPair)))
                                                             [(builtin unConstrData)
                                                               CONTRACT_DATUM]]]]]
                                                     (delay
                                                       [(lam X
                                                          (force
                                                            [(force
                                                               (builtin ifThenElse))
                                                              [(lam x_20_int_23
                                                                 [(builtin lessThanInteger)
                                                                   (con integer 20)
                                                                   x_20_int_23])
                                                                [(builtin unIData)
                                                                  [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    CONTRACT_DATUM]]]]]
                                                              (delay
                                                                [(lam X
                                                                   (error))
                                                                  [(lam x_26_int_29
                                                                    [(lam result_28
                                                                    result_28)
                                                                    [(builtin multiplyInteger)
                                                                    x_26_int_29
                                                                    (con integer 2)]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    CONTRACT_DATUM]]]]]])
                                                              (delay
                                                                (con unit ()))]))
                                                         [(lam x_13_int_16
                                                            [(lam y_14_int_17
                                                               [(lam result_15
                                                                  result_15)
                                                                 [(builtin addInteger)
                                                                   x_13_int_16
                                                                   y_14_int_17]])
                                                              [(builtin unIData)
                                                                [(force
                                                                   (builtin headList))
                                                                  [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    CONTRACT_DATUM]]]]]])
                                                           [(builtin unIData)
                                                             [(force
                                                                (builtin headList))
                                                               [(force
                                                                  (force
                                                                    (builtin sndPair)))
                                                                 [(builtin unConstrData)
                                                                   CONTRACT_DATUM]]]]]])
                                                     (delay (con unit ()))])])
                                              [(lam x_2_int_5
                                                 [(builtin addInteger)
                                                   x_2_int_5
                                                   (con integer 1)])
                                                [(builtin unIData)
                                                  [(force (builtin headList))
                                                    [(force
                                                       (force
                                                         (builtin sndPair)))
                                                      [(builtin unConstrData)
                                                        CONTRACT_DATUM]]]]]])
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
