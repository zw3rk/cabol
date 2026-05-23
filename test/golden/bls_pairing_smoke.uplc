(program 1.0.0
[(lam f_sndPair
   (lam ctx
     [(lam BLS_REDEEMER
        (force
          [(force (builtin ifThenElse))
            (force
              [(force (builtin ifThenElse))
                [(builtin bls12_381_finalVerify)
                  [(builtin bls12_381_millerLoop)
                    [(builtin bls12_381_G1_scalarMul)
                      [(builtin unIData)
                        [(force (builtin headList))
                          [f_sndPair [(builtin unConstrData) BLS_REDEEMER]]]]
                      [(builtin bls12_381_G1_uncompress)
                        (con bytestring #97f1d3a73197d7942695638c4fa9ac0fc3688c4f9774b905a14e3a3f171bac586c55e83ff97a1aeffb3af00adb22c6bb)]]
                    [(builtin bls12_381_G2_scalarMul)
                      [(builtin unIData)
                        [(force (builtin headList))
                          [(force (builtin tailList))
                            [f_sndPair [(builtin unConstrData) BLS_REDEEMER]]]]]
                      [(builtin bls12_381_G2_uncompress)
                        (con bytestring #93e02b6052719f607dacd3a088274f65596bd0d09920b61ab5da61bbdc7f5049334cf11213945d57e5ac7d055d042b7e024aa2b2f08f0a91260805272dc51051c6e47ad4fa403b02b4510b647ae3d1770bac0326a805bbefd48056c8c121bdb8)]]]
                  [(builtin bls12_381_millerLoop)
                    [(builtin bls12_381_G1_scalarMul)
                      [(builtin unIData)
                        [(force (builtin headList))
                          [(force (builtin tailList))
                            [f_sndPair [(builtin unConstrData) BLS_REDEEMER]]]]]
                      [(builtin bls12_381_G1_uncompress)
                        (con bytestring #97f1d3a73197d7942695638c4fa9ac0fc3688c4f9774b905a14e3a3f171bac586c55e83ff97a1aeffb3af00adb22c6bb)]]
                    [(builtin bls12_381_G2_scalarMul)
                      [(builtin unIData)
                        [(force (builtin headList))
                          [f_sndPair [(builtin unConstrData) BLS_REDEEMER]]]]
                      [(builtin bls12_381_G2_uncompress)
                        (con bytestring #93e02b6052719f607dacd3a088274f65596bd0d09920b61ab5da61bbdc7f5049334cf11213945d57e5ac7d055d042b7e024aa2b2f08f0a91260805272dc51051c6e47ad4fa403b02b4510b647ae3d1770bac0326a805bbefd48056c8c121bdb8)]]]]
                (delay (con bool False))
                (delay (con bool True))])
            (delay (error))
            (delay (con unit ()))]))
       [(force (builtin headList))
         [(force (builtin tailList)) [f_sndPair [(builtin unConstrData) ctx]]]]]))
  (force (force (builtin sndPair)))])