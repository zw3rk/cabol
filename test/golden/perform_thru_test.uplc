(program 1.0.0
(lam ctx
  [(lam add_result_6
     [(lam add_result_4
        [(lam add_result_2
           (force
             [(force (builtin ifThenElse))
               [(lam eq_result_10
                  (force
                    [(force (builtin ifThenElse))
                      eq_result_10
                      (delay (con bool False))
                      (delay (con bool True))]))
                 [(builtin equalsInteger) add_result_2 (con integer 6)]]
               (delay (error))
               (delay (con unit ()))]))
          [(builtin addInteger) add_result_4 (con integer 3)]])
       [(builtin addInteger) add_result_6 (con integer 2)]])
    [(builtin addInteger) (con integer 0) (con integer 1)]]))