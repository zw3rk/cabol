(program 1.0.0
[(lam x
   [(lam y [(builtin multiplyInteger) x y])
     [(builtin subtractInteger) (con integer 3) (con integer 2)]])
  [(builtin addInteger) (con integer 10) (con integer 5)]])