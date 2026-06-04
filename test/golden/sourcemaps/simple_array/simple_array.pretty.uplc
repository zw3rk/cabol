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
                        [(lam ARRAY_DATUM
                          (force [(force (builtin ifThenElse)) [(lam x_1
                              [(lam x_1_int_5
                                [(lam y_2_int_6
                                  [(builtin equalsInteger) x_1_int_5 y_2_int_6])
                                  [(builtin unIData) [(force (builtin headList)) [(force (builtin tailList)) [(force (builtin tailList)) [(force (force (builtin sndPair))) [(builtin unConstrData) ARRAY_DATUM]]]]]]])
                                [(builtin unIData) x_1]])
                              [(lam idx_find_11
                                [(lam fnd_zi_23
                                  [idx_find_11 [(builtin unListData) [(force (builtin headList)) [(force (force (builtin sndPair))) [(builtin unConstrData) ARRAY_DATUM]]]] fnd_zi_23])
                                  [(builtin subtractInteger) [(force (builtin headList)) [(force (builtin tailList)) [(force (force (builtin sndPair))) [(builtin unConstrData) ARRAY_DATUM]]]] (con integer 1)]])
                                [(lam f
                                  [(lam x
                                    [f (lam v
                                        [x x v])])
                                    (lam x
                                      [f (lam v
                                          [x x v])])])
                                  (lam self
                                    (lam fnd_lst_12
                                      (lam fnd_idx_13
                                        [(lam fnd_iz_14
                                          (force [(force (builtin ifThenElse)) fnd_iz_14 (delay [(force (builtin headList)) fnd_lst_12]) (delay [(lam fnd_t_15
                                              [(lam fnd_dec_16
                                                [self fnd_t_15 fnd_dec_16])
                                                [(builtin subtractInteger) fnd_idx_13 (con integer 1)]])
                                              [(force (builtin tailList)) fnd_lst_12]])]))
                                          [(builtin equalsInteger) fnd_idx_13 (con integer 0)]])))]]] (delay (con unit ())) (delay (error))]))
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