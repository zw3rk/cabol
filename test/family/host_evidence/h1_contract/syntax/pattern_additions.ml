type ('a, 'b) pair = Pair of 'a * 'b
type variant = [ `A | `B of int ]
type packed = Pack : 'a -> packed
let aliases (Pair (x as first, second) as whole) = x, first, second, whole
let named_variant = function #variant as v -> v
let existential (Pack (type a) (x : a)) = let local : a = x in ignore local
let no_binders = function 0 -> true | _ -> false
let valid_or = function Some n | Some n -> n | None -> 0
