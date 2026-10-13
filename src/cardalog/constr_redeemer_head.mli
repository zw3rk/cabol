(** R-L (gap-closure 2026-10-03) — [constr_redeemer] redeemer-payload clause
    schema: typed Constr redeemer tag + positional payload binding.

    See the implementation for the form's grammar, the fail-closed body
    language, and the lowering. The diagnostic codes CLOG-E2900..E2909 are
    owned by this route. *)

type error = { code : string; span : Syntax.span; message : string }

val format_error : error -> string
val string_of_error : error -> string

val schema_name : string
(** The reserved relation name [constr_redeemer]. *)

(* The route-owned located diagnostic codes CLOG-E2900..E2909, exposed for
   the tests. *)
val code_schema : string  (* CLOG-E2900 *)
val code_first_goal : string  (* CLOG-E2901 *)
val code_tag : string  (* CLOG-E2902 *)
val code_fields : string  (* CLOG-E2903 *)
val code_body : string  (* CLOG-E2904 *)
val code_inventory : string  (* CLOG-E2905 *)
val code_entry : string  (* CLOG-E2906 *)
val code_external : string  (* CLOG-E2907 *)
val code_validity_shape : string  (* CLOG-E2909 *)

val is_constr_redeemer_port : Checked.program -> bool
(** Does the checked program carry the route marker — a [constr_redeemer]
    declaration used by at least one clause? Without the marker the
    recognizer falls through ([None]). *)

type field_kind = Int_field | Bytes_field
(** The payload field schema terms: [integer::out] or [payment_key_hash::out]. *)

type leg =
  | Signer of { goal_span : Syntax.span; key : string }
  | Validity_at_least_field of {
      comparison_span : Syntax.span;
      field : string;
    }
  | Validity_at_least_literal of {
      comparison_span : Syntax.span;
      deadline : int;
  }
(** The body legs a clause may state after its [constr_redeemer] goal. *)

type clause = private {
  index : int;
  entry : string;
  tag : int;
  tag_span : Syntax.span;
  rule_span : Syntax.span;
  fields : field_kind list;
  field_names : string list;
  legs : leg list;
}

type schema = private {
  span : Syntax.span;
  fields : field_kind list;  (** payload fields, positional; tag excluded *)
}

type plan = private {
  filename : string;
  entry : string;
  clauses : clause list;
  schema : schema;
}

val build_plan : filename:string -> Checked.program -> (plan, error) result
(** Validate a marked program into the lowered plan. Exposed for the tests:
    located schema/shape refusals surface here with their spans. *)

val compile :
  ?output_file:string ->
  ?optimization:Cabol_common.Optimization_level.t ->
  filename:string ->
  source:string ->
  Checked.program ->
  Cabol_backend.Compile.compile_outcome

(** [compile] with an explicit optimization request for this call. *)
val compile_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?output_file:string ->
  ?optimization:Cabol_common.Optimization_level.t ->
  filename:string ->
  source:string ->
  Checked.program ->
  Cabol_backend.Compile.compile_outcome
(** Compile a marked program to one residual Spending UPLC (or a located error
    diagnostic outcome — a recognized program never falls through). *)

val try_compile :
  filename:string ->
  source:string ->
  Checked.program ->
  Cabol_backend.Compile.compile_outcome option

(** [try_compile] with an explicit optimization request for this call. *)
val try_compile_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  filename:string ->
  source:string ->
  Checked.program ->
  Cabol_backend.Compile.compile_outcome option
(** The [Family_ports] recognizer hook: [None] when the marker is absent. *)
