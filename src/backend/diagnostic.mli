(** Backend diagnostic envelope (ADR-034-shaped).

    Independent of LSP protocol diagnostics and of
    [Cabol_validation.Validator.validation_error]. Callers may map this
    envelope into CLI text or LSP [Diagnostic.t] at the edge. *)

type severity =
  | Error
  | Warning
  | Info
  | Hint

type origin =
  | Parser
  | Resolver
  | Typing
  | Domain
  | Lowering
  | Backend
  | Artifact

(** Source span; mirrors [Cabol_common.Ast.loc] without forcing an AST dep
    on every diagnostic consumer. *)
type loc = {
  filename : string;
  line_start : int;
  line_end : int;
  col_start : int;
  col_end : int;
}

type t = {
  code : string;
  severity : severity;
  message : string;
  primary : loc option;
  notes : string list;
  help : string option;
  origin : origin;
  (** Optional language id for multi-frontend tooling (payload hook). *)
  language_id : string option;
}

val error :
  code:string ->
  message:string ->
  ?primary:loc ->
  ?notes:string list ->
  ?help:string ->
  ?origin:origin ->
  ?language_id:string ->
  unit ->
  t

val warning :
  code:string ->
  message:string ->
  ?primary:loc ->
  ?notes:string list ->
  ?help:string ->
  ?origin:origin ->
  ?language_id:string ->
  unit ->
  t

val info :
  code:string ->
  message:string ->
  ?primary:loc ->
  ?notes:string list ->
  ?help:string ->
  ?origin:origin ->
  ?language_id:string ->
  unit ->
  t
(** Info-severity diagnostic: honest, non-failing notices such as the
    [BE-OPT-FORCE] forced-optimization stamp. *)

val has_error : t list -> bool

val string_of_severity : severity -> string

val to_string : t -> string
