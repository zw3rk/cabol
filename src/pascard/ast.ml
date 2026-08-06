(** Minimal PasCard host IR — see [ast.mli]. *)

type expr =
  | Unit
  | Bool of bool
  | Int of int

type stmt =
  | Accept
  | Reject of string
  | If of expr * stmt * stmt

type program = {
  name : string;
  params : string list;
  body : stmt;
}
