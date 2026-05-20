(program 1.0.0
[(lam f_ifThenElse
   [(lam f_headList
      [(lam f_tailList
         [(lam f_sndPair
            [(lam cse_0
               (lam ctx
                 [(lam v3_ctx_fields
                    [(lam FEED_CONTEXT
                       [(lam v3_ctx_tail1
                          [(lam UPDATE_REDEEMER
                             (force
                               [f_ifThenElse
                                 (force
                                   [f_ifThenElse
                                     [(builtin equalsInteger)
                                       [(builtin unIData)
                                         [f_headList
                                           [f_sndPair
                                             [(builtin unConstrData)
                                               UPDATE_REDEEMER]]]]
                                       [(builtin addInteger)
                                         [(builtin unIData)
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
                                                                   v3_ctx_tail1]]]]]]]]]]]]]
                                         (con integer 1)]]
                                     (delay (con bool False))
                                     (delay (con bool True))])
                                 (delay (error))
                                 (delay
                                   [(lam WS_NEW_RID_uw_14
                                      [(lam WS_NEW_PRICE_uw_16
                                         [(lam WS_NEW_PUB_uw_18
                                            (force
                                              [f_ifThenElse
                                                (force
                                                  [f_ifThenElse
                                                    [(builtin verifyEd25519Signature)
                                                      (con bytestring #4142434445464748494a4b4c4d4e4f505152535455565758595a303132333435)
                                                      [(builtin sha2_256)
                                                        [(builtin appendByteString)
                                                          [(builtin appendByteString)
                                                            [cse_0
                                                              WS_NEW_RID_uw_14]
                                                            [cse_0
                                                              WS_NEW_PRICE_uw_16]]
                                                          [cse_0
                                                            WS_NEW_PUB_uw_18]]]
                                                      [(builtin unBData)
                                                        [f_headList
                                                          [f_tailList
                                                            [f_tailList
                                                              [f_tailList
                                                                [f_sndPair
                                                                  [(builtin unConstrData)
                                                                    UPDATE_REDEEMER]]]]]]]]
                                                    (delay (con bool False))
                                                    (delay (con bool True))])
                                                (delay (error))
                                                (delay
                                                  [(lam ash_pc_45
                                                     (force
                                                       [f_ifThenElse
                                                         [(builtin equalsInteger)
                                                           [(force
                                                              (force
                                                                (builtin fstPair)))
                                                             [(builtin unConstrData)
                                                               ash_pc_45]]
                                                           (con integer 1)]
                                                         (delay
                                                           (force
                                                             [f_ifThenElse
                                                               [(builtin equalsData)
                                                                 [f_headList
                                                                   [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    ash_pc_45]]]
                                                                 [(builtin bData)
                                                                   (con bytestring #cdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcd)]]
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
                                                                    FEED_CONTEXT]]]]]]]]]]]]]]]
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(builtin iData)
                                                                    WS_NEW_RID_uw_14]
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(builtin iData)
                                                                    WS_NEW_PRICE_uw_16]
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(builtin iData)
                                                                    WS_NEW_PUB_uw_18]
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]]]]]]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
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
                                                                    FEED_CONTEXT]]]]]]]]]]]]]])]))
                                           [(builtin unIData)
                                             [f_headList
                                               [f_tailList
                                                 [f_tailList
                                                   [f_sndPair
                                                     [(builtin unConstrData)
                                                       UPDATE_REDEEMER]]]]]]])
                                        [(builtin unIData)
                                          [f_headList
                                            [f_tailList
                                              [f_sndPair
                                                [(builtin unConstrData)
                                                  UPDATE_REDEEMER]]]]]])
                                     [(builtin unIData)
                                       [f_headList
                                         [f_sndPair
                                           [(builtin unConstrData)
                                             UPDATE_REDEEMER]]]]])]))
                            [f_headList v3_ctx_tail1]])
                         [f_tailList v3_ctx_fields]])
                      [f_headList v3_ctx_fields]])
                   [f_sndPair [(builtin unConstrData) ctx]]]))
              [(builtin integerToByteString) (con bool True) (con integer 8)]])
           (force (force (builtin sndPair)))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])