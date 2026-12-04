(** Optimization levels shared by the compiler stages and public CLI. *)

type t = O0 | O1 | O2 | O3

val of_string : string -> t
val to_string : t -> string
val default : t
val rank : t -> int
val at_least : t -> t -> t
