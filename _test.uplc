(program 1.0.0
(force
  [(builtin ifThenElse)
    [(builtin lessThanInteger) (con integer 3) (con integer 5)]
    (delay (con unit ()))
    (delay (con unit ()))]))