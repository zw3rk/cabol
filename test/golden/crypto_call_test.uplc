(program 1.0.0
(lam ctx
  [(lam hash_result_2
     [(lam hash_result_4
        [(lam hash_result_6
           [(lam hash_result_8
              [(lam hash_result_10
                 (force
                   [(force (builtin ifThenElse))
                     [(lam eq_result_15
                        (force
                          [(force (builtin ifThenElse))
                            eq_result_15
                            (delay (con bool False))
                            (delay (con bool True))]))
                       [(builtin equalsByteString) hash_result_2 hash_result_2]]
                     (delay (error))
                     (delay
                       (force
                         [(force (builtin ifThenElse))
                           [(lam eq_result_20
                              (force
                                [(force (builtin ifThenElse))
                                  eq_result_20
                                  (delay (con bool False))
                                  (delay (con bool True))]))
                             [(builtin equalsByteString)
                               hash_result_4
                               hash_result_4]]
                           (delay (error))
                           (delay
                             (force
                               [(force (builtin ifThenElse))
                                 [(lam eq_result_25
                                    (force
                                      [(force (builtin ifThenElse))
                                        eq_result_25
                                        (delay (con bool False))
                                        (delay (con bool True))]))
                                   [(builtin equalsByteString)
                                     hash_result_6
                                     hash_result_6]]
                                 (delay (error))
                                 (delay
                                   (force
                                     [(force (builtin ifThenElse))
                                       [(lam eq_result_30
                                          (force
                                            [(force (builtin ifThenElse))
                                              eq_result_30
                                              (delay (con bool False))
                                              (delay (con bool True))]))
                                         [(builtin equalsByteString)
                                           hash_result_8
                                           hash_result_8]]
                                       (delay (error))
                                       (delay
                                         (force
                                           [(force (builtin ifThenElse))
                                             [(lam eq_result_35
                                                (force
                                                  [(force (builtin ifThenElse))
                                                    eq_result_35
                                                    (delay (con bool False))
                                                    (delay (con bool True))]))
                                               [(builtin equalsByteString)
                                                 hash_result_10
                                                 hash_result_10]]
                                             (delay (error))
                                             (delay (con unit ()))]))]))]))]))]))
                [(builtin keccak_256) (con bytestring #68656c6c6f)]])
             [(builtin blake2b_224) (con bytestring #68656c6c6f)]])
          [(builtin blake2b_256) (con bytestring #68656c6c6f)]])
       [(builtin sha3_256) (con bytestring #68656c6c6f)]])
    [(builtin sha2_256) (con bytestring #68656c6c6f)]]))