(** Minimal PasCard host IR — see [ast.mli]. *)

type expr =
  | Unit
  | Bool of bool
  | Int of int
  | Eq of expr * expr
  | Lt of expr * expr
  | Le of expr * expr

type stmt =
  | Accept
  | Reject of string
  | If of expr * stmt * stmt
  | Seq of stmt * stmt
  | Require of expr * string
  | RequireLovelaceLeq of { need : int; have : int; message : string }
  | RequireValueLeq of {
      need_lovelace : int;
      have_lovelace : int;
      need_assets : (string * string * int) list;
      have_assets : (string * string * int) list;
      message : string;
    }

type program = {
  name : string;
  params : string list;
  body : stmt;
}
