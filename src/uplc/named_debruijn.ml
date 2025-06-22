(** Named De Bruijn indices - preserve original names alongside De Bruijn indices *)

type t = {
  name : string;  (* Original variable name *)
  index : int;    (* De Bruijn index *)
}

let create name index = { name; index }

let to_string t = Printf.sprintf "%s_%d" t.name t.index