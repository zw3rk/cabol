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
                                               [(lam ignore_24 (con unit ()))
                                                 (force
                                                   [(builtin ifThenElse)
                                                     [(lam y_10
                                                        [(builtin equalsInteger)
                                                          [(builtin headList)
                                                            [(builtin tailList)
                                                              [(builtin sndPair)
                                                                [(builtin unConstrData)
                                                                  LOOP_DATUM]]]]
                                                          y_10])
                                                       [(lam x_13
                                                          [(lam result_15
                                                             result_15)
                                                            [(builtin divideInteger)
                                                              x_13
                                                              (con integer 2)]])
                                                         [(lam y_18
                                                            [(lam result_19
                                                               result_19)
                                                              [(builtin multiplyInteger)
                                                                [(builtin headList)
                                                                  [(builtin sndPair)
                                                                    [(builtin unConstrData)
                                                                    LOOP_DATUM]]]
                                                                y_18]])
                                                           [(lam result_23
                                                              result_23)
                                                             [(builtin addInteger)
                                                               [(builtin headList)
                                                                 [(builtin sndPair)
                                                                   [(builtin unConstrData)
                                                                    LOOP_DATUM]]]
                                                               (con integer 1)]]]]]
                                                     (delay (con unit ()))
                                                     (delay (error))])])
                                              [(lam f
                                                 [(lam x [f (lam v [x x v])])
                                                   (lam x [f (lam v [x x v])])])
                                                (lam self
                                                  (lam I
                                                    (force
                                                      [(builtin ifThenElse)
                                                        [(builtin lessThanInteger)
                                                          [(builtin headList)
                                                            [(builtin sndPair)
                                                              [(builtin unConstrData)
                                                                LOOP_DATUM]]]
                                                          I]
                                                        (delay (con unit ()))
                                                        (delay
                                                          [(lam body_result_8
                                                             [(lam I [self I])
                                                               [(builtin addInteger)
                                                                 I
                                                                 (con integer 1)]])
                                                            [(lam add_result_6
                                                               (con unit ()))
                                                              [(builtin addInteger)
                                                                [(builtin headList)
                                                                  [(builtin tailList)
                                                                    [(builtin sndPair)
                                                                    [(builtin unConstrData)
                                                                    LOOP_DATUM]]]]
                                                                I]]])])))]])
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