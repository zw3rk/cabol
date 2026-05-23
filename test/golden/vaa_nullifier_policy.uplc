(program 1.0.0
[(lam f_ifThenElse
   [(lam f_headList
      [(lam f_tailList
         [(lam f_sndPair
            [(lam Z
               (lam ctx
                 [(lam v3_ctx_fields
                    [(lam v3_ctx_tail1
                       (force
                         [f_ifThenElse
                           (force
                             [f_ifThenElse
                               [(builtin equalsInteger)
                                 [Z
                                   (lam lookup_self
                                     (lam lookup_lst_38
                                       (force
                                         [f_ifThenElse
                                           [(force (builtin nullList))
                                             lookup_lst_38]
                                           (delay (con integer 0))
                                           (delay
                                             [(lam lookup_head_p_40
                                                (force
                                                  [f_ifThenElse
                                                    [(builtin equalsData)
                                                      [(force
                                                         (force
                                                           (builtin fstPair)))
                                                        lookup_head_p_40]
                                                      [f_headList
                                                        [f_sndPair
                                                          [(builtin unConstrData)
                                                            [f_headList
                                                              [f_tailList
                                                                v3_ctx_tail1]]]]]]
                                                    (delay
                                                      [Z
                                                        (lam lookup_self
                                                          (lam lookup_lst_24
                                                            (force
                                                              [f_ifThenElse
                                                                [(force
                                                                   (builtin nullList))
                                                                  lookup_lst_24]
                                                                (delay
                                                                  (con integer 0))
                                                                (delay
                                                                  [(lam lookup_head_p_26
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_26]
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    [f_headList
                                                                    v3_ctx_tail1]]]]]
                                                                    (delay
                                                                    [(builtin unIData)
                                                                    [f_sndPair
                                                                    lookup_head_p_26]])
                                                                    (delay
                                                                    [lookup_self
                                                                    [f_tailList
                                                                    lookup_lst_24]])]))
                                                                    [f_headList
                                                                    lookup_lst_24]])])))
                                                        [(builtin unMapData)
                                                          [f_sndPair
                                                            lookup_head_p_40]]])
                                                    (delay
                                                      [lookup_self
                                                        [f_tailList
                                                          lookup_lst_38]])]))
                                               [f_headList lookup_lst_38]])])))
                                   [(builtin unMapData)
                                     [f_headList
                                       [f_tailList
                                         [f_tailList
                                           [f_tailList
                                             [f_tailList
                                               [f_sndPair
                                                 [(builtin unConstrData)
                                                   [f_headList v3_ctx_fields]]]]]]]]]]
                                 (con integer 1)]
                               (delay (con bool False))
                               (delay (con bool True))])
                           (delay (error))
                           (delay (con unit ()))]))
                      [f_tailList v3_ctx_fields]])
                   [f_sndPair [(builtin unConstrData) ctx]]]))
              (lam f [(lam x [f (lam v [x x v])]) (lam x [f (lam v [x x v])])])])
           (force (force (builtin sndPair)))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])