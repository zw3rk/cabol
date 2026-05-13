(program 1.0.0
(lam ctx
  (force
    [(force (builtin ifThenElse))
      [(lam eq_result_4
         (force
           [(force (builtin ifThenElse))
             eq_result_4
             (delay (con bool False))
             (delay (con bool True))]))
        [(builtin equalsInteger) (con integer 7) (con integer 7)]]
      (delay (error))
      (delay
        (force
          [(force (builtin ifThenElse))
            [(lam eq_result_8
               (force
                 [(force (builtin ifThenElse))
                   eq_result_8
                   (delay (con bool False))
                   (delay (con bool True))]))
              [(builtin equalsInteger) (con integer 11) (con integer 11)]]
            (delay (error))
            (delay (con unit ()))]))])))