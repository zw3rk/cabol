(program 1.1.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam PROP_CONTEXT
           [(lam v3_ctx_tail1
              [(lam PROP_REDEEMER
                 [(lam v3_ctx_tail2
                    [(lam v3_scriptInfo
                       [(lam v3_prop_pair
                          [(lam v3_prop_fields
                             [(lam v3_prop_tail
                                [(lam CURRENT_PROPOSAL
                                   [(lam ignore_107
                                      [(lam dct_pair_34
                                         [(lam dct_tag_35
                                            (force
                                              [(force (builtin ifThenElse))
                                                [(lam eq_result_42
                                                   (force
                                                     [(force
                                                        (builtin ifThenElse))
                                                       eq_result_42
                                                       (delay (con bool False))
                                                       (delay (con bool True))]))
                                                  [(builtin equalsInteger)
                                                    dct_tag_35
                                                    (con integer 0)]]
                                                (delay (error))
                                                (delay
                                                  [(lam dcf_pair_43
                                                     [(lam dcf_flds_44
                                                        [(lam dcf_head_45
                                                           [(lam dcf_unwrap_46
                                                              (force
                                                                [(force
                                                                   (builtin ifThenElse))
                                                                  [(builtin lessThanInteger)
                                                                    dcf_unwrap_46
                                                                    (con integer 1000000)]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam dcfd_pair_55
                                                                    [(lam dcfd_flds_56
                                                                    [(lam dcfd_tail_57
                                                                    [(lam dcfd_tail_58
                                                                    [(lam dcfd_head_59
                                                                    [(lam dct_pair_65
                                                                    [(lam dct_tag_66
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_73
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_73
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    dct_tag_66
                                                                    (con integer 2)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam dcfd_pair_74
                                                                    [(lam dcfd_flds_75
                                                                    [(lam dcfd_head_76
                                                                    [(lam mloop_90
                                                                    [(lam mentries_92
                                                                    [mloop_90
                                                                    mentries_92
                                                                    (con integer 0)])
                                                                    [(builtin unMapData)
                                                                    dcfd_head_76]])
                                                                    [(lam f
                                                                    [(lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])
                                                                    (lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])])
                                                                    (lam self
                                                                    (lam mlst_91
                                                                    (lam WS_TOTAL
                                                                    [(lam mempty_96
                                                                    [(lam miszero_97
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    miszero_97
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 5000000)
                                                                    WS_TOTAL]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    (delay
                                                                    [(lam mhead_93
                                                                    [(lam mraw_v_95
                                                                    [(lam WS_AMOUNT
                                                                    [(lam mtail
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 1000000)
                                                                    WS_AMOUNT]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam add_result_89
                                                                    [self
                                                                    mtail
                                                                    add_result_89])
                                                                    [(builtin addInteger)
                                                                    WS_TOTAL
                                                                    WS_AMOUNT]])]))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    mlst_91]])
                                                                    [(builtin unIData)
                                                                    mraw_v_95]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    mhead_93]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    mlst_91]])]))
                                                                    [(builtin equalsInteger)
                                                                    mempty_96
                                                                    (con integer 0)]])
                                                                    [(lam f
                                                                    [(lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])
                                                                    (lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])])
                                                                    (lam length_rec
                                                                    (lam lst
                                                                    (lam acc
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lst]
                                                                    (delay acc)
                                                                    (delay
                                                                    [length_rec
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lst]
                                                                    [(builtin addInteger)
                                                                    acc
                                                                    (con integer 1)]])]))))
                                                                    mlst_91
                                                                    (con integer 0)]])))]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dcfd_flds_75]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dcfd_pair_74]])
                                                                    [(builtin unConstrData)
                                                                    dcfd_head_59]])]))
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    dct_pair_65]])
                                                                    [(builtin unConstrData)
                                                                    dcfd_head_59]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dcfd_tail_58]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    dcfd_tail_57]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    dcfd_flds_56]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dcfd_pair_55]])
                                                                    [(builtin unConstrData)
                                                                    CURRENT_PROPOSAL]])]))
                                                             [(builtin unIData)
                                                               dcf_head_45]])
                                                          [(force
                                                             (builtin headList))
                                                            dcf_flds_44]])
                                                       [(force
                                                          (force
                                                            (builtin sndPair)))
                                                         dcf_pair_43]])
                                                    [(builtin unConstrData)
                                                      CURRENT_PROPOSAL]])]))
                                           [(force (force (builtin fstPair)))
                                             dct_pair_34]])
                                        [(builtin unConstrData)
                                          CURRENT_PROPOSAL]])
                                     [(lam pair_31
                                        [(lam txfields_13
                                           [(lam tl_14
                                              [(lam tl_15
                                                 [(lam tl_16
                                                    [(lam tl_17
                                                       [(lam tl_18
                                                          [(lam tl_19
                                                             [(lam tl_20
                                                                [(lam tl_21
                                                                   [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_3
                                                                    [check_sig_3
                                                                    sig_list
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PROP_REDEEMER]]]])
                                                                    [(lam f
                                                                    [(lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])
                                                                    (lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])])
                                                                    (lam self
                                                                    (lam sigs_1
                                                                    (lam pkh_2
                                                                    [(lam empty_5
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_5
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_7
                                                                    [(lam match_9
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_9
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_11
                                                                    [self
                                                                    rest_11
                                                                    pkh_2])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_1]])]))
                                                                    [(builtin equalsData)
                                                                    sig_7
                                                                    pkh_2]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_1]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_1]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_21]])
                                                                  [(force
                                                                    (builtin tailList))
                                                                    tl_20]])
                                                               [(force
                                                                  (builtin tailList))
                                                                 tl_19]])
                                                            [(force
                                                               (builtin tailList))
                                                              tl_18]])
                                                         [(force
                                                            (builtin tailList))
                                                           tl_17]])
                                                      [(force
                                                         (builtin tailList))
                                                        tl_16]])
                                                   [(force (builtin tailList))
                                                     tl_15]])
                                                [(force (builtin tailList))
                                                  tl_14]])
                                             [(force (builtin tailList))
                                               txfields_13]])
                                          [(force (force (builtin sndPair)))
                                            pair_31]])
                                       [(builtin unConstrData) PROP_CONTEXT]]])
                                  [(force (builtin headList)) v3_prop_tail]])
                               [(force (builtin tailList)) v3_prop_fields]])
                            [(force (force (builtin sndPair))) v3_prop_pair]])
                         [(builtin unConstrData) v3_scriptInfo]])
                      [(force (builtin headList)) v3_ctx_tail2]])
                   [(force (builtin tailList)) v3_ctx_tail1]])
                [(force (builtin headList)) v3_ctx_tail1]])
             [(force (builtin tailList)) v3_ctx_fields]])
          [(force (builtin headList)) v3_ctx_fields]])
       [(force (force (builtin sndPair))) v3_ctx_pair]])
    [(builtin unConstrData) ctx]]))