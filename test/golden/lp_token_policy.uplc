(program 1.0.0
[(lam f_ifThenElse
   [(lam f_headList
      [(lam f_tailList
         [(lam f_sndPair
            [(lam Z
               (lam ctx
                 [(lam v3_ctx_fields
                    [(lam LP_CONTEXT
                       [(lam v3_ctx_tail1
                          [(lam LP_REDEEMER
                             (force
                               [f_ifThenElse
                                 (force
                                   [f_ifThenElse
                                     [(builtin equalsInteger)
                                       [Z
                                         (lam lookup_self
                                           (lam lookup_lst_40
                                             (force
                                               [f_ifThenElse
                                                 [(force (builtin nullList))
                                                   lookup_lst_40]
                                                 (delay (con integer 0))
                                                 (delay
                                                   [(lam lookup_head_p_42
                                                      (force
                                                        [f_ifThenElse
                                                          [(builtin equalsData)
                                                            [(force
                                                               (force
                                                                 (builtin fstPair)))
                                                              lookup_head_p_42]
                                                            [f_headList
                                                              [f_sndPair
                                                                [(builtin unConstrData)
                                                                  [f_headList
                                                                    [f_tailList
                                                                    v3_ctx_tail1]]]]]]
                                                          (delay
                                                            [Z
                                                              (lam lookup_self
                                                                (lam lookup_lst_26
                                                                  (force
                                                                    [f_ifThenElse
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_26]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_28
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_28]
                                                                    [(builtin bData)
                                                                    (con bytestring #4c50)]]
                                                                    (delay
                                                                    [(builtin unIData)
                                                                    [f_sndPair
                                                                    lookup_head_p_28]])
                                                                    (delay
                                                                    [lookup_self
                                                                    [f_tailList
                                                                    lookup_lst_26]])]))
                                                                    [f_headList
                                                                    lookup_lst_26]])])))
                                                              [(builtin unMapData)
                                                                [f_sndPair
                                                                  lookup_head_p_42]]])
                                                          (delay
                                                            [lookup_self
                                                              [f_tailList
                                                                lookup_lst_40]])]))
                                                     [f_headList lookup_lst_40]])])))
                                         [(builtin unMapData)
                                           [f_headList
                                             [f_tailList
                                               [f_tailList
                                                 [f_tailList
                                                   [f_tailList
                                                     [f_sndPair
                                                       [(builtin unConstrData)
                                                         LP_CONTEXT]]]]]]]]]
                                       [(builtin unIData)
                                         [f_headList
                                           [f_tailList
                                             [f_tailList
                                               [f_tailList
                                                 [f_tailList
                                                   [f_tailList
                                                     [f_sndPair
                                                       [(builtin unConstrData)
                                                         LP_REDEEMER]]]]]]]]]]
                                     (delay (con bool False))
                                     (delay (con bool True))])
                                 (delay (error))
                                 (delay
                                   [(lam ash_pc_67
                                      (force
                                        [f_ifThenElse
                                          [(builtin equalsInteger)
                                            [(force (force (builtin fstPair)))
                                              [(builtin unConstrData)
                                                ash_pc_67]]
                                            (con integer 1)]
                                          (delay
                                            (force
                                              [f_ifThenElse
                                                [(builtin equalsData)
                                                  [f_headList
                                                    [f_sndPair
                                                      [(builtin unConstrData)
                                                        ash_pc_67]]]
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
                                                                    [f_tailList
                                                                    [(builtin unListData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    LP_CONTEXT]]]]]]]]]]]]]]]]
                                                        [(builtin constrData)
                                                          (con integer 0)
                                                          [(force
                                                             (builtin mkCons))
                                                            [f_headList
                                                              [f_tailList
                                                                [f_tailList
                                                                  [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    LP_REDEEMER]]]]]]
                                                            [(force
                                                               (builtin mkCons))
                                                              [f_headList
                                                                [f_tailList
                                                                  [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    LP_REDEEMER]]]]]]]
                                                              [(force
                                                                 (builtin mkCons))
                                                                [(builtin iData)
                                                                  [(builtin addInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    LP_REDEEMER]]]]]]
                                                                    [(builtin unIData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    LP_REDEEMER]]]]]]]]]]]
                                                                [(builtin mkNilData)
                                                                  (con unit ())]]]]]]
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
                                                   [f_tailList
                                                     [(builtin unListData)
                                                       [f_headList
                                                         [f_tailList
                                                           [f_tailList
                                                             [f_sndPair
                                                               [(builtin unConstrData)
                                                                 LP_CONTEXT]]]]]]]]]]]]]]])]))
                            [f_headList v3_ctx_tail1]])
                         [f_tailList v3_ctx_fields]])
                      [f_headList v3_ctx_fields]])
                   [f_sndPair [(builtin unConstrData) ctx]]]))
              (lam f [(lam x [f (lam v [x x v])]) (lam x [f (lam v [x x v])])])])
           (force (force (builtin sndPair)))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])