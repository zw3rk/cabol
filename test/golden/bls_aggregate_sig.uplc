(program 1.0.0
(lam ctx
  [(lam BLS_REDEEMER
     (force
       [(force (builtin ifThenElse))
         (force
           [(force (builtin ifThenElse))
             [(builtin bls12_381_finalVerify)
               [(builtin bls12_381_millerLoop)
                 [(builtin bls12_381_G1_uncompress)
                   (con bytestring #97f1d3a73197d7942695638c4fa9ac0fc3688c4f9774b905a14e3a3f171bac586c55e83ff97a1aeffb3af00adb22c6bb)]
                 [(builtin bls12_381_G2_uncompress)
                   [(builtin unBData)
                     [(force (builtin headList))
                       [(force (builtin tailList))
                         [(force (force (builtin sndPair)))
                           [(builtin unConstrData) BLS_REDEEMER]]]]]]]
               [(builtin bls12_381_millerLoop)
                 [(builtin bls12_381_G1_add)
                   [(builtin bls12_381_G1_add)
                     [(builtin bls12_381_G1_uncompress)
                       (con bytestring #9560b19e72ba4cfbfbd70f9f0520266e56b66867cc121e717f9bb7c948d70f4b5ff2f887723c8cfeaad848484ff6a630)]
                     [(builtin bls12_381_G1_uncompress)
                       (con bytestring #957467ef01661798515186269581fd323fc8fd8fb05215d6944b2f2e742400c92778fe84fd1347b97f4159be4451966b)]]
                   [(builtin bls12_381_G1_uncompress)
                     (con bytestring #b5c232890a833355c7f53d6189ba790c5bf90cc1ba28b5c5e21c83b66dea2581d5c4f28ddd40ef4d57da5fdb8d0e60c4)]]
                 [(builtin bls12_381_G2_hashToGroup)
                   [(builtin unBData)
                     [(force (builtin headList))
                       [(force (force (builtin sndPair)))
                         [(builtin unConstrData) BLS_REDEEMER]]]]
                   (con bytestring #424c535f5349475f424c53313233383147325f584d443a5348412d3235365f535357555f524f5f504f505f)]]]
             (delay (con bool False))
             (delay (con bool True))])
         (delay (error))
         (delay (con unit ()))]))
    [(force (builtin headList))
      [(force (builtin tailList))
        [(force (force (builtin sndPair))) [(builtin unConstrData) ctx]]]]]))