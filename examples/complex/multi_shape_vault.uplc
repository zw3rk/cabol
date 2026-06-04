(program 1.1.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam VAULT_CONTEXT
           [(lam v3_ctx_tail1
              [(lam VAULT_REDEEMER
                 [(lam v3_ctx_tail2
                    [(lam v3_scriptInfo
                       [(lam v3_si_pair
                          [(lam v3_si_fields
                             [(lam v3_si_tail
                                [(lam v3_maybeDatum
                                   [(lam v3_md_pair
                                      [(lam v3_md_fields
                                         [(lam VAULT_DATUM
                                            [(lam em_pair_1
                                               [(lam em_tag_2
                                                  [(lam em_flds_3
                                                     [(lam em_iseq_103
                                                        (force
                                                          [(force
                                                             (builtin ifThenElse))
                                                            em_iseq_103
                                                            (delay
                                                              [(lam em_head_104
                                                                 [(lam TL_OWNER_PK
                                                                    [(lam em_tail_105
                                                                    [(lam em_head_106
                                                                    [(lam TL_UNLOCK_TIME
                                                                    [(lam WS_NOW
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin lessThanInteger)
                                                                    WS_NOW
                                                                    TL_UNLOCK_TIME]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam pair_173
                                                                    [(lam txfields_155
                                                                    [(lam tl_156
                                                                    [(lam tl_157
                                                                    [(lam tl_158
                                                                    [(lam tl_159
                                                                    [(lam tl_160
                                                                    [(lam tl_161
                                                                    [(lam tl_162
                                                                    [(lam tl_163
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_145
                                                                    [check_sig_145
                                                                    sig_list
                                                                    [(builtin bData)
                                                                    TL_OWNER_PK]])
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
                                                                    (lam sigs_143
                                                                    (lam pkh_144
                                                                    [(lam empty_147
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_147
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_149
                                                                    [(lam match_151
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_151
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_153
                                                                    [self
                                                                    rest_153
                                                                    pkh_144])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_143]])]))
                                                                    [(builtin equalsData)
                                                                    sig_149
                                                                    pkh_144]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_143]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_143]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_163]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_162]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_161]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_160]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_159]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_158]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_157]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_156]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_155]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_173]])
                                                                    [(builtin unConstrData)
                                                                    VAULT_CONTEXT]])]))
                                                                    [(lam vf_ctx_pair
                                                                    [(lam vf_ctx_fields
                                                                    [(lam tl_119
                                                                    [(lam tl_120
                                                                    [(lam tl_121
                                                                    [(lam tl_122
                                                                    [(lam tl_123
                                                                    [(lam tl_124
                                                                    [(lam tl_125
                                                                    [(lam vf_vr_data
                                                                    [(lam vf_vr_pair
                                                                    [(lam vf_vr_fields
                                                                    [(lam vf_lb_data
                                                                    [(lam vf_lb_pair
                                                                    [(lam vf_lb_fields
                                                                    [(lam vf_ext_data
                                                                    [(lam vf_ext_pair
                                                                    [(lam vf_ext_fields
                                                                    [(lam vf_val_data
                                                                    [(builtin unIData)
                                                                    vf_val_data])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vf_ext_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vf_ext_pair]])
                                                                    [(builtin unConstrData)
                                                                    vf_ext_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vf_lb_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vf_lb_pair]])
                                                                    [(builtin unConstrData)
                                                                    vf_lb_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vf_vr_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vf_vr_pair]])
                                                                    [(builtin unConstrData)
                                                                    vf_vr_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_125]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_124]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_123]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_122]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_121]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_120]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_119]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vf_ctx_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vf_ctx_pair]])
                                                                    [(builtin unConstrData)
                                                                    VAULT_CONTEXT]]])
                                                                    [(builtin unIData)
                                                                    em_head_106]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    em_tail_105]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    em_flds_3]])
                                                                   [(builtin unBData)
                                                                    em_head_104]])
                                                                [(force
                                                                   (builtin headList))
                                                                  em_flds_3]])
                                                            (delay
                                                              [(lam em_iseq_46
                                                                 (force
                                                                   [(force
                                                                    (builtin ifThenElse))
                                                                    em_iseq_46
                                                                    (delay
                                                                    [(lam em_head_47
                                                                    [(lam HL_RECEIVER_PK
                                                                    [(lam em_tail_48
                                                                    [(lam em_head_49
                                                                    [(lam HL_DIGEST
                                                                    [(lam ignore_96
                                                                    [(lam WS_DIGEST
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_95
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_95
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsByteString)
                                                                    WS_DIGEST
                                                                    HL_DIGEST]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam fnarg_uw_87
                                                                    [(builtin sha2_256)
                                                                    fnarg_uw_87])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    VAULT_REDEEMER]]]]]])
                                                                    [(lam pair_84
                                                                    [(lam txfields_66
                                                                    [(lam tl_67
                                                                    [(lam tl_68
                                                                    [(lam tl_69
                                                                    [(lam tl_70
                                                                    [(lam tl_71
                                                                    [(lam tl_72
                                                                    [(lam tl_73
                                                                    [(lam tl_74
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_56
                                                                    [check_sig_56
                                                                    sig_list
                                                                    [(builtin bData)
                                                                    HL_RECEIVER_PK]])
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
                                                                    (lam sigs_54
                                                                    (lam pkh_55
                                                                    [(lam empty_58
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_58
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_60
                                                                    [(lam match_62
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_62
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_64
                                                                    [self
                                                                    rest_64
                                                                    pkh_55])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_54]])]))
                                                                    [(builtin equalsData)
                                                                    sig_60
                                                                    pkh_55]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_54]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_54]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_74]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_73]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_72]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_71]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_70]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_69]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_68]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_67]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_66]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_84]])
                                                                    [(builtin unConstrData)
                                                                    VAULT_CONTEXT]]])
                                                                    [(builtin unBData)
                                                                    em_head_49]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    em_tail_48]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    em_flds_3]])
                                                                    [(builtin unBData)
                                                                    em_head_47]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    em_flds_3]])
                                                                    (delay
                                                                    [(lam em_iseq_4
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    em_iseq_4
                                                                    (delay
                                                                    [(lam em_head_5
                                                                    [(lam RV_ADMIN_PK
                                                                    [(lam pair_40
                                                                    [(lam txfields_22
                                                                    [(lam tl_23
                                                                    [(lam tl_24
                                                                    [(lam tl_25
                                                                    [(lam tl_26
                                                                    [(lam tl_27
                                                                    [(lam tl_28
                                                                    [(lam tl_29
                                                                    [(lam tl_30
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_12
                                                                    [check_sig_12
                                                                    sig_list
                                                                    [(builtin bData)
                                                                    RV_ADMIN_PK]])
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
                                                                    (lam sigs_10
                                                                    (lam pkh_11
                                                                    [(lam empty_14
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_14
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_16
                                                                    [(lam match_18
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_18
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_20
                                                                    [self
                                                                    rest_20
                                                                    pkh_11])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_10]])]))
                                                                    [(builtin equalsData)
                                                                    sig_16
                                                                    pkh_11]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_10]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_10]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_30]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_29]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_28]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_27]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_26]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_25]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_24]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_23]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_22]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_40]])
                                                                    [(builtin unConstrData)
                                                                    VAULT_CONTEXT]])
                                                                    [(builtin unBData)
                                                                    em_head_5]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    em_flds_3]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    em_tag_2
                                                                    (con integer 2)]])]))
                                                                [(builtin equalsInteger)
                                                                  em_tag_2
                                                                  (con integer 1)]])]))
                                                       [(builtin equalsInteger)
                                                         em_tag_2
                                                         (con integer 0)]])
                                                    [(force
                                                       (force
                                                         (builtin sndPair)))
                                                      em_pair_1]])
                                                 [(force
                                                    (force (builtin fstPair)))
                                                   em_pair_1]])
                                              [(builtin unConstrData)
                                                VAULT_DATUM]])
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