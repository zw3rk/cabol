(program 1.0.0
(lam ctx
  [(lam WS_JOINED
     [(lam unsrc_len
        [(lam undelim_len
           [(lam find_delim_7
              [(lam dp_20
                 [(lam dp_neg_21
                    (force
                      [(force (builtin ifThenElse))
                        dp_neg_21
                        (delay (con unit ()))
                        (delay (con unit ()))]))
                   [(builtin lessThanInteger) dp_20 (con integer 0)]])
                [find_delim_7 (con integer 0)]])
             [(lam f [(lam x [f (lam v [x x v])]) (lam x [f (lam v [x x v])])])
               (lam self
                 (lam pos_8
                   [(lam end_pos_9
                      [(lam past_end_11
                         (force
                           [(force (builtin ifThenElse))
                             past_end_11
                             (delay (con integer -1))
                             (delay
                               [(lam substr_13
                                  [(lam matches_15
                                     (force
                                       [(force (builtin ifThenElse))
                                         matches_15
                                         (delay pos_8)
                                         (delay
                                           [(lam next_pos_17
                                              [self next_pos_17])
                                             [(builtin addInteger)
                                               pos_8
                                               (con integer 1)]])]))
                                    [(builtin equalsByteString)
                                      substr_13
                                      (con bytestring #7c)]])
                                 [(builtin sliceByteString)
                                   pos_8
                                   undelim_len
                                   WS_JOINED]])]))
                        [(builtin lessThanInteger) unsrc_len end_pos_9]])
                     [(builtin addInteger) pos_8 undelim_len]]))]])
          [(builtin lengthOfByteString) (con bytestring #7c)]])
       [(builtin lengthOfByteString) WS_JOINED]])
    [(builtin appendByteString)
      [(builtin appendByteString)
        (con bytestring #616263)
        (con bytestring #7c)]
      (con bytestring #78797a)]]))