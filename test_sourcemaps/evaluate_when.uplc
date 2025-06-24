(program 1.0.0
[(lam g (con integer 0))
  (force
    [(builtin ifThenElse)
      [(lam f
         (force
           [(builtin ifThenElse)
             f
             (delay (lam t (lam f f)))
             (delay (lam t (lam f t)))]))
        [(builtin lessThanInteger) (con integer 85) (con integer 90)]]
      (delay (con unit ()))
      (delay
        (force
          [(builtin ifThenElse)
            [(lam c
               (force
                 [(builtin ifThenElse)
                   c
                   (delay (lam t (lam f f)))
                   (delay (lam t (lam f t)))]))
              [(builtin lessThanInteger) (con integer 85) (con integer 80)]]
            (delay (con unit ()))
            (delay
              (force
                [(builtin ifThenElse)
                  [(lam z
                     (force
                       [(builtin ifThenElse)
                         z
                         (delay (lam t (lam f f)))
                         (delay (lam t (lam f t)))]))
                    [(builtin lessThanInteger)
                      (con integer 85)
                      (con integer 70)]]
                  (delay (con unit ()))
                  (delay (con unit ()))]))]))])])