(program 1.0.0
[(lam f_headList
   [(lam f_sndPair
      (lam ctx
        [(lam ignore_52 (con unit ()))
          [(lam f [(lam x [f (lam v [x x v])]) (lam x [f (lam v [x x v])])])
            (lam atin_self_5
              (lam atin_lst_6
                (force
                  [(force (builtin ifThenElse))
                    [(force (builtin nullList)) atin_lst_6]
                    (delay (error))
                    (delay
                      [(lam atin_cred_13
                         (force
                           [(force (builtin ifThenElse))
                             [(builtin equalsInteger)
                               [(force (force (builtin fstPair)))
                                 [(builtin unConstrData) atin_cred_13]]
                               (con integer 1)]
                             (delay
                               (force
                                 [(force (builtin ifThenElse))
                                   [(builtin equalsData)
                                     [f_headList
                                       [f_sndPair
                                         [(builtin unConstrData) atin_cred_13]]]
                                     [(builtin bData)
                                       (con bytestring #abababababababababababababababababababababababababababab)]]
                                   (delay (con unit ()))
                                   (delay
                                     [atin_self_5
                                       [(force (builtin tailList)) atin_lst_6]])]))
                             (delay
                               [atin_self_5
                                 [(force (builtin tailList)) atin_lst_6]])]))
                        [f_headList
                          [f_sndPair
                            [(builtin unConstrData)
                              [f_headList
                                [f_sndPair
                                  [(builtin unConstrData)
                                    [f_headList
                                      [(force (builtin tailList))
                                        [f_sndPair
                                          [(builtin unConstrData)
                                            [f_headList atin_lst_6]]]]]]]]]]]])])))
            [(builtin unListData)
              [f_headList
                [f_sndPair
                  [(builtin unConstrData)
                    [f_headList [f_sndPair [(builtin unConstrData) ctx]]]]]]]]]))
     (force (force (builtin sndPair)))])
  (force (builtin headList))])