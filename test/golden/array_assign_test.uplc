(program 1.0.0
(lam ctx
  [(lam NUMS
     [(lam lu_suffix_22
        [(lam lu_newd_23
           [(lam lu_acc_24
              (force
                [(force (builtin ifThenElse))
                  [(lam x_28
                     [(lam x_28_int_31
                        [(lam eq_result_32
                           (force
                             [(force (builtin ifThenElse))
                               eq_result_32
                               (delay (con bool False))
                               (delay (con bool True))]))
                          [(builtin equalsInteger)
                            x_28_int_31
                            (con integer 42)]])
                       [(builtin unIData) x_28]])
                    [(lam elem_35 elem_35)
                      [(force (builtin headList)) lu_acc_24]]]
                  (delay (error))
                  (delay (con unit ()))]))
             [(force (builtin mkCons)) lu_newd_23 lu_suffix_22]])
          [(builtin iData) (con integer 42)]])
       [(force (builtin tailList)) NUMS]])
    [(lam wsl_nil_1
       [(lam wsl_elem_2
          [(lam wsl_cons_3
             [(lam wsl_cons_4 [(force (builtin mkCons)) wsl_elem_2 wsl_cons_4])
               [(force (builtin mkCons)) wsl_elem_2 wsl_cons_3]])
            [(force (builtin mkCons)) wsl_elem_2 wsl_nil_1]])
         [(builtin iData) (con integer 0)]])
      [(builtin mkNilData) (con unit ())]]]))