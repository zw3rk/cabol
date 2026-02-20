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
                                         [(lam ARRAY_DATUM
                                            [(lam ignore_6 (con unit ()))
                                              (force
                                                [(builtin ifThenElse)
                                                  [(lam x_1
                                                     [(builtin equalsInteger)
                                                       x_1
                                                       [(builtin headList)
                                                         [(builtin tailList)
                                                           [(builtin tailList)
                                                             [(builtin sndPair)
                                                               [(builtin unConstrData)
                                                                 ARRAY_DATUM]]]]]])
                                                    [(lam elem_5 elem_5)
                                                      [(builtin headList)
                                                        [(builtin headList)
                                                          [(builtin sndPair)
                                                            [(builtin unConstrData)
                                                              ARRAY_DATUM]]]]]]
                                                  (delay (con unit ()))
                                                  (delay (error))])])
                                           [(builtin headList) v3_md_fields]])
                                        [(builtin sndPair) v3_md_pair]])
                                     [(builtin unConstrData) v3_maybeDatum]])
                                  [(builtin headList) v3_si_tail]])
                               [(builtin tailList) v3_si_fields]])
                            [(builtin sndPair) v3_si_pair]])
                         [(builtin unConstrData) v3_scriptInfo]])
                      [(builtin headList) v3_ctx_tail2]])
                   [(builtin tailList) v3_ctx_tail1]])
                [(builtin headList) v3_ctx_tail1]])
             [(builtin tailList) v3_ctx_fields]])
          [(builtin headList) v3_ctx_fields]])
       [(builtin sndPair) v3_ctx_pair]])
    [(builtin unConstrData) ctx]]))