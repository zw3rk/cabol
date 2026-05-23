(program 1.0.0
[(lam f_ifThenElse
   [(lam f_headList
      [(lam f_tailList
         [(lam f_fstPair
            [(lam f_sndPair
               [(lam Z
                  (lam ctx
                    [(lam v3_ctx_fields
                       [(lam POOL_CONTEXT
                          (force
                            [f_ifThenElse
                              (force
                                [f_ifThenElse
                                  [(builtin lessThanInteger)
                                    (con integer 0)
                                    [Z
                                      (lam cti_self_4
                                        (lam cti_lst_5
                                          (lam cti_acc_6
                                            (force
                                              [f_ifThenElse
                                                [(force (builtin nullList))
                                                  cti_lst_5]
                                                (delay cti_acc_6)
                                                (delay
                                                  [(lam cti_cred_15
                                                     (force
                                                       [f_ifThenElse
                                                         [(builtin equalsInteger)
                                                           [f_fstPair
                                                             [(builtin unConstrData)
                                                               cti_cred_15]]
                                                           (con integer 1)]
                                                         (delay
                                                           (force
                                                             [f_ifThenElse
                                                               [(builtin equalsData)
                                                                 [f_headList
                                                                   [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    cti_cred_15]]]
                                                                 [(builtin bData)
                                                                   (con bytestring #fefefefefefefefefefefefefefefefefefefefefefefefefefefefe)]]
                                                               (delay
                                                                 [cti_self_4
                                                                   [f_tailList
                                                                    cti_lst_5]
                                                                   [(builtin addInteger)
                                                                    cti_acc_6
                                                                    (con integer 1)]])
                                                               (delay
                                                                 [cti_self_4
                                                                   [f_tailList
                                                                    cti_lst_5]
                                                                   cti_acc_6])]))
                                                         (delay
                                                           [cti_self_4
                                                             [f_tailList
                                                               cti_lst_5]
                                                             cti_acc_6])]))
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
                                                                    cti_lst_5]]]]]]]]]]]])]))))
                                      [(builtin unListData)
                                        [f_headList
                                          [f_sndPair
                                            [(builtin unConstrData)
                                              POOL_CONTEXT]]]]
                                      (con integer 0)]]
                                  (delay (con bool False))
                                  (delay (con bool True))])
                              (delay (error))
                              (delay
                                [(lam v3_ctx_tail1
                                   [(lam POOL_REDEEMER
                                      [(lam POOL_DATUM
                                         (force
                                           [f_ifThenElse
                                             [(builtin lessThanInteger)
                                               [(builtin multiplyInteger)
                                                 [(builtin unIData)
                                                   [f_headList
                                                     [f_sndPair
                                                       [(builtin unConstrData)
                                                         POOL_REDEEMER]]]]
                                                 [(builtin unIData)
                                                   [f_headList
                                                     [f_tailList
                                                       [f_sndPair
                                                         [(builtin unConstrData)
                                                           POOL_REDEEMER]]]]]]
                                               [(builtin multiplyInteger)
                                                 [(builtin unIData)
                                                   [f_headList
                                                     [f_sndPair
                                                       [(builtin unConstrData)
                                                         POOL_DATUM]]]]
                                                 [(builtin unIData)
                                                   [f_headList
                                                     [f_tailList
                                                       [f_sndPair
                                                         [(builtin unConstrData)
                                                           POOL_DATUM]]]]]]]
                                             (delay (error))
                                             (delay
                                               (force
                                                 [f_ifThenElse
                                                   (force
                                                     [f_ifThenElse
                                                       [(builtin equalsInteger)
                                                         [Z
                                                           (lam lookup_self
                                                             (lam lookup_lst_133
                                                               (force
                                                                 [f_ifThenElse
                                                                   [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_133]
                                                                   (delay
                                                                    (con integer 0))
                                                                   (delay
                                                                    [(lam lookup_head_p_135
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_fstPair
                                                                    lookup_head_p_135]
                                                                    [(builtin bData)
                                                                    (con bytestring #41414141414141414141414141414141414141414141414141414141)]]
                                                                    (delay
                                                                    [Z
                                                                    (lam lookup_self
                                                                    (lam lookup_lst_119
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_119]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_121
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_fstPair
                                                                    lookup_head_p_121]
                                                                    [(builtin bData)
                                                                    (con bytestring #5441)]]
                                                                    (delay
                                                                    [(builtin unIData)
                                                                    [f_sndPair
                                                                    lookup_head_p_121]])
                                                                    (delay
                                                                    [lookup_self
                                                                    [f_tailList
                                                                    lookup_lst_119]])]))
                                                                    [f_headList
                                                                    lookup_lst_119]])])))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair
                                                                    lookup_head_p_135]]])
                                                                    (delay
                                                                    [lookup_self
                                                                    [f_tailList
                                                                    lookup_lst_133]])]))
                                                                    [f_headList
                                                                    lookup_lst_133]])])))
                                                           [(builtin unMapData)
                                                             [f_headList
                                                               [f_tailList
                                                                 [f_sndPair
                                                                   [(builtin unConstrData)
                                                                    [f_headList
                                                                    [(builtin unListData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]]]]]]]]]]]]
                                                         [(builtin unIData)
                                                           [f_headList
                                                             [f_sndPair
                                                               [(builtin unConstrData)
                                                                 POOL_REDEEMER]]]]]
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
                                                                   (lam lookup_lst_201
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_201]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_203
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_fstPair
                                                                    lookup_head_p_203]
                                                                    [(builtin bData)
                                                                    (con bytestring #42424242424242424242424242424242424242424242424242424242)]]
                                                                    (delay
                                                                    [Z
                                                                    (lam lookup_self
                                                                    (lam lookup_lst_187
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_187]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_189
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_fstPair
                                                                    lookup_head_p_189]
                                                                    [(builtin bData)
                                                                    (con bytestring #5442)]]
                                                                    (delay
                                                                    [(builtin unIData)
                                                                    [f_sndPair
                                                                    lookup_head_p_189]])
                                                                    (delay
                                                                    [lookup_self
                                                                    [f_tailList
                                                                    lookup_lst_187]])]))
                                                                    [f_headList
                                                                    lookup_lst_187]])])))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair
                                                                    lookup_head_p_203]]])
                                                                    (delay
                                                                    [lookup_self
                                                                    [f_tailList
                                                                    lookup_lst_201]])]))
                                                                    [f_headList
                                                                    lookup_lst_201]])])))
                                                                 [(builtin unMapData)
                                                                   [f_headList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    [f_headList
                                                                    [(builtin unListData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]]]]]]]]]]]]
                                                               [(builtin unIData)
                                                                 [f_headList
                                                                   [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    POOL_REDEEMER]]]]]]
                                                             (delay
                                                               (con bool False))
                                                             (delay
                                                               (con bool True))])
                                                         (delay (error))
                                                         (delay
                                                           [(lam ash_pc_228
                                                              (force
                                                                [f_ifThenElse
                                                                  [(builtin equalsInteger)
                                                                    [f_fstPair
                                                                    [(builtin unConstrData)
                                                                    ash_pc_228]]
                                                                    (con integer 1)]
                                                                  (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    ash_pc_228]]]
                                                                    [(builtin bData)
                                                                    (con bytestring #abababababababababababababababababababababababababababab)]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    [f_headList
                                                                    [(builtin unListData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]]]]]]]]]]]]]]
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    POOL_REDEEMER]]]
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    POOL_REDEEMER]]]]
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]]]]]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                  (delay
                                                                    (error))]))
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
                                                                    POOL_CONTEXT]]]]]]]]]]]]]])]))]))]))
                                        [f_headList
                                          [f_sndPair
                                            [(builtin unConstrData)
                                              [f_headList
                                                [f_tailList
                                                  [f_sndPair
                                                    [(builtin unConstrData)
                                                      [f_headList
                                                        [f_tailList
                                                          v3_ctx_tail1]]]]]]]]]])
                                     [f_headList v3_ctx_tail1]])
                                  [f_tailList v3_ctx_fields]])]))
                         [f_headList v3_ctx_fields]])
                      [f_sndPair [(builtin unConstrData) ctx]]]))
                 (lam f
                   [(lam x [f (lam v [x x v])]) (lam x [f (lam v [x x v])])])])
              (force (force (builtin sndPair)))])
           (force (force (builtin fstPair)))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])