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
                                               [(lam loop_9 (con unit ()))
                                                 [(lam f
                                                    [(lam x
                                                       [f (lam v [x x v])])
                                                      (lam x
                                                        [f (lam v [x x v])])])
                                                   (lam self
                                                     (lam I
                                                       (force
                                                         [(builtin ifThenElse)
                                                           [(builtin lessThanInteger)
                                                             (con integer 3)
                                                             I_v]
                                                           (delay
                                                             (con unit ()))
                                                           (delay
                                                             [(lam body_result_22
                                                                [(lam I_v
                                                                   [self I_v])
                                                                  [(builtin addInteger)
                                                                    I_v
                                                                    (con integer 1)]])
                                                               [(lam loop_13
                                                                  [loop_13
                                                                    (con integer 1)])
                                                                 [(lam f
                                                                    [(lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])
                                                                    (lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])])
                                                                   (lam self
                                                                    (lam J
                                                                    (force
                                                                    [(builtin ifThenElse)
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 3)
                                                                    J]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam body_result_20
                                                                    [(lam J
                                                                    [self J])
                                                                    [(builtin addInteger)
                                                                    J
                                                                    (con integer 1)]])
                                                                    [(lam add_result_18
                                                                    (con unit ()))
                                                                    [(builtin addInteger)
                                                                    [(builtin headList)
                                                                    [(builtin tailList)
                                                                    [(builtin sndPair)
                                                                    [(builtin unConstrData)
                                                                    LOOP_DATUM]]]]
                                                                    J]]])])))]]])])))]])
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
                                                          I_v]
                                                        (delay (con unit ()))
                                                        (delay
                                                          [(lam body_result_8
                                                             [(lam I_v
                                                                [self I_v])
                                                               [(builtin addInteger)
                                                                 I_v
                                                                 (con integer 1)]])
                                                            [(lam add_result_6
                                                               (con unit ()))
                                                              [(builtin addInteger)
                                                                [(builtin headList)
                                                                  [(builtin tailList)
                                                                    [(builtin sndPair)
                                                                    [(builtin unConstrData)
                                                                    LOOP_DATUM]]]]
                                                                I_v]]])])))]])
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