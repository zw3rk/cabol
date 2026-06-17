(program 1.1.0
(lam ctx
  (force
    [(force (builtin ifThenElse))
      [(lam and_left_22
         (force
           [(force (builtin ifThenElse))
             and_left_22
             (delay
               [(lam gt_result_21
                  (force
                    [(force (builtin ifThenElse))
                      gt_result_21
                      (delay (con bool False))
                      (delay (con bool True))]))
                 [(builtin lessThanInteger) (con integer 9) (con integer 15)]])
             (delay (con bool False))]))
        [(lam lt_result_16
           (force
             [(force (builtin ifThenElse))
               lt_result_16
               (delay (con bool False))
               (delay (con bool True))]))
          [(builtin lessThanInteger) (con integer 15) (con integer 0)]]]
      (delay (error))
      (delay
        (force
          [(force (builtin ifThenElse))
            [(lam and_left_11
               (force
                 [(force (builtin ifThenElse))
                   and_left_11
                   (delay
                     [(lam gt_result_10
                        (force
                          [(force (builtin ifThenElse))
                            gt_result_10
                            (delay (con bool False))
                            (delay (con bool True))]))
                       [(builtin lessThanInteger)
                         (con integer 19)
                         (con integer 15)]])
                   (delay (con bool False))]))
              [(lam lt_result_5
                 (force
                   [(force (builtin ifThenElse))
                     lt_result_5
                     (delay (con bool False))
                     (delay (con bool True))]))
                [(builtin lessThanInteger) (con integer 15) (con integer 10)]]]
            (delay (error))
            (delay (con unit ()))]))])))