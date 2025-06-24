(program 1.0.0
[(lam RESULT RESULT)
  [(lam x
     [(lam y [(lam z z) [(builtin multiplyInteger) x y]])
       [(lam c c) [(builtin subtractInteger) (con integer 3) (con integer 2)]]])
    [(lam f f) [(builtin addInteger) (con integer 10) (con integer 5)]]]])