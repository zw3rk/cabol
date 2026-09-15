let ( let* ) value f = f value
let nonrecursive a =
  let x = a and y = a in y
let recursive a =
  let rec even n = if n = 0 then true else odd (n - 1)
  and odd n = if n = 0 then false else even (n - 1) in
  even a
let ordered ?(first = 1) ?(second = first) ~third = first + second + third
let guarded x = match x with n when n > 0 -> n | n -> -n
let letop x = let* y = x in y
let loop n = for index = 0 to n do ignore index done
