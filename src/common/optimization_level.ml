(** Optimization levels for the CABOL compiler *)

type t =
  | O0  (* No optimizations *)
  | O1  (* Basic optimizations: identity elimination, simple beta reduction *)
  | O2  (* Aggressive optimizations: constant folding, dead code elimination, inlining *)

let of_string = function
  | "0" | "O0" -> O0
  | "1" | "O1" -> O1
  | "2" | "O2" -> O2
  | s -> failwith (Printf.sprintf "Invalid optimization level: %s" s)

let to_string = function
  | O0 -> "O0"
  | O1 -> "O1"
  | O2 -> "O2"

let default = O1