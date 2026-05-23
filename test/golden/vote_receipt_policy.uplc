(program 1.0.0
[(lam f_ifThenElse
   [(lam f_headList
      [(lam f_tailList
         [(lam f_sndPair
            [(lam Z
               (lam ctx
                 [(lam v3_ctx_fields
                    [(lam VRP_CONTEXT
                       [(lam v3_ctx_tail1
                          [(lam VRP_REDEEMER
                             [(lam ignore_98
                                (force
                                  [f_ifThenElse
                                    (force
                                      [f_ifThenElse
                                        [(builtin equalsInteger)
                                          [Z
                                            (lam lookup_self
                                              (lam lookup_lst_81
                                                (force
                                                  [f_ifThenElse
                                                    [(force (builtin nullList))
                                                      lookup_lst_81]
                                                    (delay (con integer 0))
                                                    (delay
                                                      [(lam lookup_head_p_83
                                                         (force
                                                           [f_ifThenElse
                                                             [(builtin equalsData)
                                                               [(force
                                                                  (force
                                                                    (builtin fstPair)))
                                                                 lookup_head_p_83]
                                                               [f_headList
                                                                 [f_sndPair
                                                                   [(builtin unConstrData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    v3_ctx_tail1]]]]]]
                                                             (delay
                                                               [Z
                                                                 (lam lookup_self
                                                                   (lam lookup_lst_67
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_67]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_69
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_69]
                                                                    [(builtin bData)
                                                                    [(builtin sha2_256)
                                                                    [(builtin appendByteString)
                                                                    [(builtin unBData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    VRP_REDEEMER]]]]
                                                                    [(builtin unBData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    VRP_REDEEMER]]]]]]]]]
                                                                    (delay
                                                                    [(builtin unIData)
                                                                    [f_sndPair
                                                                    lookup_head_p_69]])
                                                                    (delay
                                                                    [lookup_self
                                                                    [f_tailList
                                                                    lookup_lst_67]])]))
                                                                    [f_headList
                                                                    lookup_lst_67]])])))
                                                                 [(builtin unMapData)
                                                                   [f_sndPair
                                                                    lookup_head_p_83]]])
                                                             (delay
                                                               [lookup_self
                                                                 [f_tailList
                                                                   lookup_lst_81]])]))
                                                        [f_headList
                                                          lookup_lst_81]])])))
                                            [(builtin unMapData)
                                              [f_headList
                                                [f_tailList
                                                  [f_tailList
                                                    [f_tailList
                                                      [f_tailList
                                                        [f_sndPair
                                                          [(builtin unConstrData)
                                                            VRP_CONTEXT]]]]]]]]]
                                          (con integer 1)]
                                        (delay (con bool False))
                                        (delay (con bool True))])
                                    (delay (error))
                                    (delay (con unit ()))]))
                               [Z
                                 (lam self
                                   (lam sigs_1
                                     (lam pkh_2
                                       (force
                                         [f_ifThenElse
                                           [(force (builtin nullList)) sigs_1]
                                           (delay (error))
                                           (delay
                                             (force
                                               [f_ifThenElse
                                                 [(builtin equalsData)
                                                   [f_headList sigs_1]
                                                   pkh_2]
                                                 (delay (con unit ()))
                                                 (delay
                                                   [self
                                                     [f_tailList sigs_1]
                                                     pkh_2])]))]))))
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
                                                         VRP_CONTEXT]]]]]]]]]]]]
                                 [f_headList
                                   [f_tailList
                                     [f_sndPair
                                       [(builtin unConstrData) VRP_REDEEMER]]]]]])
                            [f_headList v3_ctx_tail1]])
                         [f_tailList v3_ctx_fields]])
                      [f_headList v3_ctx_fields]])
                   [f_sndPair [(builtin unConstrData) ctx]]]))
              (lam f [(lam x [f (lam v [x x v])]) (lam x [f (lam v [x x v])])])])
           (force (force (builtin sndPair)))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])