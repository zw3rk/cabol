(program 1.0.0
(lam ctx
  [(lam cons_bs_result_2
     (force
       [(force (builtin ifThenElse))
         [(lam eq_result_7
            (force
              [(force (builtin ifThenElse))
                eq_result_7
                (delay (con bool False))
                (delay (con bool True))]))
           [(builtin equalsByteString)
             cons_bs_result_2
             (con bytestring #41424344)]]
         (delay (error))
         (delay
           [(lam xor_bs_result_9
              [(lam xor_bs_result_11
                 (force
                   [(force (builtin ifThenElse))
                     [(lam eq_result_16
                        (force
                          [(force (builtin ifThenElse))
                            eq_result_16
                            (delay (con bool False))
                            (delay (con bool True))]))
                       [(builtin equalsByteString)
                         xor_bs_result_11
                         (con bytestring #4142)]]
                     (delay (error))
                     (delay
                       [(lam i2bs_result_18
                          [(lam bs2i_result_20
                             (force
                               [(force (builtin ifThenElse))
                                 [(lam eq_result_25
                                    (force
                                      [(force (builtin ifThenElse))
                                        eq_result_25
                                        (delay (con bool False))
                                        (delay (con bool True))]))
                                   [(builtin equalsInteger)
                                     bs2i_result_20
                                     (con integer 12345)]]
                                 (delay (error))
                                 (delay (con unit ()))]))
                            [(builtin byteStringToInteger)
                              (con bool True)
                              i2bs_result_18]])
                         [(builtin integerToByteString)
                           (con bool True)
                           (con integer 4)
                           (con integer 12345)]])]))
                [(builtin xorByteString)
                  (con bool False)
                  xor_bs_result_9
                  (con bytestring #4344)]])
             [(builtin xorByteString)
               (con bool False)
               (con bytestring #4142)
               (con bytestring #4344)]])]))
    [(builtin consByteString) (con integer 65) (con bytestring #424344)]]))