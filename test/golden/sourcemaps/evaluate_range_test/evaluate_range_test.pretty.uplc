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
                          (force [(force (builtin ifThenElse)) [(lam and_left_45
                              (force [(force (builtin ifThenElse)) and_left_45 (delay [(lam x_38_int_42
                                  [(lam gt_result_43
                                    (force [(force (builtin ifThenElse)) gt_result_43 (delay (con bool False)) (delay (con bool True))]))
                                    [(builtin lessThanInteger) (con integer 49) x_38_int_42]])
                                  [(builtin unIData) [(force (builtin headList)) [(force (force (builtin sndPair))) [(builtin unConstrData) TEST_DATUM]]]]]) (delay (con bool False))]))
                              [(lam x_31_int_35
                                [(lam lt_result_36
                                  (force [(force (builtin ifThenElse)) lt_result_36 (delay (con bool False)) (delay (con bool True))]))
                                  [(builtin lessThanInteger) x_31_int_35 (con integer 0)]])
                                [(builtin unIData) [(force (builtin headList)) [(force (force (builtin sndPair))) [(builtin unConstrData) TEST_DATUM]]]]]] (delay (con unit ())) (delay (force [(force (builtin ifThenElse)) [(lam and_left_30
                                (force [(force (builtin ifThenElse)) and_left_30 (delay [(lam x_23_int_27
                                    [(lam gt_result_28
                                      (force [(force (builtin ifThenElse)) gt_result_28 (delay (con bool False)) (delay (con bool True))]))
                                      [(builtin lessThanInteger) (con integer 79) x_23_int_27]])
                                    [(builtin unIData) [(force (builtin headList)) [(force (force (builtin sndPair))) [(builtin unConstrData) TEST_DATUM]]]]]) (delay (con bool False))]))
                                [(lam x_16_int_20
                                  [(lam lt_result_21
                                    (force [(force (builtin ifThenElse)) lt_result_21 (delay (con bool False)) (delay (con bool True))]))
                                    [(builtin lessThanInteger) x_16_int_20 (con integer 50)]])
                                  [(builtin unIData) [(force (builtin headList)) [(force (force (builtin sndPair))) [(builtin unConstrData) TEST_DATUM]]]]]] (delay (con unit ())) (delay (force [(force (builtin ifThenElse)) [(lam and_left_15
                                  (force [(force (builtin ifThenElse)) and_left_15 (delay [(lam x_8_int_12
                                      [(lam gt_result_13
                                        (force [(force (builtin ifThenElse)) gt_result_13 (delay (con bool False)) (delay (con bool True))]))
                                        [(builtin lessThanInteger) (con integer 100) x_8_int_12]])
                                      [(builtin unIData) [(force (builtin headList)) [(force (force (builtin sndPair))) [(builtin unConstrData) TEST_DATUM]]]]]) (delay (con bool False))]))
                                  [(lam x_1_int_5
                                    [(lam lt_result_6
                                      (force [(force (builtin ifThenElse)) lt_result_6 (delay (con bool False)) (delay (con bool True))]))
                                      [(builtin lessThanInteger) x_1_int_5 (con integer 80)]])
                                    [(builtin unIData) [(force (builtin headList)) [(force (force (builtin sndPair))) [(builtin unConstrData) TEST_DATUM]]]]]] (delay (con unit ())) (delay (con unit ()))]))]))]))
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