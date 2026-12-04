(program 1.1.0
  (lam d
    [(lam outer
      (force
        [(force (builtin ifThenElse))
          [[(builtin equalsInteger)
            [(force (force (builtin fstPair))) outer]]
            (con integer 1)]
          (delay
            [(lam inner
              (force
                [(force (builtin ifThenElse))
                  [[(builtin equalsInteger)
                    [(force (force (builtin fstPair))) inner]]
                    (con integer 0)]
                  (delay
                    [(force (builtin headList))
                      [(force (force (builtin sndPair))) inner]])
                  (delay (error))]))
              [(builtin unConstrData)
                [(force (builtin headList))
                  [(force (builtin tailList))
                    [(force (force (builtin sndPair))) outer]]]]])
          (delay (error))]))
      [(builtin unConstrData) d]]))
