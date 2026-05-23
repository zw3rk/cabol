(program 1.0.0
(lam ctx
  [(lam D_REDEEMER
     (force
       [(force (builtin ifThenElse))
         (force
           [(force (builtin ifThenElse))
             [(builtin verifyEcdsaSecp256k1Signature)
               (con bytestring #031b84c5567b126440995d3ed5aaba0565d71e1834604819ff9c17f5e9d5dd078f)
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