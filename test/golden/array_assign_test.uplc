(program 1.0.0
(lam ctx
  [(lam NUMS
     [(lam lu_head_12
        [(lam lu_tail_13
           [(lam lu_suffix_14
              [(lam lu_newd_15
                 [(lam lu_acc_16
                    [(lam lu_acc_17
                       (force
                         [(force (builtin ifThenElse))
                           [(lam x_24
                              [(lam x_24_int_27
                                 [(lam eq_result_28
                                    (force
                                      [(force (builtin ifThenElse))
                                        eq_result_28
                                        (delay (con bool False))
                                        (delay (con bool True))]))
                                   [(builtin equalsInteger)
                                     x_24_int_27
                                     (con integer 42)]])
                                [(builtin unIData) x_24]])
                             [(lam tail_31
                                [(lam elem_33 elem_33)
                                  [(force (builtin headList)) tail_31]])
                               [(force (builtin tailList)) lu_acc_17]]]
                           (delay (error))
                           (delay (con unit ()))]))
                      [(force (builtin mkCons)) lu_head_12 lu_acc_16]])
                   [(force (builtin mkCons)) lu_newd_15 lu_suffix_14]])
                [(builtin iData) (con integer 42)]])
             [(force (builtin tailList)) lu_tail_13]])
          [(force (builtin tailList)) NUMS]])
       [(force (builtin headList)) NUMS]])
    [(lam wsl_nil_1
       [(lam wsl_elem_2
          [(lam wsl_cons_3
             [(lam wsl_cons_4 [(force (builtin mkCons)) wsl_elem_2 wsl_cons_4])
               [(force (builtin mkCons)) wsl_elem_2 wsl_cons_3]])
            [(force (builtin mkCons)) wsl_elem_2 wsl_nil_1]])
         [(builtin iData) (con integer 0)]])
      [(builtin mkNilData) (con unit ())]]]))