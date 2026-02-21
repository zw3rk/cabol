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
                                         [(lam TEST_DATUM
                                            [(lam ignore_19 (con unit ()))
                                              [(lam case_scrut2
                                                 (force
                                                   [(force
                                                      (builtin ifThenElse))
                                                     (con bool True)
                                                     (delay
                                                       [(lam ge_lo_3
                                                          [(lam le_hi_4
                                                             (force
                                                               [(force
                                                                  (builtin ifThenElse))
                                                                 ge_lo_3
                                                                 (delay
                                                                   (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    le_hi_4
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                 (delay
                                                                   (con unit ()))]))
                                                            [(builtin lessThanEqualsInteger)
                                                              [(force
                                                                 (builtin headList))
                                                                [(force
                                                                   (force
                                                                    (builtin sndPair)))
                                                                  [(builtin unConstrData)
                                                                    TEST_DATUM]]]
                                                              (con integer 49)]])
                                                         [(builtin lessThanEqualsInteger)
                                                           (con integer 0)
                                                           [(force
                                                              (builtin headList))
                                                             [(force
                                                                (force
                                                                  (builtin sndPair)))
                                                               [(builtin unConstrData)
                                                                 TEST_DATUM]]]]])
                                                     (delay
                                                       (force
                                                         [(force
                                                            (builtin ifThenElse))
                                                           (con bool True)
                                                           (delay
                                                             [(lam ge_lo_9
                                                                [(lam le_hi_10
                                                                   (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ge_lo_9
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    le_hi_10
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                  [(builtin lessThanEqualsInteger)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    TEST_DATUM]]]
                                                                    (con integer 79)]])
                                                               [(builtin lessThanEqualsInteger)
                                                                 (con integer 50)
                                                                 [(force
                                                                    (builtin headList))
                                                                   [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    TEST_DATUM]]]]])
                                                           (delay
                                                             (force
                                                               [(force
                                                                  (builtin ifThenElse))
                                                                 (con bool True)
                                                                 (delay
                                                                   [(lam ge_lo_15
                                                                    [(lam le_hi_16
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ge_lo_15
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    le_hi_16
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(builtin lessThanEqualsInteger)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    TEST_DATUM]]]
                                                                    (con integer 100)]])
                                                                    [(builtin lessThanEqualsInteger)
                                                                    (con integer 80)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    TEST_DATUM]]]]])
                                                                 (delay
                                                                   (con unit ()))]))]))]))
                                                [(force (builtin headList))
                                                  [(force
                                                     (force (builtin sndPair)))
                                                    [(builtin unConstrData)
                                                      TEST_DATUM]]]]])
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
