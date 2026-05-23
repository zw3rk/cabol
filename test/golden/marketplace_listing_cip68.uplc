(program 1.0.0
[(lam f_ifThenElse
   [(lam f_headList
      [(lam f_tailList
         [(lam f_nullList
            [(lam f_fstPair
               [(lam f_sndPair
                  [(lam Z
                     (lam ctx
                       [(lam v3_ctx_fields
                          [(lam LISTING_CONTEXT
                             [(lam v3_ctx_tail1
                                [(lam LISTING_REDEEMER
                                   [(lam LISTING_DATUM
                                      [Z
                                        (lam ri_self_375
                                          (lam ri_lst_376
                                            (force
                                              [f_ifThenElse
                                                [f_nullList ri_lst_376]
                                                (delay (error))
                                                (delay
                                                  [(lam ri_to_flds_384
                                                     [(lam ri_cred_387
                                                        (force
                                                          [f_ifThenElse
                                                            [(builtin equalsInteger)
                                                              [f_fstPair
                                                                [(builtin unConstrData)
                                                                  ri_cred_387]]
                                                              (con integer 1)]
                                                            (delay
                                                              (force
                                                                [f_ifThenElse
                                                                  [(builtin equalsByteString)
                                                                    [(builtin unBData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    ri_cred_387]]]]
                                                                    (con bytestring #decafdecafdecafdecafdecafdecafdecafdecafdecafdecafdecaff)]
                                                                  (delay
                                                                    [(lam ri_dwd_399
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair
                                                                    [(builtin unConstrData)
                                                                    ri_dwd_399]]
                                                                    (con integer 2)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    LISTING_REDEEMER]]]]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam METADATA
                                                                    [(lam WS_PRICE_CACHE_uw_34
                                                                    [(lam WS_ROYALTY_AMT
                                                                    [(lam WS_MARKET_AMT
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin lessThanInteger)
                                                                    [Z
                                                                    (lam vpp_self_67
                                                                    (lam vpp_lst_68
                                                                    (lam vpp_acc_69
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [f_nullList
                                                                    vpp_lst_68]
                                                                    (delay
                                                                    vpp_acc_69)
                                                                    (delay
                                                                    [(lam vpp_oflds_75
                                                                    [(lam vpp_cred_78
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_78]]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_78]]]
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    LISTING_DATUM]]]]
                                                                    (delay
                                                                    [vpp_self_67
                                                                    [f_tailList
                                                                    vpp_lst_68]
                                                                    [(builtin addInteger)
                                                                    vpp_acc_69
                                                                    [Z
                                                                    (lam lookup_self
                                                                    (lam lookup_lst_118
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [f_nullList
                                                                    lookup_lst_118]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_120
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_fstPair
                                                                    lookup_head_p_120]
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    LISTING_DATUM]]]]]]
                                                                    (delay
                                                                    [Z
                                                                    (lam lookup_self
                                                                    (lam lookup_lst_104
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [f_nullList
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
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    LISTING_DATUM]]]]]]]
                                                                    (delay
                                                                    [(builtin unIData)
                                                                    [f_sndPair
                                                                    lookup_head_p_106]])
                                                                    (delay
                                                                    [lookup_self
                                                                    [f_tailList
                                                                    lookup_lst_104]])]))
                                                                    [f_headList
                                                                    lookup_lst_104]])])))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair
                                                                    lookup_head_p_120]]])
                                                                    (delay
                                                                    [lookup_self
                                                                    [f_tailList
                                                                    lookup_lst_118]])]))
                                                                    [f_headList
                                                                    lookup_lst_118]])])))
                                                                    [(builtin unMapData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    vpp_oflds_75]]]]]])
                                                                    (delay
                                                                    [vpp_self_67
                                                                    [f_tailList
                                                                    vpp_lst_68]
                                                                    vpp_acc_69])]))
                                                                    (delay
                                                                    [vpp_self_67
                                                                    [f_tailList
                                                                    vpp_lst_68]
                                                                    vpp_acc_69])]))
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    [f_headList
                                                                    vpp_oflds_75]]]]])
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    [f_headList
                                                                    vpp_lst_68]]]])]))))
                                                                    [(builtin unListData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    LISTING_CONTEXT]]]]]]
                                                                    (con integer 0)]
                                                                    [(builtin subtractInteger)
                                                                    [(builtin subtractInteger)
                                                                    WS_PRICE_CACHE_uw_34
                                                                    WS_ROYALTY_AMT]
                                                                    WS_MARKET_AMT]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin lessThanInteger)
                                                                    [Z
                                                                    (lam vpp_self_166
                                                                    (lam vpp_lst_167
                                                                    (lam vpp_acc_168
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [f_nullList
                                                                    vpp_lst_167]
                                                                    (delay
                                                                    vpp_acc_168)
                                                                    (delay
                                                                    [(lam vpp_oflds_174
                                                                    [(lam vpp_cred_177
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_177]]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_177]]]
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    METADATA]]]]]
                                                                    (delay
                                                                    [vpp_self_166
                                                                    [f_tailList
                                                                    vpp_lst_167]
                                                                    [(builtin addInteger)
                                                                    vpp_acc_168
                                                                    [Z
                                                                    (lam lookup_self
                                                                    (lam lookup_lst_217
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [f_nullList
                                                                    lookup_lst_217]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_219
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_fstPair
                                                                    lookup_head_p_219]
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    LISTING_DATUM]]]]]]
                                                                    (delay
                                                                    [Z
                                                                    (lam lookup_self
                                                                    (lam lookup_lst_203
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [f_nullList
                                                                    lookup_lst_203]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_205
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_fstPair
                                                                    lookup_head_p_205]
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    LISTING_DATUM]]]]]]]
                                                                    (delay
                                                                    [(builtin unIData)
                                                                    [f_sndPair
                                                                    lookup_head_p_205]])
                                                                    (delay
                                                                    [lookup_self
                                                                    [f_tailList
                                                                    lookup_lst_203]])]))
                                                                    [f_headList
                                                                    lookup_lst_203]])])))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair
                                                                    lookup_head_p_219]]])
                                                                    (delay
                                                                    [lookup_self
                                                                    [f_tailList
                                                                    lookup_lst_217]])]))
                                                                    [f_headList
                                                                    lookup_lst_217]])])))
                                                                    [(builtin unMapData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    vpp_oflds_174]]]]]])
                                                                    (delay
                                                                    [vpp_self_166
                                                                    [f_tailList
                                                                    vpp_lst_167]
                                                                    vpp_acc_168])]))
                                                                    (delay
                                                                    [vpp_self_166
                                                                    [f_tailList
                                                                    vpp_lst_167]
                                                                    vpp_acc_168])]))
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    [f_headList
                                                                    vpp_oflds_174]]]]])
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    [f_headList
                                                                    vpp_lst_167]]]])]))))
                                                                    [(builtin unListData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    LISTING_CONTEXT]]]]]]
                                                                    (con integer 0)]
                                                                    WS_ROYALTY_AMT]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin lessThanInteger)
                                                                    [Z
                                                                    (lam vpp_self_265
                                                                    (lam vpp_lst_266
                                                                    (lam vpp_acc_267
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [f_nullList
                                                                    vpp_lst_266]
                                                                    (delay
                                                                    vpp_acc_267)
                                                                    (delay
                                                                    [(lam vpp_oflds_273
                                                                    [(lam vpp_cred_276
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_276]]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_276]]]
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    LISTING_DATUM]]]]]]]]]
                                                                    (delay
                                                                    [vpp_self_265
                                                                    [f_tailList
                                                                    vpp_lst_266]
                                                                    [(builtin addInteger)
                                                                    vpp_acc_267
                                                                    [Z
                                                                    (lam lookup_self
                                                                    (lam lookup_lst_316
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [f_nullList
                                                                    lookup_lst_316]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_318
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_fstPair
                                                                    lookup_head_p_318]
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    LISTING_DATUM]]]]]]
                                                                    (delay
                                                                    [Z
                                                                    (lam lookup_self
                                                                    (lam lookup_lst_302
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [f_nullList
                                                                    lookup_lst_302]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_304
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_fstPair
                                                                    lookup_head_p_304]
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    LISTING_DATUM]]]]]]]
                                                                    (delay
                                                                    [(builtin unIData)
                                                                    [f_sndPair
                                                                    lookup_head_p_304]])
                                                                    (delay
                                                                    [lookup_self
                                                                    [f_tailList
                                                                    lookup_lst_302]])]))
                                                                    [f_headList
                                                                    lookup_lst_302]])])))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair
                                                                    lookup_head_p_318]]])
                                                                    (delay
                                                                    [lookup_self
                                                                    [f_tailList
                                                                    lookup_lst_316]])]))
                                                                    [f_headList
                                                                    lookup_lst_316]])])))
                                                                    [(builtin unMapData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    vpp_oflds_273]]]]]])
                                                                    (delay
                                                                    [vpp_self_265
                                                                    [f_tailList
                                                                    vpp_lst_266]
                                                                    vpp_acc_267])]))
                                                                    (delay
                                                                    [vpp_self_265
                                                                    [f_tailList
                                                                    vpp_lst_266]
                                                                    vpp_acc_267])]))
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    [f_headList
                                                                    vpp_oflds_273]]]]])
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    [f_headList
                                                                    vpp_lst_266]]]])]))))
                                                                    [(builtin unListData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    LISTING_CONTEXT]]]]]]
                                                                    (con integer 0)]
                                                                    WS_MARKET_AMT]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))]))]))
                                                                    [(builtin divideInteger)
                                                                    [(builtin multiplyInteger)
                                                                    WS_PRICE_CACHE_uw_34
                                                                    [(builtin unIData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    LISTING_DATUM]]]]]]]]]
                                                                    (con integer 10000)]])
                                                                    [(builtin divideInteger)
                                                                    [(builtin multiplyInteger)
                                                                    WS_PRICE_CACHE_uw_34
                                                                    [(builtin unIData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    METADATA]]]]]]]
                                                                    (con integer 10000)]])
                                                                    [(builtin unIData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    LISTING_DATUM]]]]]])
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    ri_dwd_399]]]])
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    LISTING_REDEEMER]]]]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [Z
                                                                    (lam self
                                                                    (lam sigs_1
                                                                    (lam pkh_2
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [f_nullList
                                                                    sigs_1]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_headList
                                                                    sigs_1]
                                                                    pkh_2]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [self
                                                                    [f_tailList
                                                                    sigs_1]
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
                                                                    LISTING_CONTEXT]]]]]]]]]]]]
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    LISTING_DATUM]]]])
                                                                    (delay
                                                                    (error))]))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    ri_to_flds_384]]]])
                                                                  (delay
                                                                    [ri_self_375
                                                                    [f_tailList
                                                                    ri_lst_376]])]))
                                                            (delay
                                                              [ri_self_375
                                                                [f_tailList
                                                                  ri_lst_376]])]))
                                                       [f_headList
                                                         [f_sndPair
                                                           [(builtin unConstrData)
                                                             [f_headList
                                                               ri_to_flds_384]]]]])
                                                    [f_sndPair
                                                      [(builtin unConstrData)
                                                        [f_headList
                                                          [f_tailList
                                                            [f_sndPair
                                                              [(builtin unConstrData)
                                                                [f_headList
                                                                  ri_lst_376]]]]]]]])])))
                                        [(builtin unListData)
                                          [f_headList
                                            [f_tailList
                                              [f_sndPair
                                                [(builtin unConstrData)
                                                  LISTING_CONTEXT]]]]]])
                                     [f_headList
                                       [f_sndPair
                                         [(builtin unConstrData)
                                           [f_headList
                                             [f_tailList
                                               [f_sndPair
                                                 [(builtin unConstrData)
                                                   [f_headList
                                                     [f_tailList v3_ctx_tail1]]]]]]]]]])
                                  [f_headList v3_ctx_tail1]])
                               [f_tailList v3_ctx_fields]])
                            [f_headList v3_ctx_fields]])
                         [f_sndPair [(builtin unConstrData) ctx]]]))
                    (lam f
                      [(lam x [f (lam v [x x v])]) (lam x [f (lam v [x x v])])])])
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])