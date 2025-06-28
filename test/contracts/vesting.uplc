(program 1.0.0
(lam VESTING_DATUM
  (lam VESTING_REDEEMER
    (lam VESTING_CONTEXT
      [(lam y
         [(lam x
            (force
              [(builtin ifThenElse) x (delay (con unit ())) (delay (error))]))
           [(builtin lessThanInteger)
             [(builtin headList)
               [(builtin tailList)
                 [(builtin sndPair) [(builtin unConstrData) VESTING_DATUM]]]]
             [(builtin headList) VESTING_CONTEXT]]])
        [(builtin verifyEd25519Signature)
          [(builtin headList)
            [(builtin sndPair) [(builtin unConstrData) VESTING_DATUM]]]]]))))