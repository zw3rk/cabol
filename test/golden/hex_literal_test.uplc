(program 1.0.0
[(lam f_sndPair
   (lam ctx
     (force
       [(force (builtin ifThenElse))
         (force
           [(force (builtin ifThenElse))
             [(builtin equalsByteString)
               [(builtin unBData)
                 [(force (builtin headList))
                   [f_sndPair
                     [(builtin unConstrData)
                       [(force (builtin headList))
                         [f_sndPair
                           [(builtin unConstrData)
                             [(force (builtin headList))
                               [(force (builtin tailList))
                                 [f_sndPair
                                   [(builtin unConstrData)
                                     [(force (builtin headList))
                                       [(force (builtin tailList))
                                         [(force (builtin tailList))
                                           [f_sndPair
                                             [(builtin unConstrData) ctx]]]]]]]]]]]]]]]]
               (con bytestring #000643b0)]
             (delay (con bool False))
             (delay (con bool True))])
         (delay (error))
         (delay
           (force
             [(force (builtin ifThenElse))
               [(builtin equalsByteString)
                 [(builtin sha2_256) (con bytestring #000de140)]
                 (con bytestring #e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855)]
               (delay (error))
               (delay (con unit ()))]))])))
  (force (force (builtin sndPair)))])