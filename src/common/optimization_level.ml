(** Optimization levels for the CABOL compiler *)

type t =
  | O0  (* No optimizations *)
  | O1  (* Basic: identity elimination, dead binding elimination *)
  | O2  (* Standard: + constant folding, beta reduction, field/array opt *)
  | O3  (* Aggressive: + force/delay cancel, eta reduce, CSE, extended fold *)

let of_string = function
  | "0" | "O0" -> O0
  | "1" | "O1" -> O1
  | "2" | "O2" -> O2
  | "3" | "O3" -> O3
  | s -> failwith (Printf.sprintf "Invalid optimization level: %s (valid: 0-3)" s)

let to_string = function
  | O0 -> "O0"
  | O1 -> "O1"
  | O2 -> "O2"
  | O3 -> "O3"

(* No -O and no --no-optimize. Ruling 6 (2026-10-14): O3 for every compiler. *)
let default = O3

(** Ordering, so callers can raise a level without ever lowering one. *)
let rank = function O0 -> 0 | O1 -> 1 | O2 -> 2 | O3 -> 3

let at_least floor level = if rank level >= rank floor then level else floor