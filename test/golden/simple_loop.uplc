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
                                   [(lam LOOP_DATUM
                                      [(lam loop_1
                                         [loop_1
                                           (con integer 1)
                                           [(builtin unIData)
                                             [(force (builtin headList))
                                               [(force (builtin tailList))
                                                 [(force
                                                    (force (builtin sndPair)))
                                                   [(builtin unConstrData)
                                                     LOOP_DATUM]]]]]])
                                        [(lam f
                                           [(lam x [f (lam v [x x v])])
                                             (lam x [f (lam v [x x v])])])
                                          (lam self
                                            (lam I_v
                                              (lam SUM
                                                (force
                                                  [(force (builtin ifThenElse))
                                                    [(lam y_25_int_28
                                                       [(builtin lessThanInteger)
                                                         y_25_int_28
                                                         I_v])
                                                      [(builtin unIData)
                                                        [(force
                                                           (builtin headList))
                                                          [(force
                                                             (force
                                                               (builtin sndPair)))
                                                            [(builtin unConstrData)
                                                              LOOP_DATUM]]]]]
                                                    (delay
                                                      (force
                                                        [(force
                                                           (builtin ifThenElse))
                                                          [(lam y_3
                                                             [(builtin equalsInteger)
                                                               SUM
                                                               y_3])
                                                            [(lam x_7
                                                               [(builtin divideInteger)
                                                                 x_7
                                                                 (con integer 2)])
                                                              [(lam y_12
                                                                 [(lam x_11_int_14
                                                                    [(builtin multiplyInteger)
                                                                    x_11_int_14
                                                                    y_12])
                                                                   [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    LOOP_DATUM]]]]])
                                                                [(lam x_17_int_20
                                                                   [(builtin addInteger)
                                                                    x_17_int_20
                                                                    (con integer 1)])
                                                                  [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    LOOP_DATUM]]]]]]]]
                                                          (delay (con unit ()))
                                                          (delay (error))]))
                                                    (delay
                                                      [(lam add_result_31
                                                         [(lam I_v
                                                            [self
                                                              I_v
                                                              add_result_31])
                                                           [(builtin addInteger)
                                                             I_v
                                                             (con integer 1)]])
                                                        [(builtin addInteger)
                                                          SUM
                                                          I_v]])]))))]])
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