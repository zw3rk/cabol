let ( let* ) value f = f value
let ( and* ) left right = left, right
let x = 10
let y = 20
let combined = let* x = x and* y = y in (x, y)
