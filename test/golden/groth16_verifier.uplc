(program 1.0.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam v3_ctx_tail1
           [(lam GROTH_REDEEMER
              (force
                [(force (builtin ifThenElse))
                  [(lam boolneg_62
                     (force
                       [(force (builtin ifThenElse))
                         boolneg_62
                         (delay (con bool False))
                         (delay (con bool True))]))
                    [(lam fnarg_58
                       [(lam fnarg_59
                          [(builtin bls12_381_finalVerify) fnarg_58 fnarg_59])
                         [(lam fnarg_54
                            [(lam fnarg_55
                               [(builtin bls12_381_mulMlResult)
                                 fnarg_54
                                 fnarg_55])
                              [(lam fnarg_50
                                 [(lam fnarg_51
                                    [(builtin bls12_381_mulMlResult)
                                      fnarg_50
                                      fnarg_51])
                                   [(lam fnarg_46
                                      [(lam fnarg_47
                                         [(builtin bls12_381_millerLoop)
                                           fnarg_46
                                           fnarg_47])
                                        [(builtin bls12_381_G2_uncompress)
                                          (con bytestring #8d0273f6bf31ed37c3b8d68083ec3d8e20b5f2cc170fa24b9b5be35b34ed013f9a921f1cad1644d4bdb14674247234c8049cd1dbb2d2c3581e54c088135fef36505a6823d61b859437bfc79b617030dc8b40e32bad1fa85b9c0f368af6d38d3c)]])
                                     [(lam fnarg_uw_40
                                        [(builtin bls12_381_G1_uncompress)
                                          fnarg_uw_40])
                                       [(builtin unBData)
                                         [(force (builtin headList))
                                           [(force (builtin tailList))
                                             [(force (builtin tailList))
                                               [(force (builtin tailList))
                                                 [(force
                                                    (force (builtin sndPair)))
                                                   [(builtin unConstrData)
                                                     GROTH_REDEEMER]]]]]]]]]])
                                [(lam fnarg_36
                                   [(lam fnarg_37
                                      [(builtin bls12_381_millerLoop)
                                        fnarg_36
                                        fnarg_37])
                                     [(builtin bls12_381_G2_uncompress)
                                       (con bytestring #89380275bbc8e5dcea7dc4dd7e0550ff2ac480905396eda55062650f8d251c96eb480673937cc6d9d6a44aaa56ca66dc122915c824a0857e2ee414a3dccb23ae691ae54329781315a0c75df1c04d6d7a50a030fc866f09d516020ef82324afae)]])
                                  [(lam fnarg_30
                                     [(lam fnarg_31
                                        [(builtin bls12_381_G1_add)
                                          fnarg_30
                                          fnarg_31])
                                       [(lam fnarg_uw_25
                                          [(lam fnarg_26
                                             [(builtin bls12_381_G1_scalarMul)
                                               fnarg_uw_25
                                               fnarg_26])
                                            [(builtin bls12_381_G1_uncompress)
                                              (con bytestring #ac9b60d5afcbd5663a8a44b7c5a02f19e9a77ab0a35bd65809bb5c67ec582c897feb04decc694b13e08587f3ff9b5b60)]])
                                         [(builtin unIData)
                                           [(force (builtin headList))
                                             [(force (force (builtin sndPair)))
                                               [(builtin unConstrData)
                                                 GROTH_REDEEMER]]]]]])
                                    [(builtin bls12_381_G1_uncompress)
                                      (con bytestring #a572cbea904d67468808c8eb50a9450c9721db309128012543902d0ac358a62ae28f75bb8f1c7c42c39a8c5529bf0f4e)]]]]])
                           [(lam fnarg_17
                              [(lam fnarg_18
                                 [(builtin bls12_381_millerLoop)
                                   fnarg_17
                                   fnarg_18])
                                [(builtin bls12_381_G2_uncompress)
                                  (con bytestring #93e02b6052719f607dacd3a088274f65596bd0d09920b61ab5da61bbdc7f5049334cf11213945d57e5ac7d055d042b7e024aa2b2f08f0a91260805272dc51051c6e47ad4fa403b02b4510b647ae3d1770bac0326a805bbefd48056c8c121bdb8)]])
                             [(builtin bls12_381_G1_uncompress)
                               (con bytestring #97f1d3a73197d7942695638c4fa9ac0fc3688c4f9774b905a14e3a3f171bac586c55e83ff97a1aeffb3af00adb22c6bb)]]]])
                      [(lam fnarg_9
                         [(lam fnarg_10
                            [(builtin bls12_381_millerLoop) fnarg_9 fnarg_10])
                           [(lam fnarg_uw_5
                              [(builtin bls12_381_G2_uncompress) fnarg_uw_5])
                             [(builtin unBData)
                               [(force (builtin headList))
                                 [(force (builtin tailList))
                                   [(force (builtin tailList))
                                     [(force (force (builtin sndPair)))
                                       [(builtin unConstrData) GROTH_REDEEMER]]]]]]]])
                        [(lam fnarg_uw_1
                           [(builtin bls12_381_G1_uncompress) fnarg_uw_1])
                          [(builtin unBData)
                            [(force (builtin headList))
                              [(force (builtin tailList))
                                [(force (force (builtin sndPair)))
                                  [(builtin unConstrData) GROTH_REDEEMER]]]]]]]]]
                  (delay (error))
                  (delay (con unit ()))]))
             [(force (builtin headList)) v3_ctx_tail1]])
          [(force (builtin tailList)) v3_ctx_fields]])
       [(force (force (builtin sndPair))) v3_ctx_pair]])
    [(builtin unConstrData) ctx]]))