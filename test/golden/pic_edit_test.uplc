(program 1.0.0
(lam ctx
  [(lam add_result_2
     (force
       [(force (builtin ifThenElse))
         [(builtin lessThanInteger) (con integer 0) add_result_2]
         (delay (con unit ()))
         (delay (error))]))
    [(builtin addInteger) (con integer 0) (con integer 1)]]))