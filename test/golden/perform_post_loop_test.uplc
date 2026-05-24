(program 1.0.0
(lam ctx
  [(lam loop_1 [loop_1 (con integer 1) (con integer 0)])
    [(lam f [(lam x [f (lam v [x x v])]) (lam x [f (lam v [x x v])])])
      (lam self
        (lam WS_IDX
          (lam WS_SUM
            (force
              [(force (builtin ifThenElse))
                [(builtin lessThanInteger) (con integer 10) WS_IDX]
                (delay
                  (force
                    [(force (builtin ifThenElse))
                      [(lam eq_result_6
                         (force
                           [(force (builtin ifThenElse))
                             eq_result_6
                             (delay (con bool False))
                             (delay (con bool True))]))
                        [(builtin equalsInteger) WS_SUM (con integer 55)]]
                      (delay (error))
                      (delay (con unit ()))]))
                (delay
                  [(lam add_result_12
                     [(lam WS_IDX [self WS_IDX add_result_12])
                       [(builtin addInteger) WS_IDX (con integer 1)]])
                    [(builtin addInteger) WS_SUM WS_IDX]])]))))]]))