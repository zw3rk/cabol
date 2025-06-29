(program 1.0.0
[(lam INTEREST [(builtin addInteger) (con integer 100) INTEREST])
  [(lam x [(builtin divideInteger) x (con integer 100)])
    [(lam x [(builtin multiplyInteger) x (con integer 2)])
      [(builtin multiplyInteger) (con integer 100) (con integer 5)]]]])