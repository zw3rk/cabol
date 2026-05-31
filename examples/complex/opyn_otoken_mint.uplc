(program 1.1.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam OTOKEN_CONTEXT
           [(lam POSITION_SCRIPT
              [(lam WS_POSITION_IN_COUNT
                 (force
                   [(force (builtin ifThenElse))
                     [(builtin lessThanInteger)
                       WS_POSITION_IN_COUNT
                       (con integer 1)]
                     (delay (error))
                     (delay (con unit ()))]))
                [(lam pair_56
                   [(lam txfields_54
                      [(lam cti_ins_d_1
                         [(lam cti_ins_l_2
                            [(lam cti_walker_3
                               [cti_walker_3 cti_ins_l_2 (con integer 0)])
                              [(lam f
                                 [(lam x [f (lam v [x x v])])
                                   (lam x [f (lam v [x x v])])])
                                (lam cti_self_4
                                  (lam cti_lst_5
                                    (lam cti_acc_6
                                      [(lam cti_empty_22
                                         (force
                                           [(force (builtin ifThenElse))
                                             cti_empty_22
                                             (delay cti_acc_6)
                                             (delay
                                               [(lam cti_head_9
                                                  [(lam pair_49
                                                     [(lam cti_iflds_10
                                                        [(lam tl_46
                                                           [(lam cti_txout_11
                                                              [(lam pair_43
                                                                 [(lam cti_toflds_12
                                                                    [(lam cti_addr_13
                                                                    [(lam pair_39
                                                                    [(lam cti_aflds_14
                                                                    [(lam cti_cred_15
                                                                    [(lam cti_cpair_16
                                                                    [(lam cti_ctag_17
                                                                    [(lam cti_isscr_23
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cti_isscr_23
                                                                    (delay
                                                                    [(lam cti_cflds_18
                                                                    [(lam cti_hash_19
                                                                    [(lam cti_hashe_24
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cti_hashe_24
                                                                    (delay
                                                                    [(lam cti_acc1_20
                                                                    [(lam cti_tail_21
                                                                    [cti_self_4
                                                                    cti_tail_21
                                                                    cti_acc1_20])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cti_lst_5]])
                                                                    [(builtin addInteger)
                                                                    cti_acc_6
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cti_tail_21
                                                                    [cti_self_4
                                                                    cti_tail_21
                                                                    cti_acc_6])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cti_lst_5]])]))
                                                                    [(builtin equalsData)
                                                                    cti_hash_19
                                                                    POSITION_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cti_cflds_18]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cti_cpair_16]])
                                                                    (delay
                                                                    [(lam cti_tail_21
                                                                    [cti_self_4
                                                                    cti_tail_21
                                                                    cti_acc_6])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cti_lst_5]])]))
                                                                    [(builtin equalsInteger)
                                                                    cti_ctag_17
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cti_cpair_16]])
                                                                    [(builtin unConstrData)
                                                                    cti_cred_15]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cti_aflds_14]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_39]])
                                                                    [(builtin unConstrData)
                                                                    cti_addr_13]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cti_toflds_12]])
                                                                   [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_43]])
                                                                [(builtin unConstrData)
                                                                  cti_txout_11]])
                                                             [(force
                                                                (builtin headList))
                                                               tl_46]])
                                                          [(force
                                                             (builtin tailList))
                                                            cti_iflds_10]])
                                                       [(force
                                                          (force
                                                            (builtin sndPair)))
                                                         pair_49]])
                                                    [(builtin unConstrData)
                                                      cti_head_9]])
                                                 [(force (builtin headList))
                                                   cti_lst_5]])]))
                                        [(force (builtin nullList)) cti_lst_5]])))]])
                           [(builtin unListData) cti_ins_d_1]])
                        [(force (builtin headList)) txfields_54]])
                     [(force (force (builtin sndPair))) pair_56]])
                  [(builtin unConstrData) OTOKEN_CONTEXT]]])
             [(builtin bData)
               (con bytestring #abababababababababababababababababababababcafe55555555)]])
          [(force (builtin headList)) v3_ctx_fields]])
       [(force (force (builtin sndPair))) v3_ctx_pair]])
    [(builtin unConstrData) ctx]]))