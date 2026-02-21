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
                                   [(lam CONTRACT_DATUM
                                      [(lam ignore_57 (con unit ()))
                                        (force
                                          [(force (builtin ifThenElse))
                                            [(lam x_43_int_46
                                               [(lam y_44_int_47
                                                  [(builtin lessThanInteger)
                                                    y_44_int_47
                                                    x_43_int_46])
                                                 [(builtin unIData)
                                                   [(force (builtin headList))
                                                     [(force
                                                        (builtin tailList))
                                                       [(force
                                                          (force
                                                            (builtin sndPair)))
                                                         [(builtin unConstrData)
                                                           CONTRACT_DATUM]]]]]])
                                              [(builtin unIData)
                                                [(force (builtin headList))
                                                  [(force
                                                     (force (builtin sndPair)))
                                                    [(builtin unConstrData)
                                                      CONTRACT_DATUM]]]]]
                                            (delay
                                              (force
                                                [(force (builtin ifThenElse))
                                                  [(lam x_50_int_53
                                                     [(lam y_51_int_54
                                                        [(builtin lessThanInteger)
                                                          y_51_int_54
                                                          x_50_int_53])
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
                                                                   CONTRACT_DATUM]]]]]]])
                                                    [(builtin unIData)
                                                      [(force
                                                         (builtin headList))
                                                        [(force
                                                           (builtin tailList))
                                                          [(force
                                                             (force
                                                               (builtin sndPair)))
                                                            [(builtin unConstrData)
                                                              CONTRACT_DATUM]]]]]]
                                                  (delay (error))
                                                  (delay (con unit ()))]))
                                            (delay (con unit ()))])])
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
