(** Track positions while generating UPLC code *)

open Cabol_common

(** Position in generated code *)
type position = {
  line: int;
  column: int;
}

(** Mapping from position to source location *)
type mapping = {
  generated_pos: position;
  source_loc: Ast.loc;
  name: string option;
}

(** Position tracker *)
type t

(** Create new position tracker *)
val create : unit -> t

(** Get current position *)
val current_position : t -> position

(** Advance position by string *)
val advance : t -> string -> unit

(** Add a mapping at current position *)
val add_mapping : t -> ?name:string -> Ast.loc -> unit

(** Add a mapping at specific position *)
val add_mapping_at : t -> position -> ?name:string -> Ast.loc -> unit

(** Add a termination mapping at current position *)
val add_termination_mapping : t -> unit

(** Get all mappings *)
val get_mappings : t -> mapping list