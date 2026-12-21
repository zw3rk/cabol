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
    on every diagnostic consumer.

    Canonical column/line convention for the whole 12-language family
    (Wave P0): [line_start]/[line_end] are **1-based**;
    [col_start]/[col_end] are **0-based** and half-open
    ([col_start] <= [col_end]; a zero-width span has
    [col_start] = [col_end]). Renderers print
    [col_start + 1] unconditionally so a column-0 error never displays
    as [:0]. *)
type loc = {
  filename : string;
  line_start : int;
  line_end : int;
  col_start : int;
  col_end : int;
}

(** A secondary span cited alongside the primary span (original
    declaration vs duplicate definition, opener vs EOF, first vs
    second use). Rendered as a [note:] line by [to_string] and as
    [relatedInformation] by the LSP adapter. *)
type related_span = {
  loc : loc;
  message : string;
}

type t = {
  code : string;
  severity : severity;
  message : string;
  primary : loc option;
  related : related_span list;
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
  ?related:related_span list ->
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
  ?related:related_span list ->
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
  ?related:related_span list ->
  ?notes:string list ->
  ?help:string ->
  ?origin:origin ->
  ?language_id:string ->
  unit ->
  t
(** Info-severity diagnostic: honest, non-failing notices such as the
    [BE-OPT-FORCE] forced-optimization stamp. *)

val hint :
  code:string ->
  message:string ->
  ?primary:loc ->
  ?related:related_span list ->
  ?notes:string list ->
  ?help:string ->
  ?origin:origin ->
  ?language_id:string ->
  unit ->
  t
(** Hint-severity diagnostic (suggestions, did-you-mean follow-ups). *)

val has_error : t list -> bool

val string_of_severity : severity -> string

(** One-line header plus [note:] lines for [related] spans and
    [notes], and a [help:] line when [help] is present. Columns print
    1-based ([col_start + 1]) for every language. *)
val to_string : t -> string

(** [to_string] header plus, when [~source] and the primary span are
    available, the source line ([  <line> | <text>]) and a
    multi-character [^^^^] underline spanning [col_start..col_end]
    (minimum one caret), followed by secondary [related] excerpts,
    [notes], and [help:]. Without usable source it degrades to
    [to_string]. *)
val render_with_source : ?source:string -> t -> string
