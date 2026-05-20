(program 1.0.0
[(lam f_ifThenElse
   [(lam f_headList
      [(lam f_tailList
         [(lam f_sndPair
            [(lam Z
               (lam ctx
                 [(lam v3_ctx_fields
                    [(lam LOCK_CONTEXT
                       [(lam LOCK_DATUM
                          [Z
                            (lam ri_self_47
                              (lam ri_lst_48
                                (force
                                  [f_ifThenElse
                                    [(force (builtin nullList)) ri_lst_48]
                                    (delay (error))
                                    (delay
                                      [(lam ri_to_flds_56
                                         [(lam ri_cred_59
                                            (force
                                              [f_ifThenElse
                                                [(builtin equalsInteger)
                                                  [(force
                                                     (force (builtin fstPair)))
                                                    [(builtin unConstrData)
                                                      ri_cred_59]]
                                                  (con integer 1)]
                                                (delay
                                                  (force
                                                    [f_ifThenElse
                                                      [(builtin equalsByteString)
                                                        [(builtin unBData)
                                                          [f_headList
                                                            [f_sndPair
                                                              [(builtin unConstrData)
                                                                ri_cred_59]]]]
                                                        (con bytestring #cdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcd)]
                                                      (delay
                                                        [(lam ri_dwd_71
                                                           (force
                                                             [f_ifThenElse
                                                               [(builtin equalsInteger)
                                                                 [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                   [(builtin unConstrData)
                                                                    ri_dwd_71]]
                                                                 (con integer 2)]
                                                               (delay
                                                                 (force
                                                                   [f_ifThenElse
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    LOCK_DATUM]]]]
                                                                    [(builtin unIData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    ri_dwd_71]]]]]]]]]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))])
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam ignore_43
                                                                    (con unit ()))
                                                                    [Z
                                                                    (lam self
                                                                    (lam sigs_10
                                                                    (lam pkh_11
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_10]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_headList
                                                                    sigs_10]
                                                                    pkh_11]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [self
                                                                    [f_tailList
                                                                    sigs_10]
                                                                    pkh_11])]))]))))
                                                                    [(builtin unListData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    LOCK_CONTEXT]]]]]]]]]]]]
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    LOCK_DATUM]]]]]])]))
                                                               (delay (error))]))
                                                          [f_headList
                                                            [f_tailList
                                                              [f_tailList
                                                                ri_to_flds_56]]]])
                                                      (delay
                                                        [ri_self_47
                                                          [f_tailList
                                                            ri_lst_48]])]))
                                                (delay
                                                  [ri_self_47
                                                    [f_tailList ri_lst_48]])]))
                                           [f_headList
                                             [f_sndPair
                                               [(builtin unConstrData)
                                                 [f_headList ri_to_flds_56]]]]])
                                        [f_sndPair
                                          [(builtin unConstrData)
                                            [f_headList
                                              [f_tailList
                                                [f_sndPair
                                                  [(builtin unConstrData)
                                                    [f_headList ri_lst_48]]]]]]]])])))
                            [(builtin unListData)
                              [f_headList
                                [f_tailList
                                  [f_sndPair
                                    [(builtin unConstrData) LOCK_CONTEXT]]]]]])
                         [f_headList
                           [f_sndPair
                             [(builtin unConstrData)
                               [f_headList
                                 [f_tailList
                                   [f_sndPair
                                     [(builtin unConstrData)
                                       [f_headList
                                         [f_tailList
                                           [f_tailList v3_ctx_fields]]]]]]]]]]])
                      [f_headList v3_ctx_fields]])
                   [f_sndPair [(builtin unConstrData) ctx]]]))
              (lam f [(lam x [f (lam v [x x v])]) (lam x [f (lam v [x x v])])])])
           (force (force (builtin sndPair)))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])