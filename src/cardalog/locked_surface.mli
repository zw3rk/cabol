(* Q-R route landing (gap-closure 2026-10-03): the locked FC01 surface for
   the base `cardalog check` route. Dispatch is per-form additive — only
   sources whose first statement is the locked `:- module(` directive take
   this reader; every other program keeps its pre-existing route. *)

(* EP-F1 M1: the error type moved to [Locked_core] with the head walks. *)
type error_kind = Locked_core.error_kind

type locked_error = Locked_core.locked_error

val format_error : locked_error -> string
val string_of_error : locked_error -> string

(** True only when the first statement of the source is the locked
    `:- module(` directive — a spelling no pre-lock program could lex, so
    the gate cannot change any existing route outcome. *)
val has_module_skeleton : string -> bool

(** A checked locked module. [entry] is the exported validator indicator
    (`name/1`); [declared_relations] are the LD-D3 declared helpers;
    [traversal_bounds] pairs each bound relation with its bound term.
    [aggregates] records the CLG-11 bounded aggregates found in rule and
    entry bodies as (goal, counted-relation indicator, line, column), in
    source order (L2a, residual-closure 2026-10-05). [declared_params]
    records the R4-P1 (CLG-28) declared deployment facts
    (`:- param(name/1).`, in declaration order); their values ride the
    deployment sidecar at compile time (SUB-PARAM-1), never source text,
    and lowering stays accepted-pending-route (A6). *)
type summary = {
  module_name : string;
  exports : string list;
  imports : string list;
  entry : string;
  traversal_bounds : (string * string) list;
  declared_relations : string list;
  declared_params : string list;
  aggregates : (string * string * int * int) list;
  clauses : int;
  entry_clauses : int;
  source_fingerprint : string;
  library_fingerprint : string;
}

(** Parse and check a locked module source. [Error] carries either a
    parse-shape refusal ([`Parse], envelope CLOG-LC2-E-PARSE) or a located
    register violation ([`Checked], CLOG-E30xx codes). *)
val check_program : filename:string -> string -> (summary, locked_error) result

(** The same check, returning the typed program: clauses with resolved
    types, modes, and determinism, for the lowering to CPS (EP-F1 M2). *)
val check_program_typed :
  filename:string -> string -> (Locked_typed.program, locked_error) result

(** In-source [:- unchecked(class).] directives of a checked program, in
    source order. The column is the 1-based column of [:-]. *)
val unchecked_directives :
  filename:string ->
  Locked_typed.program ->
  Cabol_common.Check_policy.source_directive list

(** [:- unchecked] directives of a file that is not a locked module. A
    broken form is a located parse error. Any other line is ignored. *)
val scan_unchecked :
  filename:string ->
  string ->
  (Cabol_common.Check_policy.source_directive list, locked_error) result

(** Deterministic check manifest for the accepted module (schema
    [cardalog.locked.manifest.v1]). *)
val manifest_json : input_file:string -> source:string -> summary -> string
