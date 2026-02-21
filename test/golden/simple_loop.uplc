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
                                         [(lam LOOP_DATUM
                                            [(lam loop_1
                                               [(lam ignore_32 (con unit ()))
                                                 (force
                                                   [(force
                                                      (builtin ifThenElse))
                                                     [(lam y_12
                                                        [(lam x_11_int_14
                                                           [(builtin equalsInteger)
                                                             x_11_int_14
                                                             y_12])
                                                          [(builtin unIData)
                                                            [(force
                                                               (builtin headList))
                                                              [(force
                                                                 (builtin tailList))
                                                                [(force
                                                                   (force
                                                                    (builtin sndPair)))
                                                                  [(builtin unConstrData)
                                                                    LOOP_DATUM]]]]]])
                                                       [(lam x_17
                                                          [(lam result_19
                                                             result_19)
                                                            [(builtin divideInteger)
                                                              x_17
                                                              (con integer 2)]])
                                                         [(lam y_22
                                                            [(lam x_21_int_24
                                                               [(lam result_23
                                                                  result_23)
                                                                 [(builtin multiplyInteger)
                                                                   x_21_int_24
                                                                   y_22]])
                                                              [(builtin unIData)
                                                                [(force
                                                                   (builtin headList))
                                                                  [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    LOOP_DATUM]]]]])
                                                           [(lam x_27_int_30
                                                              [(lam result_29
                                                                 result_29)
                                                                [(builtin addInteger)
                                                                  x_27_int_30
                                                                  (con integer 1)]])
                                                             [(builtin unIData)
                                                               [(force
                                                                  (builtin headList))
                                                                 [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                   [(builtin unConstrData)
                                                                    LOOP_DATUM]]]]]]]]
                                                     (delay (con unit ()))
                                                     (delay (error))])])
                                              [(lam f
                                                 [(lam x [f (lam v [x x v])])
                                                   (lam x [f (lam v [x x v])])])
                                                (lam self
                                                  (lam I_v
                                                    (force
                                                      [(force
                                                         (builtin ifThenElse))
                                                        [(lam y_3_int_5
                                                           [(builtin lessThanInteger)
                                                             y_3_int_5
                                                             I_v])
                                                          [(builtin unIData)
                                                            [(force
                                                               (builtin headList))
                                                              [(force
                                                                 (force
                                                                   (builtin sndPair)))
                                                                [(builtin unConstrData)
                                                                  LOOP_DATUM]]]]]
                                                        (delay (con unit ()))
                                                        (delay
                                                          [(lam body_result_10
                                                             [(lam I_v
                                                                [self I_v])
                                                               [(builtin addInteger)
                                                                 I_v
                                                                 (con integer 1)]])
                                                            [(lam add_result_8
                                                               (con unit ()))
                                                              [(builtin addInteger)
                                                                [(force
                                                                   (builtin headList))
                                                                  [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    LOOP_DATUM]]]]
                                                                I_v]]])])))]])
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
