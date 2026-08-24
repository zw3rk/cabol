(program 1.1.0
  (lam d
    [(force (builtin nullList))
      [(force (builtin tailList))
        [(force (builtin tailList))
          [(force (force (builtin sndPair)))
            [(builtin unConstrData) d]]]]]))
