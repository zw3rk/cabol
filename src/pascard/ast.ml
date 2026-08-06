(** Minimal PasCard host IR — see [ast.mli]. *)

type expr =
  | Unit
  | Bool of bool
  | Int of int

type stmt =
  | Accept
  | Reject of string
  | If of expr * stmt * stmt
  | Seq of stmt * stmt
  | Require of expr * string
  | RequireLovelaceLeq of { need : int; have : int; message : string }

type program = {
  name : string;
  params : string list;
  body : stmt;
}
