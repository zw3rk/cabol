(program 1.0.0
[(lam i (con integer 0))
  [(lam f [(lam x [f (delay [x x])]) (lam x [f (delay [x x])])])
    (lam self
      [(lam x x)
        (con integer 0)
        (force
          [(builtin ifThenElse)
            [(builtin lessThanInteger) (con integer 5) (con integer 0)]
            (delay (con unit ()))
            (delay
              [(lam c
                 [(lam COUNTER [self COUNTER])
                   [(builtin addInteger) (con integer 0) (con integer 1)]])
                [(lam SUM (con unit ()))
                  [(lam b b)
                    [(builtin addInteger) (con integer 0) (con integer 0)]]]])])])]])