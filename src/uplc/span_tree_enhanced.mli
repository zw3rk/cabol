(** Enhanced span tree with proper hierarchical tracking and debug visualization *)

open Cabol_common

type position = {
  line: int;
  column: int;
}

type span_type =
  | Program
  | Expression of string  (* Expression type, e.g., "COMPUTE", "application" *)
  | Variable of string    (* Variable name *)
  | Constant of string    (* Constant value *)
  | Operator of string    (* Operator/builtin name *)
  | Bracket of string     (* "[" or "]" *)

(** Provenance classification of a span's [source_loc]:
    - [LocDecl] — name resolved to its declaration line.
    - [LocUseSite] — name minted by [Transform_utils.fresh_var]; loc
      is the using statement.
    - [LocStructural] — filled in by [propagate_locations]. *)
type loc_kind = LocDecl | LocUseSite | LocStructural

type span = {
  id: int;                           (* Unique identifier for debugging *)
  mutable start_pos: position;
  mutable end_pos: position;
  mutable source_loc: Ast.loc option;
  mutable loc_kind: loc_kind;
  span_type: span_type;
  mutable children: span list;
  mutable parent: span option;
}

(** Reset the span counter for deterministic output *)
val reset_span_counter : unit -> unit

(** Create a new span with given type and start position *)
val create_span :
  ?source_loc:Ast.loc option ->
  ?loc_kind:loc_kind ->
  span_type ->
  position ->
  span

(** Add a child span to a parent *)
val add_child : parent:span -> child:span -> unit

(** Convert position to string representation *)
val position_to_string : position -> string

(** Convert span type to string representation *)
val span_type_to_string : span_type -> string

(** Pretty print the span tree *)
val pp_span_tree : ?indent:int -> span -> unit

(** Find the deepest span containing the given position *)
val find_span_at_position : span -> position -> span option

(** Collect all spans in depth-first order *)
val collect_all_spans : span -> span list

(** Patch missing [source_loc]s on structural spans by inheritance:
    each unlocated span first adopts the loc of its leftmost located
    descendant; any spans still unlocated then inherit from the
    nearest located ancestor. Mutates spans in place. *)
val propagate_locations : span -> unit

(** Debug printing utilities *)
val debug_print : string -> unit
val debug_span_tree : span -> unit