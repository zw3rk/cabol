(program 1.0.0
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
                                            [(lam ignore_94
                                               [(lam ignore_93 (con unit ()))
                                                 (force
                                                   [(force
                                                      (builtin ifThenElse))
                                                     [(builtin equalsInteger)
                                                       [(force
                                                          (builtin headList))
                                                         [(force
                                                            (force
                                                              (builtin sndPair)))
                                                           [(builtin unConstrData)
                                                             TREASURY_REDEEMER]]]
                                                       (con string "WITHDRAW")]
                                                     (delay
                                                       [(lam ignore_91
                                                          (force
                                                            [(force
                                                               (builtin ifThenElse))
                                                              [(lam x_84_int_87
                                                                 [(lam y_85_int_88
                                                                    [(builtin lessThanInteger)
                                                                    y_85_int_88
                                                                    x_84_int_87])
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
                                                              (delay (error))
                                                              (delay
                                                                (con unit ()))]))
                                                         (force
                                                           [(force
                                                              (builtin ifThenElse))
                                                             [(lam x_79_int_82
                                                                [(builtin lessThanInteger)
                                                                  x_79_int_82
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
                                                             (delay (error))
                                                             (delay
                                                               (con unit ()))])])
                                                     (delay
                                                       (force
                                                         [(force
                                                            (builtin ifThenElse))
                                                           [(builtin equalsInteger)
                                                             [(force
                                                                (builtin headList))
                                                               [(force
                                                                  (force
                                                                    (builtin sndPair)))
                                                                 [(builtin unConstrData)
                                                                   TREASURY_REDEEMER]]]
                                                             (con string "APPROVE")]
                                                           (delay
                                                             (force
                                                               [(force
                                                                  (builtin ifThenElse))
                                                                 [(lam y_74_int_76
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    y_74_int_76])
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
                                                           (delay (error))]))])])
                                              [(lam pair_44
                                                 [(lam txfields_26
                                                    [(lam tl_27
                                                       [(lam tl_28
                                                          [(lam tl_29
                                                             [(lam tl_30
                                                                [(lam tl_31
                                                                   [(lam tl_32
                                                                    [(lam tl_33
                                                                    [(lam tl_34
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_16
                                                                    [check_sig_16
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
                                                                    (lam sigs_14
                                                                    (lam pkh_15
                                                                    [(lam empty_18
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_18
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_20
                                                                    [(lam match_22
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_22
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_24
                                                                    [self
                                                                    rest_24
                                                                    pkh_15])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_14]])]))
                                                                    [(builtin equalsData)
                                                                    sig_20
                                                                    pkh_15]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_14]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_14]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_34]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_33]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_32]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_31]])
                                                                  [(force
                                                                    (builtin tailList))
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
                                                        txfields_26]])
                                                   [(force
                                                      (force (builtin sndPair)))
                                                     pair_44]])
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
                [(force (builtin headList)) v3_ctx_tail1]])
             [(force (builtin tailList)) v3_ctx_fields]])
          [(force (builtin headList)) v3_ctx_fields]])
       [(force (force (builtin sndPair))) v3_ctx_pair]])
    [(builtin unConstrData) ctx]]))