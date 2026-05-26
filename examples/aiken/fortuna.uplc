(program 1.0.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam v3_ctx_tail1
           [(lam FORTUNA_REDEEMER
              [(lam v3_ctx_tail2
                 [(lam v3_scriptInfo
                    [(lam v3_si_pair
                       [(lam v3_si_fields
                          [(lam v3_si_tail
                             [(lam v3_maybeDatum
                                [(lam v3_md_pair
                                   [(lam v3_md_fields
                                      [(lam FORTUNA_DATUM
                                         (force
                                           [(force (builtin ifThenElse))
                                             [(lam x_1_bs_5
                                                [(lam y_2_bs_6
                                                   [(builtin equalsByteString)
                                                     x_1_bs_5
                                                     y_2_bs_6])
                                                  [(builtin unBData)
                                                    [(force (builtin headList))
                                                      [(force
                                                         (builtin tailList))
                                                        [(force
                                                           (force
                                                             (builtin sndPair)))
                                                          [(builtin unConstrData)
                                                            FORTUNA_DATUM]]]]]])
                                               [(builtin unBData)
                                                 [(force (builtin headList))
                                                   [(force
                                                      (force (builtin sndPair)))
                                                     [(builtin unConstrData)
                                                       FORTUNA_REDEEMER]]]]]
                                             (delay (error))
                                             (delay
                                               [(lam carg_uw_9
                                                  [(lam sha256_result_11
                                                     (force
                                                       [(force
                                                          (builtin ifThenElse))
                                                         [(lam y_14_bs_17
                                                            [(lam eq_result_18
                                                               (force
                                                                 [(force
                                                                    (builtin ifThenElse))
                                                                   eq_result_18
                                                                   (delay
                                                                    (con bool False))
                                                                   (delay
                                                                    (con bool True))]))
                                                              [(builtin equalsByteString)
                                                                sha256_result_11
                                                                y_14_bs_17]])
                                                           [(builtin unBData)
                                                             [(force
                                                                (builtin headList))
                                                               [(force
                                                                  (builtin tailList))
                                                                 [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                   [(builtin unConstrData)
                                                                    FORTUNA_REDEEMER]]]]]]
                                                         (delay (error))
                                                         (delay (con unit ()))]))
                                                    [(builtin sha2_256)
                                                      carg_uw_9]])
                                                 [(builtin unBData)
                                                   [(force (builtin headList))
                                                     [(force
                                                        (force
                                                          (builtin sndPair)))
                                                       [(builtin unConstrData)
                                                         FORTUNA_REDEEMER]]]]])]))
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