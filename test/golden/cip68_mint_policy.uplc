(program 1.0.0
[(lam f_ifThenElse
   [(lam f_headList
      [(lam f_tailList
         [(lam f_fstPair
            [(lam f_sndPair
               [(lam Z
                  (lam ctx
                    [(lam v3_ctx_fields
                       [(lam CIP68_CONTEXT
                          [(lam v3_ctx_tail1
                             [(lam CIP68_REDEEMER
                                [(lam CURRENT_POLICY_ID
                                   (force
                                     [f_ifThenElse
                                       (force
                                         [f_ifThenElse
                                           [(builtin equalsInteger)
                                             [Z
                                               (lam lookup_self
                                                 (lam lookup_lst_48
                                                   (force
                                                     [f_ifThenElse
                                                       [(force
                                                          (builtin nullList))
                                                         lookup_lst_48]
                                                       (delay (con integer 0))
                                                       (delay
                                                         [(lam lookup_head_p_50
                                                            (force
                                                              [f_ifThenElse
                                                                [(builtin equalsData)
                                                                  [f_fstPair
                                                                    lookup_head_p_50]
                                                                  CURRENT_POLICY_ID]
                                                                (delay
                                                                  [Z
                                                                    (lam lookup_self
                                                                    (lam lookup_lst_34
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_34]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_36
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_fstPair
                                                                    lookup_head_p_36]
                                                                    [(builtin bData)
                                                                    [(builtin appendByteString)
                                                                    (con bytestring #000643b0)
                                                                    [(builtin unBData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    CIP68_REDEEMER]]]]]]]
                                                                    (delay
                                                                    [(builtin unIData)
                                                                    [f_sndPair
                                                                    lookup_head_p_36]])
                                                                    (delay
                                                                    [lookup_self
                                                                    [f_tailList
                                                                    lookup_lst_34]])]))
                                                                    [f_headList
                                                                    lookup_lst_34]])])))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair
                                                                    lookup_head_p_50]]])
                                                                (delay
                                                                  [lookup_self
                                                                    [f_tailList
                                                                    lookup_lst_48]])]))
                                                           [f_headList
                                                             lookup_lst_48]])])))
                                               [(builtin unMapData)
                                                 [f_headList
                                                   [f_tailList
                                                     [f_tailList
                                                       [f_tailList
                                                         [f_tailList
                                                           [f_sndPair
                                                             [(builtin unConstrData)
                                                               CIP68_CONTEXT]]]]]]]]]
                                             (con integer 1)]
                                           (delay (con bool False))
                                           (delay (con bool True))])
                                       (delay (error))
                                       (delay
                                         (force
                                           [f_ifThenElse
                                             (force
                                               [f_ifThenElse
                                                 [(builtin equalsInteger)
                                                   [Z
                                                     (lam lookup_self
                                                       (lam lookup_lst_104
                                                         (force
                                                           [f_ifThenElse
                                                             [(force
                                                                (builtin nullList))
                                                               lookup_lst_104]
                                                             (delay
                                                               (con integer 0))
                                                             (delay
                                                               [(lam lookup_head_p_106
                                                                  (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_fstPair
                                                                    lookup_head_p_106]
                                                                    CURRENT_POLICY_ID]
                                                                    (delay
                                                                    [Z
                                                                    (lam lookup_self
                                                                    (lam lookup_lst_90
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_90]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_92
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_fstPair
                                                                    lookup_head_p_92]
                                                                    [(builtin bData)
                                                                    [(builtin appendByteString)
                                                                    (con bytestring #000de140)
                                                                    [(builtin unBData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    CIP68_REDEEMER]]]]]]]
                                                                    (delay
                                                                    [(builtin unIData)
                                                                    [f_sndPair
                                                                    lookup_head_p_92]])
                                                                    (delay
                                                                    [lookup_self
                                                                    [f_tailList
                                                                    lookup_lst_90]])]))
                                                                    [f_headList
                                                                    lookup_lst_90]])])))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair
                                                                    lookup_head_p_106]]])
                                                                    (delay
                                                                    [lookup_self
                                                                    [f_tailList
                                                                    lookup_lst_104]])]))
                                                                 [f_headList
                                                                   lookup_lst_104]])])))
                                                     [(builtin unMapData)
                                                       [f_headList
                                                         [f_tailList
                                                           [f_tailList
                                                             [f_tailList
                                                               [f_tailList
                                                                 [f_sndPair
                                                                   [(builtin unConstrData)
                                                                    CIP68_CONTEXT]]]]]]]]]
                                                   (con integer 1)]
                                                 (delay (con bool False))
                                                 (delay (con bool True))])
                                             (delay (error))
                                             (delay (con unit ()))]))]))
                                  [f_headList
                                    [f_sndPair
                                      [(builtin unConstrData)
                                        [f_headList [f_tailList v3_ctx_tail1]]]]]])
                               [f_headList v3_ctx_tail1]])
                            [f_tailList v3_ctx_fields]])
                         [f_headList v3_ctx_fields]])
                      [f_sndPair [(builtin unConstrData) ctx]]]))
                 (lam f
                   [(lam x [f (lam v [x x v])]) (lam x [f (lam v [x x v])])])])
              (force (force (builtin sndPair)))])
           (force (force (builtin fstPair)))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])