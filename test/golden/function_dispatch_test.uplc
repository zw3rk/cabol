(program 1.0.0
(lam ctx
  (force
    [(force (builtin ifThenElse))
      (force
        [(force (builtin ifThenElse))
          [(builtin equalsByteString)
            [(builtin sha2_256) (con bytestring #68656c6c6f)]
            [(builtin sha2_256) (con bytestring #68656c6c6f)]]
          (delay (con bool False))
          (delay (con bool True))])
      (delay (error))
      (delay
        (force
          [(force (builtin ifThenElse))
            (force
              [(force (builtin ifThenElse))
                [(builtin equalsInteger)
                  [(builtin lengthOfByteString) (con bytestring #68656c6c6f)]
                  (con integer 5)]
                (delay (con bool False))
                (delay (con bool True))])
            (delay (error))
            (delay (con unit ()))]))])))