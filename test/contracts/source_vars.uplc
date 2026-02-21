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
                                            [(lam ignore_7
                                               [(lam ignore_6 (con unit ()))
                                                 (force
                                                   [(force
                                                      (builtin ifThenElse))
                                                     [(builtin lessThanInteger)
                                                       (con integer 1000)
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
                                                                 CONTRACT_DATUM]]]]]]
                                                     (delay (error))
                                                     (delay (con unit ()))])])
                                              [(lam add_result_2 (con unit ()))
                                                [(builtin addInteger)
                                                  [(force (builtin headList))
                                                    [(force (builtin tailList))
                                                      [(force
                                                         (builtin tailList))
                                                        [(force
                                                           (force
                                                             (builtin sndPair)))
                                                          [(builtin unConstrData)
                                                            CONTRACT_DATUM]]]]]
                                                  (con integer 100)]]])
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