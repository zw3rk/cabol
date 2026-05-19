(program 1.0.0
[(lam f_sndPair
   (lam ctx
     (force
       [(force (builtin ifThenElse))
         [(builtin equalsData)
           [(force (builtin headList))
             [f_sndPair
               [(builtin unConstrData)
                 [(force (builtin headList))
                   [(force (builtin tailList))
                     [(force (builtin tailList))
                       [f_sndPair
                         [(builtin unConstrData)
                           [(force (builtin headList))
                             [(builtin unListData)
                               [(force (builtin headList))
                                 [(force (builtin tailList))
                                   [(force (builtin tailList))
                                     [f_sndPair
                                       [(builtin unConstrData)
                                         [(force (builtin headList))
                                           [f_sndPair
                                             [(builtin unConstrData) ctx]]]]]]]]]]]]]]]]]]
           [(builtin constrData)
             (con integer 0)
             [(force (builtin mkCons))
               [(builtin bData)
                 (con bytestring #61626364616263646162636461626364616263646162636461626364)]
               [(force (builtin mkCons))
                 [(builtin iData) (con integer 1000000)]
                 [(force (builtin mkCons))
                   [(builtin iData) (con integer 9999999)]
                   [(builtin mkNilData) (con unit ())]]]]]]
         (delay (con unit ()))
         (delay (error))])))
  (force (force (builtin sndPair)))])