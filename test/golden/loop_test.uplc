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
                                               [(lam loop_11 (con unit ()))
                                                 [(lam f
                                                    [(lam x
                                                       [f (lam v [x x v])])
                                                      (lam x
                                                        [f (lam v [x x v])])])
                                                   (lam self
                                                     (lam I_v
                                                       (force
                                                         [(force
                                                            (builtin ifThenElse))
                                                           [(builtin lessThanInteger)
                                                             (con integer 3)
                                                             I_v]
                                                           (delay
                                                             (con unit ()))
                                                           (delay
                                                             [(lam body_result_24
                                                                [(lam I_v
                                                                   [self I_v])
                                                                  [(builtin addInteger)
                                                                    I_v
                                                                    (con integer 1)]])
                                                               [(lam loop_15
                                                                  [loop_15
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
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 3)
                                                                    J]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam body_result_22
                                                                    [(lam J
                                                                    [self J])
                                                                    [(builtin addInteger)
                                                                    J
                                                                    (con integer 1)]])
                                                                    [(lam add_result_20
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
                                                                    J]]])])))]]])])))]])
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
