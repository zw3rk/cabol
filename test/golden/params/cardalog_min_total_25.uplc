(program 1.1.0
(lam ctx_1
  [(lam l_6
     [(lam hd_2_7
        [(lam tl_2_8
           [(lam i_2_9
              [(lam hd_1_11
                 [(lam tl_1_12
                    (case
                      [(builtin lessThanEqualsInteger)
                        [(builtin unIData) (con data (I 25))]
                        [(builtin addInteger)
                          i_2_9
                          [(builtin unIData) hd_1_11]]]
                      (error)
                      (con unit ())))
                   [(force (builtin tailList)) tl_2_8]])
                [(force (builtin headList)) tl_2_8]])
             [(builtin unIData) hd_2_7]])
          [(force (builtin tailList)) l_6]])
       [(force (builtin headList)) l_6]])
    [(force (builtin mkCons))
      [(builtin iData) (con integer 20)]
      [(force (builtin mkCons))
        [(builtin iData) (con integer 10)]
        [(builtin mkNilData) (con unit ())]]]]))