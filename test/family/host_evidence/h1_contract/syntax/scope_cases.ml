let x = 10
let before = x
let within = let x = 20 in x
let after = x
let simultaneous = let x = x and y = x in (x, y)
let recursive n = let rec even n = if n = 0 then true else odd (n - 1) and odd n = if n = 0 then false else even (n - 1) in even n
let shadow x = (x, (fun x -> x), x)
let index = 7
let bounded n = for index = index to n do ignore index done
let after_loop = index
let case_scope x = match x with x when x > 0 -> x | x -> x
let after_cases = x
