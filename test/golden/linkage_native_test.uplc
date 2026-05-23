(program 1.0.0
[(lam f_headList
   [(lam f_sndPair
      (lam ctx
        [(lam v3_ctx_tail1
           (force
             [(force (builtin ifThenElse))
               (force
                 [(force (builtin ifThenElse))
                   [(builtin equalsByteString)
                     [(builtin sha2_256)
                       [(builtin unBData)
                         [f_headList
                           [f_sndPair
                             [(builtin unConstrData) [f_headList v3_ctx_tail1]]]]]]
                     [(builtin unBData)
                       [f_headList
                         [f_sndPair
                           [(builtin unConstrData)
                             [f_headList
                               [f_sndPair
                                 [(builtin unConstrData)
                                   [f_headList
                                     [(force (builtin tailList))
                                       [f_sndPair
                                         [(builtin unConstrData)
                                           [f_headList
                                             [(force (builtin tailList))
                                               v3_ctx_tail1]]]]]]]]]]]]]]
                   (delay (con bool False))
                   (delay (con bool True))])
               (delay (error))
               (delay (con unit ()))]))
          [(force (builtin tailList)) [f_sndPair [(builtin unConstrData) ctx]]]]))
     (force (force (builtin sndPair)))])
  (force (builtin headList))])