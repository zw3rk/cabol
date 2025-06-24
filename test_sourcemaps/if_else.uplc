(program 1.0.0
[(lam f (con integer 0))
  (force
    [(builtin ifThenElse)
      [(builtin lessThanInteger) (con integer 5) (con integer 10)]
      (delay
        [(lam RESULT (con unit ()))
          [(lam b b)
            [(builtin subtractInteger) (con integer 10) (con integer 5)]]])
      (delay
        [(lam RESULT (con unit ()))
          [(lam e e)
            [(builtin subtractInteger) (con integer 5) (con integer 10)]]])])])