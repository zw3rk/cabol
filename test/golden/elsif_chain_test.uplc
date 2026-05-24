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
                                   [(lam D_DATUM
                                      (force
                                        [(force (builtin ifThenElse))
                                          [(lam x_1_int_5
                                             [(builtin equalsInteger)
                                               x_1_int_5
                                               (con integer 1)])
                                            [(builtin unIData)
                                              [(force (builtin headList))
                                                [(force
                                                   (force (builtin sndPair)))
                                                  [(builtin unConstrData)
                                                    D_DATUM]]]]]
                                          (delay (con unit ()))
                                          (delay
                                            (force
                                              [(force (builtin ifThenElse))
                                                [(lam x_7_int_11
                                                   [(builtin equalsInteger)
                                                     x_7_int_11
                                                     (con integer 2)])
                                                  [(builtin unIData)
                                                    [(force (builtin headList))
                                                      [(force
                                                         (force
                                                           (builtin sndPair)))
                                                        [(builtin unConstrData)
                                                          D_DATUM]]]]]
                                                (delay (con unit ()))
                                                (delay
                                                  (force
                                                    [(force
                                                       (builtin ifThenElse))
                                                      [(lam x_13_int_17
                                                         [(builtin equalsInteger)
                                                           x_13_int_17
                                                           (con integer 3)])
                                                        [(builtin unIData)
                                                          [(force
                                                             (builtin headList))
                                                            [(force
                                                               (force
                                                                 (builtin sndPair)))
                                                              [(builtin unConstrData)
                                                                D_DATUM]]]]]
                                                      (delay (con unit ()))
                                                      (delay (error))]))]))]))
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