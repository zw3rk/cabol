(program 1.0.0
(lam ctx
  [(lam D_REDEEMER
     (force
       [(force (builtin ifThenElse))
         (force
           [(force (builtin ifThenElse))
             [(builtin verifySchnorrSecp256k1Signature)
               (con bytestring #4d4b6cd1361032ca9bd2aeb9d900aa4d45d9ead80ac9423374c451a7254d0766)
               [(builtin unBData)
                 [(force (builtin headList))
                   [(force (force (builtin sndPair)))
                     [(builtin unConstrData) D_REDEEMER]]]]
               [(builtin unBData)
                 [(force (builtin headList))
                   [(force (builtin tailList))
                     [(force (force (builtin sndPair)))
                       [(builtin unConstrData) D_REDEEMER]]]]]]
             (delay (con bool False))
             (delay (con bool True))])
         (delay (error))
         (delay (con unit ()))]))
    [(force (builtin headList))
      [(force (builtin tailList))
        [(force (force (builtin sndPair))) [(builtin unConstrData) ctx]]]]]))