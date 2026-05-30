(program 1.1.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam SCRIPT_CONTEXT
           [(lam v3_ctx_tail1
              [(lam TREASURY_REDEEMER
                 [(lam v3_ctx_tail2
                    [(lam v3_scriptInfo
                       [(lam v3_si_pair
                          [(lam v3_si_fields
                             [(lam v3_si_tail
                                [(lam v3_maybeDatum
                                   [(lam v3_md_pair
                                      [(lam v3_md_fields
                                         [(lam TREASURY_DATUM
                                            [(lam loop_131
                                               [loop_131
                                                 (con integer 1)
                                                 (con integer 0)])
                                              [(lam f
                                                 [(lam x [f (lam v [x x v])])
                                                   (lam x [f (lam v [x x v])])])
                                                (lam self
                                                  (lam WS_SIGNER_IDX
                                                    (lam WS_AUTH_COUNT
                                                      (force
                                                        [(force
                                                           (builtin ifThenElse))
                                                          [(builtin lessThanInteger)
                                                            (con integer 5)
                                                            WS_SIGNER_IDX]
                                                          (delay
                                                            (force
                                                              [(force
                                                                 (builtin ifThenElse))
                                                                [(builtin lessThanInteger)
                                                                  WS_AUTH_COUNT
                                                                  (con integer 1)]
                                                                (delay (error))
                                                                (delay
                                                                  [(lam ignore_124
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam cc_unwrapped_122
                                                                    [(builtin equalsInteger)
                                                                    cc_unwrapped_122
                                                                    (con integer 0)])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    TREASURY_REDEEMER]]]]]
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_105_int_109
                                                                    [(builtin lessThanInteger)
                                                                    x_105_int_109
                                                                    (con integer 1)])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    TREASURY_REDEEMER]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_111_int_115
                                                                    [(lam y_112_int_116
                                                                    [(builtin lessThanInteger)
                                                                    y_112_int_116
                                                                    x_111_int_115])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    TREASURY_DATUM]]]]]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    TREASURY_REDEEMER]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))]))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam cc_unwrapped_103
                                                                    [(builtin equalsInteger)
                                                                    cc_unwrapped_103
                                                                    (con integer 1)])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    TREASURY_REDEEMER]]]]]
                                                                    (delay
                                                                    [(lam loop_38
                                                                    [loop_38
                                                                    (con integer 1)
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
                                                                    (lam self
                                                                    (lam WS_SIGNER_IDX
                                                                    (lam WS_APPROVAL_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 5)
                                                                    WS_SIGNER_IDX]
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_126_int_129
                                                                    [(builtin lessThanInteger)
                                                                    WS_APPROVAL_COUNT
                                                                    y_126_int_129])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    TREASURY_DATUM]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam pair_93
                                                                    [(lam txfields_75
                                                                    [(lam tl_76
                                                                    [(lam tl_77
                                                                    [(lam tl_78
                                                                    [(lam tl_79
                                                                    [(lam tl_80
                                                                    [(lam tl_81
                                                                    [(lam tl_82
                                                                    [(lam tl_83
                                                                    [(lam fld_72
                                                                    [(lam fld_list_73
                                                                    [(lam check_contains_60
                                                                    [check_contains_60
                                                                    fld_list_73
                                                                    [(lam idx_find_45
                                                                    [(lam fnd_zi_57
                                                                    [idx_find_45
                                                                    [(builtin unListData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    TREASURY_DATUM]]]]
                                                                    fnd_zi_57])
                                                                    [(builtin subtractInteger)
                                                                    WS_SIGNER_IDX
                                                                    (con integer 1)]])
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
                                                                    (lam fnd_lst_46
                                                                    (lam fnd_idx_47
                                                                    [(lam fnd_iz_48
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    fnd_iz_48
                                                                    (delay
                                                                    [(force
                                                                    (builtin headList))
                                                                    fnd_lst_46])
                                                                    (delay
                                                                    [(lam fnd_t_49
                                                                    [(lam fnd_dec_50
                                                                    [self
                                                                    fnd_t_49
                                                                    fnd_dec_50])
                                                                    [(builtin subtractInteger)
                                                                    fnd_idx_47
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    fnd_lst_46]])]))
                                                                    [(builtin equalsInteger)
                                                                    fnd_idx_47
                                                                    (con integer 0)]])))]]])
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
                                                                    (lam lst_61
                                                                    (lam item_62
                                                                    [(lam is_null_68
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin equalsInteger)
                                                                    is_null_68
                                                                    (con integer 0)]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    [(lam head_69
                                                                    [(lam is_eq_70
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    is_eq_70
                                                                    (delay
                                                                    (con bool True))
                                                                    (delay
                                                                    [(lam tail_71
                                                                    [self
                                                                    tail_71
                                                                    item_62])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lst_61]])]))
                                                                    [(builtin equalsData)
                                                                    head_69
                                                                    item_62]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lst_61]])]))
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
                                                                    lst_61
                                                                    (con integer 0)]])))]])
                                                                    [(builtin unListData)
                                                                    fld_72]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_83]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_82]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_81]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_80]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_79]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_78]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_77]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_76]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_75]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_93]])
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_CONTEXT]]
                                                                    (delay
                                                                    [(lam add_result_97
                                                                    [(lam WS_SIGNER_IDX
                                                                    [self
                                                                    WS_SIGNER_IDX
                                                                    add_result_97])
                                                                    [(builtin addInteger)
                                                                    WS_SIGNER_IDX
                                                                    (con integer 1)]])
                                                                    [(builtin addInteger)
                                                                    WS_APPROVAL_COUNT
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam WS_SIGNER_IDX
                                                                    [self
                                                                    WS_SIGNER_IDX
                                                                    WS_APPROVAL_COUNT])
                                                                    [(builtin addInteger)
                                                                    WS_SIGNER_IDX
                                                                    (con integer 1)]])]))]))))]])
                                                                    (delay
                                                                    (error))]))]))
                                                                    [(lam pair_35
                                                                    [(lam txfields_17
                                                                    [(lam tl_18
                                                                    [(lam tl_19
                                                                    [(lam tl_20
                                                                    [(lam tl_21
                                                                    [(lam tl_22
                                                                    [(lam tl_23
                                                                    [(lam tl_24
                                                                    [(lam tl_25
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_7
                                                                    [check_sig_7
                                                                    sig_list
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    TREASURY_REDEEMER]]]]]])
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
                                                                    (lam sigs_5
                                                                    (lam pkh_6
                                                                    [(lam empty_9
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_9
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_11
                                                                    [(lam match_13
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_13
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_15
                                                                    [self
                                                                    rest_15
                                                                    pkh_6])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_5]])]))
                                                                    [(builtin equalsData)
                                                                    sig_11
                                                                    pkh_6]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_5]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_5]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_25]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_24]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_23]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_22]])
                                                                    [(force
                                                                    (builtin tailList))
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
                                                                    txfields_17]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_35]])
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_CONTEXT]]])]))
                                                          (delay
                                                            (force
                                                              [(force
                                                                 (builtin ifThenElse))
                                                                [(lam x_136
                                                                   [(lam x_136_bs_140
                                                                    [(lam y_137_bs_141
                                                                    [(builtin equalsByteString)
                                                                    x_136_bs_140
                                                                    y_137_bs_141])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    TREASURY_REDEEMER]]]]]]])
                                                                    [(builtin unBData)
                                                                    x_136]])
                                                                  [(lam idx_find_146
                                                                    [(lam fnd_zi_158
                                                                    [idx_find_146
                                                                    [(builtin unListData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    TREASURY_DATUM]]]]
                                                                    fnd_zi_158])
                                                                    [(builtin subtractInteger)
                                                                    WS_SIGNER_IDX
                                                                    (con integer 1)]])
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
                                                                    (lam fnd_lst_147
                                                                    (lam fnd_idx_148
                                                                    [(lam fnd_iz_149
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    fnd_iz_149
                                                                    (delay
                                                                    [(force
                                                                    (builtin headList))
                                                                    fnd_lst_147])
                                                                    (delay
                                                                    [(lam fnd_t_150
                                                                    [(lam fnd_dec_151
                                                                    [self
                                                                    fnd_t_150
                                                                    fnd_dec_151])
                                                                    [(builtin subtractInteger)
                                                                    fnd_idx_148
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    fnd_lst_147]])]))
                                                                    [(builtin equalsInteger)
                                                                    fnd_idx_148
                                                                    (con integer 0)]])))]]]
                                                                (delay
                                                                  [(lam add_result_162
                                                                    [(lam WS_SIGNER_IDX
                                                                    [self
                                                                    WS_SIGNER_IDX
                                                                    add_result_162])
                                                                    [(builtin addInteger)
                                                                    WS_SIGNER_IDX
                                                                    (con integer 1)]])
                                                                    [(builtin addInteger)
                                                                    WS_AUTH_COUNT
                                                                    (con integer 1)]])
                                                                (delay
                                                                  [(lam WS_SIGNER_IDX
                                                                    [self
                                                                    WS_SIGNER_IDX
                                                                    WS_AUTH_COUNT])
                                                                    [(builtin addInteger)
                                                                    WS_SIGNER_IDX
                                                                    (con integer 1)]])]))]))))]])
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
                [(force (builtin headList)) v3_ctx_tail1]])
             [(force (builtin tailList)) v3_ctx_fields]])
          [(force (builtin headList)) v3_ctx_fields]])
       [(force (force (builtin sndPair))) v3_ctx_pair]])
    [(builtin unConstrData) ctx]]))