(program 1.0.0
(lam ctx
  [(lam ignore_19 (con unit ()))
    [(lam loop_1 [loop_1 (con integer 1) (con integer 0)])
      [(lam f [(lam x [f (lam v [x x v])]) (lam x [f (lam v [x x v])])])
        (lam self
          (lam WS_IDX
            (lam exit_flag_2
              (force
                [(force (builtin ifThenElse))
                  [(builtin equalsInteger) exit_flag_2 (con integer 1)]
                  (delay (con unit ()))
                  (delay
                    (force
                      [(force (builtin ifThenElse))
                        [(builtin lessThanInteger) (con integer 10) WS_IDX]
                        (delay (con unit ()))
                        (delay
                          (force
                            [(force (builtin ifThenElse))
                              [(builtin equalsInteger) WS_IDX (con integer 5)]
                              (delay
                                (force
                                  [(force (builtin ifThenElse))
                                    [(builtin lessThanInteger)
                                      (con integer 5)
                                      WS_IDX]
                                    (delay (error))
                                    (delay
                                      [(lam WS_IDX
                                         [self WS_IDX (con integer 1)])
                                        [(builtin addInteger)
                                          WS_IDX
                                          (con integer 1)]])]))
                              (delay
                                (force
                                  [(force (builtin ifThenElse))
                                    [(builtin lessThanInteger)
                                      (con integer 5)
                                      WS_IDX]
                                    (delay (error))
                                    (delay
                                      [(lam WS_IDX [self WS_IDX exit_flag_2])
                                        [(builtin addInteger)
                                          WS_IDX
                                          (con integer 1)]])]))]))]))]))))]]]))