(program 1.1.0 (lam ctx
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
                        [(lam TEST_DATUM
                          [(lam loop_1
                            [loop_1 (con integer 0) (con integer 0)])
                            [(lam f
                              [(lam x
                                [f (lam v
                                    [x x v])])
                                (lam x
                                  [f (lam v
                                      [x x v])])])
                              (lam self
                                (lam COUNTER
                                  (lam TOTAL
                                    (force [(force (builtin ifThenElse)) [(lam y_3_int_6
                                        [(builtin lessThanInteger) y_3_int_6 COUNTER])
                                        [(builtin unIData) [(force (builtin headList)) [(force (force (builtin sndPair))) [(builtin unConstrData) TEST_DATUM]]]]] (delay (con unit ())) (delay [(lam add_result_9
                                        [(lam add_result_11
                                          [self add_result_9 add_result_11])
                                          [(builtin addInteger) TOTAL add_result_9]])
                                        [(builtin addInteger) COUNTER (con integer 1)]])]))))]])
                          [(force (builtin headList)) v3_md_fields]])
                        [(force (force (builtin sndPair))) v3_md_pair]])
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