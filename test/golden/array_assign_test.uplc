(program 1.0.0
(lam ctx
  [(lam NUMS
     [(lam lu_suffix_12
        [(lam lu_newd_13
           [(lam lu_acc_14
              (force
                [(force (builtin ifThenElse))
                  [(lam x_18
                     [(lam x_18_int_21
                        [(lam eq_result_22
                           (force
                             [(force (builtin ifThenElse))
                               eq_result_22
                               (delay (con bool False))
                               (delay (con bool True))]))
                          [(builtin equalsInteger)
                            x_18_int_21
                            (con integer 42)]])
                       [(builtin unIData) x_18]])
                    [(lam elem_25 elem_25)
                      [(force (builtin headList)) lu_acc_14]]]
                  (delay (error))
                  (delay (con unit ()))]))
             [(force (builtin mkCons)) lu_newd_13 lu_suffix_12]])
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