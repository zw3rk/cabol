(program 1.1.0
  (lam xs (lam ys
    (case xs
      (lam h (lam t (case xs (lam h2 (lam t2 h2)) (error))))
      (case xs (error) (case ys (lam y (lam rest y)) (con unit ())))))))
