(program 1.1.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam PT_CONTEXT
           [(lam v3_ctx_tail1
              [(lam v3_ctx_tail2
                 [(lam v3_scriptInfo
                    [(lam v3_mint_pair
                       [(lam v3_mint_fields
                          [(lam CURRENT_POLICY_ID
                             [(lam CONTROL_SCRIPT
                                [(lam WS_MINT_AMOUNT
                                   (force
                                     [(force (builtin ifThenElse))
                                       [(builtin lessThanInteger)
                                         (con integer 0)
                                         WS_MINT_AMOUNT]
                                       (delay
                                         [(lam WS_CONTROL_INPUTS
                                            (force
                                              [(force (builtin ifThenElse))
                                                [(builtin lessThanInteger)
                                                  WS_CONTROL_INPUTS
                                                  (con integer 1)]
                                                (delay (error))
                                                (delay (con unit ()))]))
                                           [(lam pair_111
                                              [(lam txfields_109
                                                 [(lam cti_ins_d_56
                                                    [(lam cti_ins_l_57
                                                       [(lam cti_walker_58
                                                          [cti_walker_58
                                                            cti_ins_l_57
                                                            (con integer 0)])
                                                         [(lam f
                                                            [(lam x
                                                               [f
                                                                 (lam v
                                                                   [x x v])])
                                                              (lam x
                                                                [f
                                                                  (lam v
                                                                    [x x v])])])
                                                           (lam cti_self_59
                                                             (lam cti_lst_60
                                                               (lam cti_acc_61
                                                                 [(lam cti_empty_77
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cti_empty_77
                                                                    (delay
                                                                    cti_acc_61)
                                                                    (delay
                                                                    [(lam cti_head_64
                                                                    [(lam pair_104
                                                                    [(lam cti_iflds_65
                                                                    [(lam tl_101
                                                                    [(lam cti_txout_66
                                                                    [(lam pair_98
                                                                    [(lam cti_toflds_67
                                                                    [(lam cti_addr_68
                                                                    [(lam pair_94
                                                                    [(lam cti_aflds_69
                                                                    [(lam cti_cred_70
                                                                    [(lam cti_cpair_71
                                                                    [(lam cti_ctag_72
                                                                    [(lam cti_isscr_78
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cti_isscr_78
                                                                    (delay
                                                                    [(lam cti_cflds_73
                                                                    [(lam cti_hash_74
                                                                    [(lam cti_hashe_79
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cti_hashe_79
                                                                    (delay
                                                                    [(lam cti_acc1_75
                                                                    [(lam cti_tail_76
                                                                    [cti_self_59
                                                                    cti_tail_76
                                                                    cti_acc1_75])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cti_lst_60]])
                                                                    [(builtin addInteger)
                                                                    cti_acc_61
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cti_tail_76
                                                                    [cti_self_59
                                                                    cti_tail_76
                                                                    cti_acc_61])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cti_lst_60]])]))
                                                                    [(builtin equalsData)
                                                                    cti_hash_74
                                                                    CONTROL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cti_cflds_73]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cti_cpair_71]])
                                                                    (delay
                                                                    [(lam cti_tail_76
                                                                    [cti_self_59
                                                                    cti_tail_76
                                                                    cti_acc_61])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cti_lst_60]])]))
                                                                    [(builtin equalsInteger)
                                                                    cti_ctag_72
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cti_cpair_71]])
                                                                    [(builtin unConstrData)
                                                                    cti_cred_70]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cti_aflds_69]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_94]])
                                                                    [(builtin unConstrData)
                                                                    cti_addr_68]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cti_toflds_67]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_98]])
                                                                    [(builtin unConstrData)
                                                                    cti_txout_66]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_101]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cti_iflds_65]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_104]])
                                                                    [(builtin unConstrData)
                                                                    cti_head_64]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cti_lst_60]])]))
                                                                   [(force
                                                                    (builtin nullList))
                                                                    cti_lst_60]])))]])
                                                      [(builtin unListData)
                                                        cti_ins_d_56]])
                                                   [(force (builtin headList))
                                                     txfields_109]])
                                                [(force
                                                   (force (builtin sndPair)))
                                                  pair_111]])
                                             [(builtin unConstrData)
                                               PT_CONTEXT]]])
                                       (delay (con unit ()))]))
                                  [(lam voa_outer_p_19
                                     [(lam lookup_fn_39
                                        [lookup_fn_39 voa_outer_p_19])
                                       [(lam f
                                          [(lam x [f (lam v [x x v])])
                                            (lam x [f (lam v [x x v])])])
                                         (lam lookup_self
                                           (lam lookup_lst_40
                                             [(lam lookup_empty_41
                                                (force
                                                  [(force (builtin ifThenElse))
                                                    lookup_empty_41
                                                    (delay (con integer 0))
                                                    (delay
                                                      [(lam lookup_head_p_42
                                                         [(lam lookup_key_43
                                                            [(lam lookup_match_44
                                                               (force
                                                                 [(force
                                                                    (builtin ifThenElse))
                                                                   lookup_match_44
                                                                   (delay
                                                                    [(lam voa_inner_m_20
                                                                    [(lam voa_inner_p_21
                                                                    [(lam lookup_fn_25
                                                                    [lookup_fn_25
                                                                    voa_inner_p_21])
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
                                                                    (lam lookup_lst_26
                                                                    [(lam lookup_empty_27
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_27
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_28
                                                                    [(lam lookup_key_29
                                                                    [(lam lookup_match_30
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_30
                                                                    (delay
                                                                    [(lam voa_amount_d_22
                                                                    [(builtin unIData)
                                                                    voa_amount_d_22])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_28]])
                                                                    (delay
                                                                    [(lam lookup_tail_31
                                                                    [lookup_self
                                                                    lookup_tail_31])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_26]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_29
                                                                    [(builtin bData)
                                                                    (con bytestring #544b)]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_28]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_26]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_26]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_20]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_42]])
                                                                   (delay
                                                                    [(lam lookup_tail_45
                                                                    [lookup_self
                                                                    lookup_tail_45])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_40]])]))
                                                              [(builtin equalsData)
                                                                lookup_key_43
                                                                CURRENT_POLICY_ID]])
                                                           [(force
                                                              (force
                                                                (builtin fstPair)))
                                                             lookup_head_p_42]])
                                                        [(force
                                                           (builtin headList))
                                                          lookup_lst_40]])]))
                                               [(force (builtin nullList))
                                                 lookup_lst_40]]))]])
                                    [(lam pair_14
                                       [(lam txfields_4
                                          [(lam tl_5
                                             [(lam tl_6
                                                [(lam tl_7
                                                   [(lam tl_8
                                                      [(lam vom_mint_d_1
                                                         [(builtin unMapData)
                                                           vom_mint_d_1])
                                                        [(force
                                                           (builtin headList))
                                                          tl_8]])
                                                     [(force
                                                        (builtin tailList))
                                                       tl_7]])
                                                  [(force (builtin tailList))
                                                    tl_6]])
                                               [(force (builtin tailList))
                                                 tl_5]])
                                            [(force (builtin tailList))
                                              txfields_4]])
                                         [(force (force (builtin sndPair)))
                                           pair_14]])
                                      [(builtin unConstrData) PT_CONTEXT]]]])
                               [(builtin bData)
                                 (con bytestring #abababababababababababababababababababababcafe66666666)]])
                            [(force (builtin headList)) v3_mint_fields]])
                         [(force (force (builtin sndPair))) v3_mint_pair]])
                      [(builtin unConstrData) v3_scriptInfo]])
                   [(force (builtin headList)) v3_ctx_tail2]])
                [(force (builtin tailList)) v3_ctx_tail1]])
             [(force (builtin tailList)) v3_ctx_fields]])
          [(force (builtin headList)) v3_ctx_fields]])
       [(force (force (builtin sndPair))) v3_ctx_pair]])
    [(builtin unConstrData) ctx]]))