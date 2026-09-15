type ('a, 'b) result = Ok of 'a | Error of 'b
type payload = [ `A | `B of int ]
type record = { mutable field : int; other : string }
exception E of string
module type S = sig val value : int end
module M : S = struct let value = 1 end
let (x as y), (`B z | `C (z, _)) = (M.value, `B 2)
let f ?(optional = x) ~label (local : int) =
  match local with
  | n when n > 0 -> n
  | exception E message -> String.length message
let loop = for index = 0 to 2 do ignore index done
let applied = List.map (fun n -> n + 1) [1; 2]
