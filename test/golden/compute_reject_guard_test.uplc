(program 1.1.0
(lam ctx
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
                                   [(lam SPEND_DATUM
                                      [(lam link_fields_cached_spend_datum_1
                                         (force
                                           [(force (builtin ifThenElse))
                                             [(lam x_6
                                                [(lam y_7
                                                   [(lam x_6_int_10
                                                      [(builtin lessThanInteger)
                                                        x_6_int_10
                                                        y_7])
                                                     [(builtin unIData) x_6]])
                                                  [(lam x_13
                                                     [(lam x_13_int_16
                                                        [(builtin addInteger)
                                                          x_13_int_16
                                                          (con integer 5)])
                                                       [(builtin unIData) x_13]])
                                                    [(force (builtin headList))
                                                      link_fields_cached_spend_datum_1]]])
                                               [(lam link_record_tail_20
                                                  [(force (builtin headList))
                                                    link_record_tail_20])
                                                 [(force (builtin tailList))
                                                   link_fields_cached_spend_datum_1]]]
                                             (delay (error))
                                             (delay (con unit ()))]))
                                        [(lam link_record_pair_2
                                           [(force (force (builtin sndPair)))
                                             link_record_pair_2])
                                          [(builtin unConstrData) SPEND_DATUM]]])
                                     [(force (builtin headList)) v3_md_fields]])
                                  [(force (force (builtin sndPair)))
                                    v3_md_pair]])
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