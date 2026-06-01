(program 1.1.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam MINT_CONTEXT
           [(lam v3_ctx_tail1
              [(lam MINT_REDEEMER
                 [(lam v3_ctx_tail2
                    [(lam v3_scriptInfo
                       [(lam v3_mint_pair
                          [(lam v3_mint_fields
                             [(lam CURRENT_POLICY_ID
                                [(lam WS_REF_QTY
                                   [(lam WS_USER_QTY
                                      (force
                                        [(force (builtin ifThenElse))
                                          [(lam cc_unwrapped_130
                                             [(builtin equalsInteger)
                                               cc_unwrapped_130
                                               (con integer 0)])
                                            [(builtin unIData)
                                              [(force (builtin headList))
                                                [(force
                                                   (force (builtin sndPair)))
                                                  [(builtin unConstrData)
                                                    MINT_REDEEMER]]]]]
                                          (delay
                                            (force
                                              [(force (builtin ifThenElse))
                                                [(lam eq_result_5
                                                   (force
                                                     [(force
                                                        (builtin ifThenElse))
                                                       eq_result_5
                                                       (delay (con bool False))
                                                       (delay (con bool True))]))
                                                  [(builtin equalsInteger)
                                                    WS_REF_QTY
                                                    (con integer 1)]]
                                                (delay (error))
                                                (delay
                                                  (force
                                                    [(force
                                                       (builtin ifThenElse))
                                                      [(lam eq_result_10
                                                         (force
                                                           [(force
                                                              (builtin ifThenElse))
                                                             eq_result_10
                                                             (delay
                                                               (con bool False))
                                                             (delay
                                                               (con bool True))]))
                                                        [(builtin equalsInteger)
                                                          WS_USER_QTY
                                                          (con integer 1)]]
                                                      (delay (error))
                                                      (delay (con unit ()))]))]))
                                          (delay
                                            (force
                                              [(force (builtin ifThenElse))
                                                [(lam cc_unwrapped_125
                                                   [(builtin equalsInteger)
                                                     cc_unwrapped_125
                                                     (con integer 1)])
                                                  [(builtin unIData)
                                                    [(force (builtin headList))
                                                      [(force
                                                         (force
                                                           (builtin sndPair)))
                                                        [(builtin unConstrData)
                                                          MINT_REDEEMER]]]]]
                                                (delay
                                                  (force
                                                    [(force
                                                       (builtin ifThenElse))
                                                      [(lam eq_result_15
                                                         (force
                                                           [(force
                                                              (builtin ifThenElse))
                                                             eq_result_15
                                                             (delay
                                                               (con bool False))
                                                             (delay
                                                               (con bool True))]))
                                                        [(builtin equalsInteger)
                                                          WS_REF_QTY
                                                          (con integer 0)]]
                                                      (delay (error))
                                                      (delay
                                                        (force
                                                          [(force
                                                             (builtin ifThenElse))
                                                            [(builtin lessThanInteger)
                                                              (con integer 0)
                                                              WS_USER_QTY]
                                                            (delay (error))
                                                            (delay
                                                              (con unit ()))]))]))
                                                (delay (error))]))]))
                                     [(lam voa_outer_p_89
                                        [(lam lookup_fn_109
                                           [lookup_fn_109 voa_outer_p_89])
                                          [(lam f
                                             [(lam x [f (lam v [x x v])])
                                               (lam x [f (lam v [x x v])])])
                                            (lam lookup_self
                                              (lam lookup_lst_110
                                                [(lam lookup_empty_111
                                                   (force
                                                     [(force
                                                        (builtin ifThenElse))
                                                       lookup_empty_111
                                                       (delay (con integer 0))
                                                       (delay
                                                         [(lam lookup_head_p_112
                                                            [(lam lookup_key_113
                                                               [(lam lookup_match_114
                                                                  (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_114
                                                                    (delay
                                                                    [(lam voa_inner_m_90
                                                                    [(lam voa_inner_p_91
                                                                    [(lam lookup_fn_95
                                                                    [lookup_fn_95
                                                                    voa_inner_p_91])
                                                                    [(lam f
                                                                    [(lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])
                                                                    (lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])])
                                                                    (lam lookup_self
                                                                    (lam lookup_lst_96
                                                                    [(lam lookup_empty_97
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_97
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_98
                                                                    [(lam lookup_key_99
                                                                    [(lam lookup_match_100
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_100
                                                                    (delay
                                                                    [(lam voa_amount_d_92
                                                                    [(builtin unIData)
                                                                    voa_amount_d_92])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_98]])
                                                                    (delay
                                                                    [(lam lookup_tail_101
                                                                    [lookup_self
                                                                    lookup_tail_101])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_96]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_99
                                                                    [(builtin bData)
                                                                    (con bytestring #000de140424f524f)]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_98]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_96]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_96]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_90]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_112]])
                                                                    (delay
                                                                    [(lam lookup_tail_115
                                                                    [lookup_self
                                                                    lookup_tail_115])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_110]])]))
                                                                 [(builtin equalsData)
                                                                   lookup_key_113
                                                                   CURRENT_POLICY_ID]])
                                                              [(force
                                                                 (force
                                                                   (builtin fstPair)))
                                                                lookup_head_p_112]])
                                                           [(force
                                                              (builtin headList))
                                                             lookup_lst_110]])]))
                                                  [(force (builtin nullList))
                                                    lookup_lst_110]]))]])
                                       [(lam pair_86
                                          [(lam txfields_76
                                             [(lam tl_77
                                                [(lam tl_78
                                                   [(lam tl_79
                                                      [(lam tl_80
                                                         [(lam vom_mint_d_73
                                                            [(builtin unMapData)
                                                              vom_mint_d_73])
                                                           [(force
                                                              (builtin headList))
                                                             tl_80]])
                                                        [(force
                                                           (builtin tailList))
                                                          tl_79]])
                                                     [(force
                                                        (builtin tailList))
                                                       tl_78]])
                                                  [(force (builtin tailList))
                                                    tl_77]])
                                               [(force (builtin tailList))
                                                 txfields_76]])
                                            [(force (force (builtin sndPair)))
                                              pair_86]])
                                         [(builtin unConstrData) MINT_CONTEXT]]]])
                                  [(lam voa_outer_p_38
                                     [(lam lookup_fn_58
                                        [lookup_fn_58 voa_outer_p_38])
                                       [(lam f
                                          [(lam x [f (lam v [x x v])])
                                            (lam x [f (lam v [x x v])])])
                                         (lam lookup_self
                                           (lam lookup_lst_59
                                             [(lam lookup_empty_60
                                                (force
                                                  [(force (builtin ifThenElse))
                                                    lookup_empty_60
                                                    (delay (con integer 0))
                                                    (delay
                                                      [(lam lookup_head_p_61
                                                         [(lam lookup_key_62
                                                            [(lam lookup_match_63
                                                               (force
                                                                 [(force
                                                                    (builtin ifThenElse))
                                                                   lookup_match_63
                                                                   (delay
                                                                    [(lam voa_inner_m_39
                                                                    [(lam voa_inner_p_40
                                                                    [(lam lookup_fn_44
                                                                    [lookup_fn_44
                                                                    voa_inner_p_40])
                                                                    [(lam f
                                                                    [(lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])
                                                                    (lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])])
                                                                    (lam lookup_self
                                                                    (lam lookup_lst_45
                                                                    [(lam lookup_empty_46
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_46
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_47
                                                                    [(lam lookup_key_48
                                                                    [(lam lookup_match_49
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_49
                                                                    (delay
                                                                    [(lam voa_amount_d_41
                                                                    [(builtin unIData)
                                                                    voa_amount_d_41])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_47]])
                                                                    (delay
                                                                    [(lam lookup_tail_50
                                                                    [lookup_self
                                                                    lookup_tail_50])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_45]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_48
                                                                    [(builtin bData)
                                                                    (con bytestring #000643b0424f524f)]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_47]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_45]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_45]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_39]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_61]])
                                                                   (delay
                                                                    [(lam lookup_tail_64
                                                                    [lookup_self
                                                                    lookup_tail_64])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_59]])]))
                                                              [(builtin equalsData)
                                                                lookup_key_62
                                                                CURRENT_POLICY_ID]])
                                                           [(force
                                                              (force
                                                                (builtin fstPair)))
                                                             lookup_head_p_61]])
                                                        [(force
                                                           (builtin headList))
                                                          lookup_lst_59]])]))
                                               [(force (builtin nullList))
                                                 lookup_lst_59]]))]])
                                    [(lam pair_35
                                       [(lam txfields_25
                                          [(lam tl_26
                                             [(lam tl_27
                                                [(lam tl_28
                                                   [(lam tl_29
                                                      [(lam vom_mint_d_22
                                                         [(builtin unMapData)
                                                           vom_mint_d_22])
                                                        [(force
                                                           (builtin headList))
                                                          tl_29]])
                                                     [(force
                                                        (builtin tailList))
                                                       tl_28]])
                                                  [(force (builtin tailList))
                                                    tl_27]])
                                               [(force (builtin tailList))
                                                 tl_26]])
                                            [(force (builtin tailList))
                                              txfields_25]])
                                         [(force (force (builtin sndPair)))
                                           pair_35]])
                                      [(builtin unConstrData) MINT_CONTEXT]]]])
                               [(force (builtin headList)) v3_mint_fields]])
                            [(force (force (builtin sndPair))) v3_mint_pair]])
                         [(builtin unConstrData) v3_scriptInfo]])
                      [(force (builtin headList)) v3_ctx_tail2]])
                   [(force (builtin tailList)) v3_ctx_tail1]])
                [(force (builtin headList)) v3_ctx_tail1]])
             [(force (builtin tailList)) v3_ctx_fields]])
          [(force (builtin headList)) v3_ctx_fields]])
       [(force (force (builtin sndPair))) v3_ctx_pair]])
    [(builtin unConstrData) ctx]]))