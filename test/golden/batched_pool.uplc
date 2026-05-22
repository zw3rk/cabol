(program 1.0.0
[(lam f_ifThenElse
   [(lam f_headList
      [(lam f_tailList
         [(lam f_sndPair
            (lam ctx
              [(lam v3_ctx_fields
                 [(lam POOL_CONTEXT
                    (force
                      [f_ifThenElse
                        (force
                          [f_ifThenElse
                            [(builtin lessThanInteger)
                              (con integer 0)
                              [(lam f
                                 [(lam x [f (lam v [x x v])])
                                   (lam x [f (lam v [x x v])])])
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
                                                     [(force
                                                        (force
                                                          (builtin fstPair)))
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
                                                       [f_tailList cti_lst_5]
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
                                      [(builtin unConstrData) POOL_CONTEXT]]]]
                                (con integer 0)]]
                            (delay (con bool False))
                            (delay (con bool True))])
                        (delay (error))
                        (delay
                          [(lam POOL_REDEEMER
                             [(lam ash_pc_72
                                (force
                                  [f_ifThenElse
                                    [(builtin equalsInteger)
                                      [(force (force (builtin fstPair)))
                                        [(builtin unConstrData) ash_pc_72]]
                                      (con integer 1)]
                                    (delay
                                      (force
                                        [f_ifThenElse
                                          [(builtin equalsData)
                                            [f_headList
                                              [f_sndPair
                                                [(builtin unConstrData)
                                                  ash_pc_72]]]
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
                                                    [(force (builtin mkCons))
                                                      [f_headList
                                                        [f_sndPair
                                                          [(builtin unConstrData)
                                                            POOL_REDEEMER]]]
                                                      [(force (builtin mkCons))
                                                        [f_headList
                                                          [f_tailList
                                                            [f_sndPair
                                                              [(builtin unConstrData)
                                                                POOL_REDEEMER]]]]
                                                        [(builtin mkNilData)
                                                          (con unit ())]]]]]
                                                (delay (con unit ()))
                                                (delay (error))]))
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
                                                         POOL_CONTEXT]]]]]]]]]]]]]])
                            [f_headList [f_tailList v3_ctx_fields]]])]))
                   [f_headList v3_ctx_fields]])
                [f_sndPair [(builtin unConstrData) ctx]]]))
           (force (force (builtin sndPair)))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])