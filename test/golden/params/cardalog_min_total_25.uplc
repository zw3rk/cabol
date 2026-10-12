(program 1.1.0
(lam ctx_1
  [(lam l_126
     [(lam hd_2_127
        [(lam tl_2_128
           [(lam i_2_129
              [(lam hd_1_131
                 [(lam tl_1_132
                    (force
                      [(force (builtin ifThenElse))
                        [(builtin lessThanEqualsInteger)
                          [(builtin unIData) (con data (i 25))]
                          [(builtin addInteger)
                            i_2_129
                            [(builtin unIData) hd_1_131]]]
                        (delay (con unit ()))
                        (delay (error))]))
                   [(force (builtin tailList)) tl_2_128]])
                [(force (builtin headList)) tl_2_128]])
             [(builtin unIData) hd_2_127]])
          [(force (builtin tailList)) l_126]])
       [(force (builtin headList)) l_126]])
    [(force (builtin mkCons))
      [(builtin iData) (con integer 20)]
      [(force (builtin mkCons))
        [(builtin iData) (con integer 10)]
        [(builtin mkNilData) (con unit ())]]]]))