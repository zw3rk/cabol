type ('a, 'b) pair = Pair of 'a * 'b
type variant = [ `A | `B of int | `C of string * int ]
type record = { mutable left : int; right : string }
module type PACKED = sig val value : int end
type packed = (module PACKED)
exception Raised of int
type _ Effect.t += Read : int Effect.t

let tuple_record_array value =
  match value with
  | (Pair (x, (y : int)), { left = z; right }, [| a; b |]) ->
      x + y + z + a + b + String.length right
  | _ -> 0
let aliases (Pair (x as first, second) as whole) = first, second, whole
let variants = function `B n -> n | `C (_, n) -> n | `A -> 0
let variants_or (`B n | `C (_, n)) = n
let exception_pattern value =
  match value with
  | exception Raised n -> n
  | value -> value
let lazy_exception value =
  match value with
  | lazy (Raised n) -> n
  | _ -> 0
let unpack (module M : PACKED) = M.value
let opened = List.(map (fun x -> x + 1) [1; 2])
let effects f x =
  f x
let effect_pattern operation =
  match operation with
  | effect Read, continuation -> Effect.Deep.continue continuation 1
  | _ -> 0
let open_pattern = let List.(head :: _) = [1] in head
let interval ('a' .. 'z') = true
