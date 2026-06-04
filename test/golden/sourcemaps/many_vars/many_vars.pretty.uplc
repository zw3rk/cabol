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
                        [(lam CONTRACT_DATUM
                          (force [(force (builtin ifThenElse)) [(lam x_43_int_47
                              [(lam y_44_int_48
                                [(builtin lessThanInteger) y_44_int_48 x_43_int_47])
                                [(builtin unIData) [(force (builtin headList)) [(force (builtin tailList)) [(force (force (builtin sndPair))) [(builtin unConstrData) CONTRACT_DATUM]]]]]])
                              [(builtin unIData) [(force (builtin headList)) [(force (force (builtin sndPair))) [(builtin unConstrData) CONTRACT_DATUM]]]]] (delay (force [(force (builtin ifThenElse)) [(lam x_51_int_55
                                [(lam y_52_int_56
                                  [(builtin lessThanInteger) y_52_int_56 x_51_int_55])
                                  [(builtin unIData) [(force (builtin headList)) [(force (builtin tailList)) [(force (builtin tailList)) [(force (force (builtin sndPair))) [(builtin unConstrData) CONTRACT_DATUM]]]]]]])
                                [(builtin unIData) [(force (builtin headList)) [(force (builtin tailList)) [(force (force (builtin sndPair))) [(builtin unConstrData) CONTRACT_DATUM]]]]]] (delay (error)) (delay (con unit ()))])) (delay (con unit ()))]))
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