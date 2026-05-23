(program 1.0.0
[(lam f_headList
   [(lam f_tailList
      [(lam f_sndPair
         (lam ctx
           [(lam v3_ctx_fields
              [(lam META_CONTEXT
                 [(lam ignore_74
                    [(lam ash_pc_42
                       (force
                         [(force (builtin ifThenElse))
                           [(builtin equalsInteger)
                             [(force (force (builtin fstPair)))
                               [(builtin unConstrData) ash_pc_42]]
                             (con integer 1)]
                           (delay
                             (force
                               [(force (builtin ifThenElse))
                                 [(builtin equalsData)
                                   [f_headList
                                     [f_sndPair
                                       [(builtin unConstrData) ash_pc_42]]]
                                   [(builtin bData)
                                     (con bytestring #decafdecafdecafdecafdecafdecafdecafdecafdecafdecafdecaff)]]
                                 (delay (con unit ()))
                                 (delay (error))]))
                           (delay (error))]))
                      [f_headList
                        [f_sndPair
                          [(builtin unConstrData)
                            [f_headList
                              [f_sndPair
                                [(builtin unConstrData)
                                  [f_headList
                                    [(builtin unListData)
                                      [f_headList
                                        [f_tailList
                                          [f_tailList
                                            [f_sndPair
                                              [(builtin unConstrData)
                                                META_CONTEXT]]]]]]]]]]]]]])
                   [(lam f
                      [(lam x [f (lam v [x x v])]) (lam x [f (lam v [x x v])])])
                     (lam self
                       (lam sigs_1
                         (lam pkh_2
                           (force
                             [(force (builtin ifThenElse))
                               [(force (builtin nullList)) sigs_1]
                               (delay (error))
                               (delay
                                 (force
                                   [(force (builtin ifThenElse))
                                     [(builtin equalsData)
                                       [f_headList sigs_1]
                                       pkh_2]
                                     (delay (con unit ()))
                                     (delay [self [f_tailList sigs_1] pkh_2])]))]))))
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
                                             META_CONTEXT]]]]]]]]]]]]
                     [f_headList
                       [f_sndPair
                         [(builtin unConstrData)
                           [f_headList
                             [f_sndPair
                               [(builtin unConstrData)
                                 [f_headList
                                   [f_tailList
                                     [f_sndPair
                                       [(builtin unConstrData)
                                         [f_headList
                                           [f_tailList
                                             [f_tailList v3_ctx_fields]]]]]]]]]]]]]]])
                [f_headList v3_ctx_fields]])
             [f_sndPair [(builtin unConstrData) ctx]]]))
        (force (force (builtin sndPair)))])
     (force (builtin tailList))])
  (force (builtin headList))])