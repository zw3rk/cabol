(program 1.0.0
(lam ctx
  [(lam add_result_3
     [(lam add_result_5
        [(lam add_result_3
           [(lam add_result_5
              (force
                [(force (builtin ifThenElse))
                  [(lam eq_result_9
                     (force
                       [(force (builtin ifThenElse))
                         eq_result_9
                         (delay (con bool False))
                         (delay (con bool True))]))
                    [(builtin equalsInteger) add_result_5 (con integer 4)]]
                  (delay (error))
                  (delay (con unit ()))]))
             [(builtin addInteger) add_result_3 (con integer 1)]])
          [(builtin addInteger) add_result_5 (con integer 1)]])
       [(builtin addInteger) add_result_3 (con integer 1)]])
    [(builtin addInteger) (con integer 0) (con integer 1)]]))