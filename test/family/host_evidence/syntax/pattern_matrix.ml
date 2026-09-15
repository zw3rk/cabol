type ('a, 'b) pair = Pair of 'a * 'b
type variant = [ `A | `B of int | `C of string * int ]
type record = { mutable left : int; right : string }
module type PACKED = sig val value : int end
type packed = (module PACKED)
exception Raised of int
type _ Effect.t += Read : int Effect.t

let tuple_record_array (Pair (x, (y : int)), { left = z; right }, [| a; b |]) =
  x + y + z + a + b + String.length right
let aliases (Pair (x as first, second) as whole) = first, second, whole
let variants (`B n | `C (_, n) | `A) = n
let lazy_exception (lazy (Raised n)) = n
let unpack (module M : PACKED) = M.value
let opened = List.(map (fun x -> x + 1) [1; 2])
let effects f x =
  match_with f x {
    retc = (fun n -> n);
    exnc = (fun e -> raise e);
    effc = (fun (type a) (operation : a Effect.t) ->
      match operation with | effect Read, continuation -> Some (fun k -> continue k 1) | _ -> None)
  }
let open_pattern = let List.(head :: _) = [1] in head
let interval ('a' .. 'z') = true
