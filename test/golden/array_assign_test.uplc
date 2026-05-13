(program 1.0.0
(lam ctx
  [(lam lu_head_2
     [(lam lu_tail_3
        [(lam lu_suffix_4
           [(lam lu_acc_5
              [(lam lu_acc_6
                 (force
                   [(force (builtin ifThenElse))
                     [(lam x_12
                        [(lam eq_result_15
                           (force
                             [(force (builtin ifThenElse))
                               eq_result_15
                               (delay (con bool False))
                               (delay (con bool True))]))
                          [(builtin equalsInteger) x_12 (con integer 42)]])
                       [(lam tail_17
                          [(lam elem_19 elem_19)
                            [(force (builtin headList)) tail_17]])
                         [(force (builtin tailList)) lu_acc_6]]]
                     (delay (error))
                     (delay (con unit ()))]))
                [(force (builtin mkCons)) lu_head_2 lu_acc_5]])
             [(force (builtin mkCons)) (con integer 42) lu_suffix_4]])
          [(force (builtin tailList)) lu_tail_3]])
       [(force (builtin tailList)) (con integer 0)]])
    [(force (builtin headList)) (con integer 0)]]))