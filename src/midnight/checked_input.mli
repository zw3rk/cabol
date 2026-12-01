(** The first frontend-neutral Midnight boundary: typed Boolean public state.
    Frontends retain their own parser, resolver, and type checker. This boundary
    independently checks the values and effects before native generation. *)
type declaration_id = { frontend : string; ordinal : int }
type span = {
  filename : string;
  line_start : int; col_start : int;
  line_end : int; col_end : int;
}
type value_type = Boolean | Unit
type target = Midnight_zkir_v1 | Unsupported_target of string
type storage = Public_ledger | Public_argument | Local
type declaration = {
  id : declaration_id; name : string; value_type : value_type;
  storage : storage; initial_value : bool option; span : span;
}
type expression =
  | Boolean_literal of bool * span
  | Reference of declaration_id * span
  | Equal of expression * expression * span
  | Not of expression * span
  | And of expression * expression * span
  | Or of expression * expression * span
type statement =
  | Require of { condition : expression; code : string; message : string; span : span }
  | Reject_if of { condition : expression; code : string; message : string; span : span }
  | Reject of { code : string; message : string; span : span }
  | If of { condition : expression; then_body : statement list; else_body : statement list; span : span }
  | Write_public of { target : declaration_id; value : expression; span : span }
  | Return_unit of span
type entry = {
  id : declaration_id; name : string; arguments : declaration_id list;
  effects : statement list; result_type : value_type; span : span;
}
type contract = {
  frontend : string; name : string; target : target;
  declarations : declaration list; entries : entry list; span : span;
}
type diagnostic = { code : string; message : string; span : span }
type checked

val check : contract -> (checked, diagnostic list) result
(** Exactly one initialized Boolean public ledger cell; Boolean entry arguments
    and initialized Boolean locals; unit entries; at most one write on each
    reachable successful path. No equality policy is imposed by admission. *)

val contract : checked -> contract
(** Immutable checked source metadata. References remain declaration IDs. *)

val compact_name : string -> string
(** The shared native name convention. Admission rejects collisions rather
    than silently identifying two source declarations. *)

val provenance : checked -> Yojson.Safe.t
(** Declaration IDs, original names and declaration/entry/expression locations
    retained as ABI metadata alongside the legacy lowering. No source text or
    runtime values are included. *)
