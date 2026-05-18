(program 1.0.0 (lam ctx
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
                          (force [(force (builtin ifThenElse)) [(lam y_13
                              [(lam x_12_int_16
                                [(builtin equalsInteger) x_12_int_16 y_13])
                                [(builtin unIData) [(force (builtin headList)) [(force (builtin tailList)) [(force (force (builtin sndPair))) [(builtin unConstrData) LOOP_DATUM]]]]]])
                              [(lam x_19
                                [(builtin divideInteger) x_19 (con integer 2)])
                                [(lam y_24
                                  [(lam x_23_int_26
                                    [(builtin multiplyInteger) x_23_int_26 y_24])
                                    [(builtin unIData) [(force (builtin headList)) [(force (force (builtin sndPair))) [(builtin unConstrData) LOOP_DATUM]]]]])
                                  [(lam x_29_int_32
                                    [(builtin addInteger) x_29_int_32 (con integer 1)])
                                    [(builtin unIData) [(force (builtin headList)) [(force (force (builtin sndPair))) [(builtin unConstrData) LOOP_DATUM]]]]]]]] (delay (con unit ())) (delay (error))]))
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