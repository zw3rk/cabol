(program 1.1.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam v3_ctx_tail1
           [(lam D_REDEEMER
              (force
                [(force (builtin ifThenElse))
                  [(lam eq_result_5
                     (force
                       [(force (builtin ifThenElse))
                         eq_result_5
                         (delay (con bool False))
                         (delay (con bool True))]))
                    [(builtin equalsInteger) (con integer -3) (con integer -3)]]
                  (delay (error))
                  (delay
                    (force
                      [(force (builtin ifThenElse))
                        [(lam eq_result_10
                           (force
                             [(force (builtin ifThenElse))
                               eq_result_10
                               (delay (con bool False))
                               (delay (con bool True))]))
                          [(builtin equalsInteger)
                            (con integer -5)
                            (con integer -5)]]
                        (delay (error))
                        (delay
                          (force
                            [(force (builtin ifThenElse))
                              [(lam x_11_int_15
                                 [(lam eq_result_16
                                    (force
                                      [(force (builtin ifThenElse))
                                        eq_result_16
                                        (delay (con bool False))
                                        (delay (con bool True))]))
                                   [(builtin equalsInteger)
                                     x_11_int_15
                                     (con integer -1)]])
                                [(builtin unIData)
                                  [(force (builtin headList))
                                    [(force (force (builtin sndPair)))
                                      [(builtin unConstrData) D_REDEEMER]]]]]
                              (delay (error))
                              (delay
                                [(lam WS_A
                                   (force
                                     [(force (builtin ifThenElse))
                                       [(lam eq_result_26
                                          (force
                                            [(force (builtin ifThenElse))
                                              eq_result_26
                                              (delay (con bool False))
                                              (delay (con bool True))]))
                                         [(builtin equalsInteger)
                                           WS_A
                                           (con integer 5)]]
                                       (delay (error))
                                       (delay
                                         [(lam WS_A
                                            (force
                                              [(force (builtin ifThenElse))
                                                [(lam eq_result_35
                                                   (force
                                                     [(force
                                                        (builtin ifThenElse))
                                                       eq_result_35
                                                       (delay (con bool False))
                                                       (delay (con bool True))]))
                                                  [(builtin equalsInteger)
                                                    WS_A
                                                    (con integer 13)]]
                                                (delay (error))
                                                (delay
                                                  [(lam WS_A
                                                     (force
                                                       [(force
                                                          (builtin ifThenElse))
                                                         [(lam eq_result_44
                                                            (force
                                                              [(force
                                                                 (builtin ifThenElse))
                                                                eq_result_44
                                                                (delay
                                                                  (con bool False))
                                                                (delay
                                                                  (con bool True))]))
                                                           [(builtin equalsInteger)
                                                             WS_A
                                                             (con integer -10)]]
                                                         (delay (error))
                                                         (delay
                                                           [(lam WS_A
                                                              (force
                                                                [(force
                                                                   (builtin ifThenElse))
                                                                  [(lam eq_result_53
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_53
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_A
                                                                    (con integer 4)]]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_58
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_58
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    (con integer -42)
                                                                    (con integer -42)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))]))
                                                             [(builtin subtractInteger)
                                                               (con integer 7)
                                                               (con integer 3)]])]))
                                                    [(builtin multiplyInteger)
                                                      (con integer -2)
                                                      (con integer 5)]])]))
                                           [(builtin subtractInteger)
                                             (con integer 10)
                                             (con integer -3)]])]))
                                  [(builtin subtractInteger)
                                    (con integer 10)
                                    (con integer 5)]])]))]))]))
             [(force (builtin headList)) v3_ctx_tail1]])
          [(force (builtin tailList)) v3_ctx_fields]])
       [(force (force (builtin sndPair))) v3_ctx_pair]])
    [(builtin unConstrData) ctx]]))