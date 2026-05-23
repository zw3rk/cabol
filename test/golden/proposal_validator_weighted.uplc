(program 1.0.0
[(lam f_ifThenElse
   [(lam f_mkCons
      [(lam f_headList
         [(lam f_tailList
            [(lam f_fstPair
               [(lam f_sndPair
                  [(lam cse_0
                     [(lam Z
                        (lam ctx
                          [(lam v3_ctx_fields
                             [(lam PROP_CONTEXT
                                [(lam v3_ctx_tail1
                                   [(lam PROP_REDEEMER
                                      [(lam PROP_DATUM
                                         [(lam PROP_SCRIPT
                                            (force
                                              [f_ifThenElse
                                                [(builtin equalsInteger)
                                                  [(builtin unIData)
                                                    [f_headList
                                                      [f_sndPair
                                                        [(builtin unConstrData)
                                                          PROP_REDEEMER]]]]
                                                  (con integer 0)]
                                                (delay
                                                  (force
                                                    [f_ifThenElse
                                                      (force
                                                        [f_ifThenElse
                                                          [(builtin equalsInteger)
                                                            [(builtin unIData)
                                                              [f_headList
                                                                [f_tailList
                                                                  [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]]]
                                                            (con integer 0)]
                                                          (delay
                                                            (con bool False))
                                                          (delay
                                                            (con bool True))])
                                                      (delay (error))
                                                      (delay
                                                        (force
                                                          [f_ifThenElse
                                                            [(builtin lessThanInteger)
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
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_CONTEXT]]]]]]]]]]]]]]]]]]]]]
                                                              [(builtin unIData)
                                                                [f_headList
                                                                  [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]]]]]]]
                                                            (delay
                                                              [(lam WS_NEW_FOR_uw_860
                                                                 [(lam WS_NEW_AGAINST_uw_862
                                                                    [(lam ignore_280
                                                                    (force
                                                                    [f_ifThenElse
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsInteger)
                                                                    [Z
                                                                    (lam lookup_self
                                                                    (lam lookup_lst_120
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_120]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_122
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_fstPair
                                                                    lookup_head_p_122]
                                                                    [(builtin bData)
                                                                    (con bytestring #aabbccddaabbccddaabbccddaabbccddaabbccddaabbccddaabbccdd)]]
                                                                    (delay
                                                                    [Z
                                                                    (lam lookup_self
                                                                    (lam lookup_lst_106
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_106]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_108
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_fstPair
                                                                    lookup_head_p_108]
                                                                    [(builtin bData)
                                                                    [(builtin sha2_256)
                                                                    [(builtin appendByteString)
                                                                    [(builtin unBData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]
                                                                    [(builtin unBData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_REDEEMER]]]]]]]]]]
                                                                    (delay
                                                                    [(builtin unIData)
                                                                    [f_sndPair
                                                                    lookup_head_p_108]])
                                                                    (delay
                                                                    [lookup_self
                                                                    [f_tailList
                                                                    lookup_lst_106]])]))
                                                                    [f_headList
                                                                    lookup_lst_106]])])))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair
                                                                    lookup_head_p_122]]])
                                                                    (delay
                                                                    [lookup_self
                                                                    [f_tailList
                                                                    lookup_lst_120]])]))
                                                                    [f_headList
                                                                    lookup_lst_120]])])))
                                                                    [(builtin unMapData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_CONTEXT]]]]]]]]]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))])
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_STAKE_CACHE_uw_137
                                                                    (force
                                                                    [f_ifThenElse
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    WS_STAKE_CACHE_uw_137]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))])
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin verifyEd25519Signature)
                                                                    (con bytestring #c853ad0f0cd2b619aea92ceec4fd56a24d6499d584ce79257e45cfd8139b60a7)
                                                                    [(builtin sha2_256)
                                                                    [(builtin appendByteString)
                                                                    [(builtin appendByteString)
                                                                    [(builtin unBData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]
                                                                    [(builtin unBData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_REDEEMER]]]]]]]
                                                                    [(builtin integerToByteString)
                                                                    (con bool True)
                                                                    (con integer 8)
                                                                    WS_STAKE_CACHE_uw_137]]]
                                                                    [(builtin unBData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_REDEEMER]]]]]]]]]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))])
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_REDEEMER]]]]]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam ash_pc_180
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair
                                                                    [(builtin unConstrData)
                                                                    ash_pc_180]]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    ash_pc_180]]]
                                                                    PROP_SCRIPT]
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
                                                                    PROP_CONTEXT]]]]]]]]]]]]]]]
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]
                                                                    [cse_0
                                                                    [f_mkCons
                                                                    [(builtin iData)
                                                                    [(builtin addInteger)
                                                                    WS_NEW_FOR_uw_860
                                                                    WS_STAKE_CACHE_uw_137]]
                                                                    [f_mkCons
                                                                    [(builtin iData)
                                                                    WS_NEW_AGAINST_uw_862]
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]]]]]
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]]]]]]
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]]]]]]]
                                                                    [f_mkCons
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
                                                                    PROP_DATUM]]]]]]]]]]]
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]]]]]]]]]]]]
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
                                                                    PROP_CONTEXT]]]]]]]]]]]]]])
                                                                    (delay
                                                                    [(lam ash_pc_180
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair
                                                                    [(builtin unConstrData)
                                                                    ash_pc_180]]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    ash_pc_180]]]
                                                                    PROP_SCRIPT]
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
                                                                    PROP_CONTEXT]]]]]]]]]]]]]]]
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]
                                                                    [cse_0
                                                                    [f_mkCons
                                                                    [(builtin iData)
                                                                    WS_NEW_FOR_uw_860]
                                                                    [f_mkCons
                                                                    [(builtin iData)
                                                                    [(builtin addInteger)
                                                                    WS_NEW_AGAINST_uw_862
                                                                    WS_STAKE_CACHE_uw_137]]
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]]]]]
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]]]]]]
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]]]]]]]
                                                                    [f_mkCons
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
                                                                    PROP_DATUM]]]]]]]]]]]
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]]]]]]]]]]]]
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
                                                                    PROP_CONTEXT]]]]]]]]]]]]]])]))]))]))
                                                                    [(builtin unIData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_REDEEMER]]]]]]]])]))
                                                                    [Z
                                                                    (lam self
                                                                    (lam sigs_40
                                                                    (lam pkh_41
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_40]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_headList
                                                                    sigs_40]
                                                                    pkh_41]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [self
                                                                    [f_tailList
                                                                    sigs_40]
                                                                    pkh_41])]))]))))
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
                                                                    PROP_CONTEXT]]]]]]]]]]]]
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_REDEEMER]]]]]]])
                                                                   [(builtin unIData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]]]]]])
                                                                [(builtin unIData)
                                                                  [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]]]]])
                                                            (delay (error))]))]))
                                                (delay
                                                  (force
                                                    [f_ifThenElse
                                                      [(builtin equalsInteger)
                                                        [(builtin unIData)
                                                          [f_headList
                                                            [f_sndPair
                                                              [(builtin unConstrData)
                                                                PROP_REDEEMER]]]]
                                                        (con integer 1)]
                                                      (delay
                                                        (force
                                                          [f_ifThenElse
                                                            (force
                                                              [f_ifThenElse
                                                                [(builtin equalsInteger)
                                                                  [(builtin unIData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]]]
                                                                  (con integer 0)]
                                                                (delay
                                                                  (con bool False))
                                                                (delay
                                                                  (con bool True))])
                                                            (delay (error))
                                                            (delay
                                                              (force
                                                                [f_ifThenElse
                                                                  [(builtin lessThanInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]]]]]]
                                                                    [(builtin unIData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_CONTEXT]]]]]]]]]]]]]]]]]]]]]
                                                                  (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]]]]]
                                                                    [(builtin unIData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]]]]]
                                                                    (delay
                                                                    [(lam ash_pc_335
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair
                                                                    [(builtin unConstrData)
                                                                    ash_pc_335]]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    ash_pc_335]]]
                                                                    PROP_SCRIPT]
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
                                                                    PROP_CONTEXT]]]]]]]]]]]]]]]
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]
                                                                    [f_mkCons
                                                                    [(builtin iData)
                                                                    (con integer 1)]
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]]]
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]]]]
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]]]]]
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]]]]]]
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]]]]]]]
                                                                    [f_mkCons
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
                                                                    PROP_DATUM]]]]]]]]]]]
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]]]]]]]]]]]]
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
                                                                    PROP_CONTEXT]]]]]]]]]]]]]])
                                                                    (delay
                                                                    [(lam ash_pc_441
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair
                                                                    [(builtin unConstrData)
                                                                    ash_pc_441]]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    ash_pc_441]]]
                                                                    PROP_SCRIPT]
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
                                                                    PROP_CONTEXT]]]]]]]]]]]]]]]
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]
                                                                    [f_mkCons
                                                                    [(builtin iData)
                                                                    (con integer 3)]
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]]]
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]]]]
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]]]]]
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]]]]]]
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]]]]]]]
                                                                    [f_mkCons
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
                                                                    PROP_DATUM]]]]]]]]]]]
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]]]]]]]]]]]]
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
                                                                    PROP_CONTEXT]]]]]]]]]]]]]])]))
                                                                  (delay
                                                                    (error))]))]))
                                                      (delay
                                                        (force
                                                          [f_ifThenElse
                                                            [(builtin equalsInteger)
                                                              [(builtin unIData)
                                                                [f_headList
                                                                  [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_REDEEMER]]]]
                                                              (con integer 2)]
                                                            (delay
                                                              (force
                                                                [f_ifThenElse
                                                                  (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]]]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))])
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]]]]]]]
                                                                    [(builtin unIData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_CONTEXT]]]]]]]]]]]]]]]]]]]]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin lessThanInteger)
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
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_CONTEXT]]]]]]]]]]]]]]]]]]]]]
                                                                    [(builtin unIData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]]]]]]]]]
                                                                    (delay
                                                                    [(lam ash_pc_618
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair
                                                                    [(builtin unConstrData)
                                                                    ash_pc_618]]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    ash_pc_618]]]
                                                                    PROP_SCRIPT]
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
                                                                    PROP_CONTEXT]]]]]]]]]]]]]]]
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]
                                                                    [f_mkCons
                                                                    [(builtin iData)
                                                                    (con integer 2)]
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]]]
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]]]]
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]]]]]
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]]]]]]
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]]]]]]]
                                                                    [f_mkCons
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
                                                                    PROP_DATUM]]]]]]]]]]]
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]]]]]]]]]]]]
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
                                                                    PROP_CONTEXT]]]]]]]]]]]]]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                            (delay
                                                              (force
                                                                [f_ifThenElse
                                                                  [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_REDEEMER]]]]
                                                                    (con integer 3)]
                                                                  (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]]]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))])
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]]]]]]]]
                                                                    [(builtin unIData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_CONTEXT]]]]]]]]]]]]]]]]]]]]]
                                                                    (delay
                                                                    [(lam ash_pc_762
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair
                                                                    [(builtin unConstrData)
                                                                    ash_pc_762]]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    ash_pc_762]]]
                                                                    PROP_SCRIPT]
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
                                                                    PROP_CONTEXT]]]]]]]]]]]]]]]
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]
                                                                    [f_mkCons
                                                                    [(builtin iData)
                                                                    (con integer 4)]
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]]]
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]]]]
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]]]]]
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]]]]]]
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    PROP_DATUM]]]]]]]]]]
                                                                    [f_mkCons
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
                                                                    PROP_DATUM]]]]]]]]]]]
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]]]]]]]]]]]]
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
                                                                    PROP_CONTEXT]]]]]]]]]]]]]])
                                                                    (delay
                                                                    (error))]))]))
                                                                  (delay
                                                                    (error))]))]))]))]))
                                           [(builtin bData)
                                             (con bytestring #babababababababababababababababababababababababababababa)]])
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
                                  [f_tailList v3_ctx_fields]])
                               [f_headList v3_ctx_fields]])
                            [f_sndPair [(builtin unConstrData) ctx]]]))
                       (lam f
                         [(lam x [f (lam v [x x v])])
                           (lam x [f (lam v [x x v])])])])
                    [f_mkCons [(builtin iData) (con integer 0)]]])
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin tailList))])
        (force (builtin headList))])
     (force (builtin mkCons))])
  (force (builtin ifThenElse))])