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
                          (force [(force (builtin ifThenElse)) (con bool True) (delay [(lam eval_subj_7_int_8
                              [(lam ge_lo_3
                                [(lam le_hi_4
                                  (force [(force (builtin ifThenElse)) ge_lo_3 (delay (force [(force (builtin ifThenElse)) le_hi_4 (delay (con unit ())) (delay (con unit ()))])) (delay (con unit ()))]))
                                  [(builtin lessThanEqualsInteger) eval_subj_7_int_8 (con integer 49)]])
                                [(builtin lessThanEqualsInteger) (con integer 0) eval_subj_7_int_8]])
                              [(builtin unIData) [(force (builtin headList)) [(force (force (builtin sndPair))) [(builtin unConstrData) TEST_DATUM]]]]]) (delay (force [(force (builtin ifThenElse)) (con bool True) (delay [(lam eval_subj_16_int_17
                                [(lam ge_lo_12
                                  [(lam le_hi_13
                                    (force [(force (builtin ifThenElse)) ge_lo_12 (delay (force [(force (builtin ifThenElse)) le_hi_13 (delay (con unit ())) (delay (con unit ()))])) (delay (con unit ()))]))
                                    [(builtin lessThanEqualsInteger) eval_subj_16_int_17 (con integer 79)]])
                                  [(builtin lessThanEqualsInteger) (con integer 50) eval_subj_16_int_17]])
                                [(builtin unIData) [(force (builtin headList)) [(force (force (builtin sndPair))) [(builtin unConstrData) TEST_DATUM]]]]]) (delay (force [(force (builtin ifThenElse)) (con bool True) (delay [(lam eval_subj_25_int_26
                                  [(lam ge_lo_21
                                    [(lam le_hi_22
                                      (force [(force (builtin ifThenElse)) ge_lo_21 (delay (force [(force (builtin ifThenElse)) le_hi_22 (delay (con unit ())) (delay (con unit ()))])) (delay (con unit ()))]))
                                      [(builtin lessThanEqualsInteger) eval_subj_25_int_26 (con integer 100)]])
                                    [(builtin lessThanEqualsInteger) (con integer 80) eval_subj_25_int_26]])
                                  [(builtin unIData) [(force (builtin headList)) [(force (force (builtin sndPair))) [(builtin unConstrData) TEST_DATUM]]]]]) (delay (con unit ()))]))]))]))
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