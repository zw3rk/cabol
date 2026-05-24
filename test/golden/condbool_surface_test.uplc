(program 1.0.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam v3_ctx_tail1
           [(lam D_REDEEMER
              (force
                [(force (builtin ifThenElse))
                  [(lam fnarg_uw_1
                     [(lam fnarg_uw_2
                        [(builtin verifyEd25519Signature)
                          (con bytestring #677a74d964e4a84ffa5025a8b5537b5c4a37ad6d146e854783ac734684a207c4)
                          fnarg_uw_1
                          fnarg_uw_2])
                       [(builtin unBData)
                         [(force (builtin headList))
                           [(force (builtin tailList))
                             [(force (force (builtin sndPair)))
                               [(builtin unConstrData) D_REDEEMER]]]]]])
                    [(builtin unBData)
                      [(force (builtin headList))
                        [(force (force (builtin sndPair)))
                          [(builtin unConstrData) D_REDEEMER]]]]]
                  (delay
                    (force
                      [(force (builtin ifThenElse))
                        [(lam not_result_13
                           (force
                             [(force (builtin ifThenElse))
                               not_result_13
                               (delay (con bool False))
                               (delay (con bool True))]))
                          [(lam fnarg_uw_7
                             [(lam fnarg_uw_8
                                [(builtin verifyEd25519Signature)
                                  (con bytestring #677a74d964e4a84ffa5025a8b5537b5c4a37ad6d146e854783ac734684a207c4)
                                  fnarg_uw_7
                                  fnarg_uw_8])
                               [(builtin unBData)
                                 [(force (builtin headList))
                                   [(force (builtin tailList))
                                     [(force (force (builtin sndPair)))
                                       [(builtin unConstrData) D_REDEEMER]]]]]])
                            [(builtin unBData)
                              [(force (builtin headList))
                                [(force (force (builtin sndPair)))
                                  [(builtin unConstrData) D_REDEEMER]]]]]]
                        (delay (error))
                        (delay
                          (force
                            [(force (builtin ifThenElse))
                              [(lam boolneg_20
                                 (force
                                   [(force (builtin ifThenElse))
                                     boolneg_20
                                     (delay (con bool False))
                                     (delay (con bool True))]))
                                [(lam fnarg_uw_14
                                   [(lam fnarg_uw_15
                                      [(builtin verifyEd25519Signature)
                                        (con bytestring #677a74d964e4a84ffa5025a8b5537b5c4a37ad6d146e854783ac734684a207c4)
                                        fnarg_uw_14
                                        fnarg_uw_15])
                                     [(builtin unBData)
                                       [(force (builtin headList))
                                         [(force (builtin tailList))
                                           [(force (force (builtin sndPair)))
                                             [(builtin unConstrData)
                                               D_REDEEMER]]]]]])
                                  [(builtin unBData)
                                    [(force (builtin headList))
                                      [(force (force (builtin sndPair)))
                                        [(builtin unConstrData) D_REDEEMER]]]]]]
                              (delay (error))
                              (delay (con unit ()))]))]))
                  (delay (error))]))
             [(force (builtin headList)) v3_ctx_tail1]])
          [(force (builtin tailList)) v3_ctx_fields]])
       [(force (force (builtin sndPair))) v3_ctx_pair]])
    [(builtin unConstrData) ctx]]))