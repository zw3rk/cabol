(** Named De Bruijn indices - preserve original names alongside De Bruijn indices *)

type t = {
  name : string;  (* Original variable name *)
  index : int;    (* De Bruijn index *)
}

val create : string -> int -> t

val to_string : t -> string