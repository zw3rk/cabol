type marker = [ `A | `B ]
let constrained : marker = `A
let coerced :> marker = `A
let grounded : [ `A ] :> marker = `A
let identity : type a. a -> a = fun x -> x
