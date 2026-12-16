(program 1.1.0
  (lam xs
    [(lam self [self self xs])
     (lam self (lam ys
       (case ys (lam hd (lam tl [self self tl])) (con unit ()))))]))
