(program 1.1.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam SCRIPT_CONTEXT
           [(lam v3_ctx_tail1
              [(lam v3_ctx_tail2
                 [(lam v3_scriptInfo
                    [(lam v3_si_pair
                       [(lam v3_si_fields
                          [(lam v3_si_tail
                             [(lam v3_maybeDatum
                                [(lam v3_md_pair
                                   [(lam v3_md_fields
                                      [(lam NFT_DATUM
                                         [(lam WS_NFT_SPENT
                                            (force
                                              [(force (builtin ifThenElse))
                                                [(builtin lessThanInteger)
                                                  WS_NFT_SPENT
                                                  (con integer 1)]
                                                (delay (error))
                                                (delay (con unit ()))]))
                                           [(lam pair_73
                                              [(lam txfields_71
                                                 [(lam vsa_ins_d_1
                                                    [(lam vsa_ins_l_2
                                                       [(lam vsa_walker_3
                                                          [vsa_walker_3
                                                            vsa_ins_l_2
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
                                                           (lam vsa_self_4
                                                             (lam vsa_lst_5
                                                               (lam vsa_acc_6
                                                                 [(lam vsa_empty_19
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vsa_empty_19
                                                                    (delay
                                                                    vsa_acc_6)
                                                                    (delay
                                                                    [(lam vsa_head_10
                                                                    [(lam pair_66
                                                                    [(lam vsa_iflds_11
                                                                    [(lam tl_63
                                                                    [(lam vsa_txout_12
                                                                    [(lam pair_60
                                                                    [(lam vsa_toflds_13
                                                                    [(lam tl_57
                                                                    [(lam vsa_val_14
                                                                    [(lam vsa_outer_15
                                                                    [(lam vsa_amt_16
                                                                    [(lam vsa_acc1_17
                                                                    [(lam vsa_tail_18
                                                                    [vsa_self_4
                                                                    vsa_tail_18
                                                                    vsa_acc1_17])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vsa_lst_5]])
                                                                    [(builtin addInteger)
                                                                    vsa_acc_6
                                                                    vsa_amt_16]])
                                                                    [(lam lookup_fn_43
                                                                    [lookup_fn_43
                                                                    vsa_outer_15])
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
                                                                    (lam lookup_lst_44
                                                                    [(lam lookup_empty_45
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_45
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_46
                                                                    [(lam lookup_key_47
                                                                    [(lam lookup_match_48
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_48
                                                                    (delay
                                                                    [(lam voa_inner_m_24
                                                                    [(lam voa_inner_p_25
                                                                    [(lam lookup_fn_29
                                                                    [lookup_fn_29
                                                                    voa_inner_p_25])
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
                                                                    (lam lookup_lst_30
                                                                    [(lam lookup_empty_31
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_31
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_32
                                                                    [(lam lookup_key_33
                                                                    [(lam lookup_match_34
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_34
                                                                    (delay
                                                                    [(lam voa_amount_d_26
                                                                    [(builtin unIData)
                                                                    voa_amount_d_26])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_32]])
                                                                    (delay
                                                                    [(lam lookup_tail_35
                                                                    [lookup_self
                                                                    lookup_tail_35])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_30]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_33
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    NFT_DATUM]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_32]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_30]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_30]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_24]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_46]])
                                                                    (delay
                                                                    [(lam lookup_tail_49
                                                                    [lookup_self
                                                                    lookup_tail_49])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_44]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_47
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    NFT_DATUM]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_46]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_44]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_44]]))]]])
                                                                    [(builtin unMapData)
                                                                    vsa_val_14]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_57]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vsa_toflds_13]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_60]])
                                                                    [(builtin unConstrData)
                                                                    vsa_txout_12]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_63]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vsa_iflds_11]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_66]])
                                                                    [(builtin unConstrData)
                                                                    vsa_head_10]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vsa_lst_5]])]))
                                                                   [(force
                                                                    (builtin nullList))
                                                                    vsa_lst_5]])))]])
                                                      [(builtin unListData)
                                                        vsa_ins_d_1]])
                                                   [(force (builtin headList))
                                                     txfields_71]])
                                                [(force
                                                   (force (builtin sndPair)))
                                                  pair_73]])
                                             [(builtin unConstrData)
                                               SCRIPT_CONTEXT]]])
                                        [(force (builtin headList))
                                          v3_md_fields]])
                                     [(force (force (builtin sndPair)))
                                       v3_md_pair]])
                                  [(builtin unConstrData) v3_maybeDatum]])
                               [(force (builtin headList)) v3_si_tail]])
                            [(force (builtin tailList)) v3_si_fields]])
                         [(force (force (builtin sndPair))) v3_si_pair]])
                      [(builtin unConstrData) v3_scriptInfo]])
                   [(force (builtin headList)) v3_ctx_tail2]])
                [(force (builtin tailList)) v3_ctx_tail1]])
             [(force (builtin tailList)) v3_ctx_fields]])
          [(force (builtin headList)) v3_ctx_fields]])
       [(force (force (builtin sndPair))) v3_ctx_pair]])
    [(builtin unConstrData) ctx]]))