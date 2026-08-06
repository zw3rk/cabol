(** Minimal PasCard host IR (Gate 3 product track).

    Not a full language surface — just enough hand AST to lower through
    [Cabol_backend.Cps_builder] under [No_fields] and prove
    [Compile.compile_from_cps] end-to-end. *)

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
      (** Parameter names (e.g. [["ctx"]]). *)
  body : stmt;
}
