(program 1.0.0
[(lam f_ifThenElse
   [(lam f_headList
      [(lam f_tailList
         [(lam f_sndPair
            (lam ctx
              [(lam f
                 [(lam x [f (lam v [x x v])]) (lam x [f (lam v [x x v])])])
                (lam ri_self_11
                  (lam ri_lst_12
                    (force
                      [f_ifThenElse
                        [(force (builtin nullList)) ri_lst_12]
                        (delay (error))
                        (delay
                          [(lam ri_to_flds_20
                             [(lam ri_cred_23
                                (force
                                  [f_ifThenElse
                                    [(builtin equalsInteger)
                                      [(force (force (builtin fstPair)))
                                        [(builtin unConstrData) ri_cred_23]]
                                      (con integer 1)]
                                    (delay
                                      (force
                                        [f_ifThenElse
                                          [(builtin equalsByteString)
                                            [(builtin unBData)
                                              [f_headList
                                                [f_sndPair
                                                  [(builtin unConstrData)
                                                    ri_cred_23]]]]
                                            (con bytestring #abababababababababababababababababababababababababababab)]
                                          (delay
                                            [(lam ri_dwd_35
                                               (force
                                                 [f_ifThenElse
                                                   [(builtin equalsInteger)
                                                     [(force
                                                        (force
                                                          (builtin fstPair)))
                                                       [(builtin unConstrData)
                                                         ri_dwd_35]]
                                                     (con integer 2)]
                                                   (delay
                                                     (force
                                                       [f_ifThenElse
                                                         (force
                                                           [f_ifThenElse
                                                             [(builtin lessThanInteger)
                                                               (con integer 0)
                                                               [(builtin unIData)
                                                                 [f_headList
                                                                   [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    ri_dwd_35]]]]]]]]]
                                                             (delay
                                                               (con bool False))
                                                             (delay
                                                               (con bool True))])
                                                         (delay (error))
                                                         (delay (con unit ()))]))
                                                   (delay (error))]))
                                              [f_headList
                                                [f_tailList
                                                  [f_tailList ri_to_flds_20]]]])
                                          (delay
                                            [ri_self_11 [f_tailList ri_lst_12]])]))
                                    (delay [ri_self_11 [f_tailList ri_lst_12]])]))
                               [f_headList
                                 [f_sndPair
                                   [(builtin unConstrData)
                                     [f_headList ri_to_flds_20]]]]])
                            [f_sndPair
                              [(builtin unConstrData)
                                [f_headList
                                  [f_tailList
                                    [f_sndPair
                                      [(builtin unConstrData)
                                        [f_headList ri_lst_12]]]]]]]])])))
                [(builtin unListData)
                  [f_headList
                    [f_tailList
                      [f_sndPair
                        [(builtin unConstrData)
                          [f_headList [f_sndPair [(builtin unConstrData) ctx]]]]]]]]]))
           (force (force (builtin sndPair)))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])