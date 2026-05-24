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
                                      [(lam WS_A
                                         (force
                                           [(force (builtin ifThenElse))
                                             [(lam y_6_int_9
                                                [(lam eq_result_10
                                                   (force
                                                     [(force
                                                        (builtin ifThenElse))
                                                       eq_result_10
                                                       (delay (con bool False))
                                                       (delay (con bool True))]))
                                                  [(builtin equalsInteger)
                                                    WS_A
                                                    y_6_int_9]])
                                               [(builtin unIData)
                                                 [(force (builtin headList))
                                                   [(force
                                                      (force (builtin sndPair)))
                                                     [(builtin unConstrData)
                                                       D_DATUM]]]]]
                                             (delay (error))
                                             (delay
                                               (force
                                                 [(force (builtin ifThenElse))
                                                   [(lam y_13_int_16
                                                      [(lam eq_result_17
                                                         (force
                                                           [(force
                                                              (builtin ifThenElse))
                                                             eq_result_17
                                                             (delay
                                                               (con bool False))
                                                             (delay
                                                               (con bool True))]))
                                                        [(builtin equalsInteger)
                                                          WS_A
                                                          y_13_int_16]])
                                                     [(builtin unIData)
                                                       [(force
                                                          (builtin headList))
                                                         [(force
                                                            (force
                                                              (builtin sndPair)))
                                                           [(builtin unConstrData)
                                                             D_DATUM]]]]]
                                                   (delay (error))
                                                   (delay
                                                     (force
                                                       [(force
                                                          (builtin ifThenElse))
                                                         [(lam y_20_int_23
                                                            [(lam eq_result_24
                                                               (force
                                                                 [(force
                                                                    (builtin ifThenElse))
                                                                   eq_result_24
                                                                   (delay
                                                                    (con bool False))
                                                                   (delay
                                                                    (con bool True))]))
                                                              [(builtin equalsInteger)
                                                                WS_A
                                                                y_20_int_23]])
                                                           [(builtin unIData)
                                                             [(force
                                                                (builtin headList))
                                                               [(force
                                                                  (force
                                                                    (builtin sndPair)))
                                                                 [(builtin unConstrData)
                                                                   D_DATUM]]]]]
                                                         (delay (error))
                                                         (delay (con unit ()))]))]))]))
                                        [(builtin multiplyInteger)
                                          (con integer 6)
                                          (con integer 7)]])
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