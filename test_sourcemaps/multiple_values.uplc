(program 1.0.0
[(lam INTEREST
   [(lam TOTAL TOTAL)
     [(lam m m) [(builtin addInteger) (con integer 100) INTEREST]]])
  [(lam x [(lam z z) [(builtin divideInteger) x (con integer 100)]])
    [(lam x [(lam c c) [(builtin multiplyInteger) x (con integer 2)]])
      [(lam f f) [(builtin multiplyInteger) (con integer 100) (con integer 5)]]]]])