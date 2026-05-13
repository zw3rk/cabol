(program 1.0.0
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
                                   [(lam ARRAY_DATUM
                                      (force
                                        [(force (builtin ifThenElse))
                                          [(lam x_1
                                             [(lam x_1_int_4
                                                [(lam y_2_int_5
                                                   [(builtin equalsInteger)
                                                     x_1_int_4
                                                     y_2_int_5])
                                                  [(builtin unIData)
                                                    [(force (builtin headList))
                                                      [(force
                                                         (builtin tailList))
                                                        [(force
                                                           (builtin tailList))
                                                          [(force
                                                             (force
                                                               (builtin sndPair)))
                                                            [(builtin unConstrData)
                                                              ARRAY_DATUM]]]]]]])
                                               [(builtin unIData) x_1]])
                                            [(lam idx_find_8
                                               [(lam fnd_zi_20
                                                  [idx_find_8
                                                    [(force (builtin headList))
                                                      [(force
                                                         (force
                                                           (builtin sndPair)))
                                                        [(builtin unConstrData)
                                                          ARRAY_DATUM]]]
                                                    fnd_zi_20])
                                                 [(builtin subtractInteger)
                                                   [(force (builtin headList))
                                                     [(force
                                                        (builtin tailList))
                                                       [(force
                                                          (force
                                                            (builtin sndPair)))
                                                         [(builtin unConstrData)
                                                           ARRAY_DATUM]]]]
                                                   (con integer 1)]])
                                              [(lam f
                                                 [(lam x [f (lam v [x x v])])
                                                   (lam x [f (lam v [x x v])])])
                                                (lam self
                                                  (lam fnd_lst_9
                                                    (lam fnd_idx_10
                                                      [(lam fnd_iz_11
                                                         (force
                                                           [(force
                                                              (builtin ifThenElse))
                                                             fnd_iz_11
                                                             (delay
                                                               [(lam fnd_h_15
                                                                  fnd_h_15)
                                                                 [(force
                                                                    (builtin headList))
                                                                   fnd_lst_9]])
                                                             (delay
                                                               [(lam fnd_t_12
                                                                  [(lam fnd_dec_13
                                                                    [self
                                                                    fnd_t_12
                                                                    fnd_dec_13])
                                                                    [(builtin subtractInteger)
                                                                    fnd_idx_10
                                                                    (con integer 1)]])
                                                                 [(force
                                                                    (builtin tailList))
                                                                   fnd_lst_9]])]))
                                                        [(builtin equalsInteger)
                                                          fnd_idx_10
                                                          (con integer 0)]])))]]]
                                          (delay (con unit ()))
                                          (delay (error))]))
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