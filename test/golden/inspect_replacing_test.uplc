(program 1.0.0
(lam ctx
  [(lam src_len_4
     [(lam pat_len_5
        [(lam replace_1
           [(lam WS_MSG
              (force
                [(force (builtin ifThenElse))
                  [(lam eq_result_39
                     (force
                       [(force (builtin ifThenElse))
                         eq_result_39
                         (delay (con bool False))
                         (delay (con bool True))]))
                    [(builtin equalsByteString)
                      WS_MSG
                      (con bytestring #58424358424358424358)]]
                  (delay (error))
                  (delay (con unit ()))]))
             [replace_1 (con integer 0) (con bytestring #)]])
          [(lam f [(lam x [f (lam v [x x v])]) (lam x [f (lam v [x x v])])])
            (lam self
              (lam pos_2
                (lam result_3
                  [(lam remaining_8
                     [(lam enough_10
                        (force
                          [(force (builtin ifThenElse))
                            enough_10
                            (delay
                              [(lam rest_26
                                 [(lam final_28 final_28)
                                   [(builtin appendByteString)
                                     result_3
                                     rest_26]])
                                [(builtin sliceByteString)
                                  pos_2
                                  remaining_8
                                  (con bytestring #41424341424341424341)]])
                            (delay
                              [(lam window_12
                                 [(lam is_match_14
                                    (force
                                      [(force (builtin ifThenElse))
                                        is_match_14
                                        (delay
                                          [(lam new_result_m_16
                                             [(lam new_pos_m_18
                                                [self
                                                  new_pos_m_18
                                                  new_result_m_16])
                                               [(builtin addInteger)
                                                 pos_2
                                                 pat_len_5]])
                                            [(builtin appendByteString)
                                              result_3
                                              (con bytestring #58)]])
                                        (delay
                                          [(lam cur_byte_20
                                             [(lam new_result_nm_22
                                                [(lam new_pos_nm_24
                                                   [self
                                                     new_pos_nm_24
                                                     new_result_nm_22])
                                                  [(builtin addInteger)
                                                    pos_2
                                                    (con integer 1)]])
                                               [(builtin appendByteString)
                                                 result_3
                                                 cur_byte_20]])
                                            [(builtin sliceByteString)
                                              pos_2
                                              (con integer 1)
                                              (con bytestring #41424341424341424341)]])]))
                                   [(builtin equalsByteString)
                                     window_12
                                     (con bytestring #41)]])
                                [(builtin sliceByteString)
                                  pos_2
                                  pat_len_5
                                  (con bytestring #41424341424341424341)]])]))
                       [(builtin lessThanInteger) remaining_8 pat_len_5]])
                    [(builtin subtractInteger) src_len_4 pos_2]])))]])
       [(builtin lengthOfByteString) (con bytestring #41)]])
    [(builtin lengthOfByteString) (con bytestring #41424341424341424341)]]))