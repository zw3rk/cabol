(** Opt-out classes for run-time checks, shared by the five compilers.

    Default is every class on. A class is off when a source directive or
    [--unchecked] says so. [--checked] turns classes back on and beats both
    the source and [--unchecked], so an audit build is always possible.
    [-O] does not change this policy. *)

(** Lane 48 (purpose-shape parity): [Payload_shape] owns the CABOL V3
    preamble payload-shape checks (TxOutRef, Credential,
    ProposalProcedure envelopes and their field kinds). It is on by
    default; [--unchecked=payload-shape] restores the pre-lane-48
    bytes for cross-version comparisons without touching the legacy
    ledger-context walks. *)
type klass = Ledger_context | Fault_guards | Purpose | Payload_shape

val all : klass list
val name : klass -> string
val parse_class : string -> (klass, string) result

type origin =
  | Command_line
  | Source of { file : string; line : int; column : int }
      (** [column] is 0-based in storage; [origin_text] prints it 1-based
          (D4, user decision 2026-10-27). *)

val origin_text : origin -> string

type source_directive = {
  klass : klass;
  file : string;
  line : int;
  column : int;
      (** 0-based column of the directive (CABOL loc convention); every
          language normalizes its own span columns to this on
          construction. *)
}

type cli = {
  unchecked : klass list;
  checked : klass list;
  checked_all : bool;
}

val empty_cli : cli

(** True when the user passed [--unchecked] or [--checked]. *)
val cli_requested : cli -> bool

type t = {
  ledger_context : bool; (** [true] means the check runs. *)
  fault_guards : bool;
  purpose : bool;
  payload_shape : bool; (** [true] means the lane-48 payload checks run. *)
  suppressed : (klass * origin) list;
}

val all_on : t
val class_on : t -> klass -> bool
val any_off : t -> bool

(** [--checked] and [--checked=all] beat source and [--unchecked].
    The first source directive for a class supplies the warning location.
    [suppressed] is in [all] order. *)
val merge : cli:cli -> source:source_directive list -> t

val add_unchecked : cli -> string -> (cli, string) result
val add_checked : cli -> string -> (cli, string) result

(** Strip [--unchecked]/[--checked] (equals form and the following argument).
    [value_options] take a value; that value is never read as a flag.
    Nothing after a literal [--] is examined.
    [Error (2, _)] is a missing argument; [Error (1, _)] is a bad class. *)
val extract :
  value_options:string list ->
  string list ->
  (cli * string list, int * string) result

(** Print [tool: message] and return the exit status. *)
val consume :
  tool:string ->
  value_options:string list ->
  string list ->
  (cli * string list, int) result

(** Same selection as [Backend_config.parse_optimization_flags]: the public
    five-output options when [--source] is at a flag position, otherwise
    [legacy_values]. [-O] is always treated as taking a value. *)
val consume_compile :
  tool:string ->
  legacy_values:string list ->
  string list ->
  (cli * string list, int) result

val warning_lines : t -> string list
val report : t -> unit
val unchecked_names : t -> string list

(** Insert ["unchecked":[...]] before the last [}] when a class is off.
    The empty policy returns [json] unchanged. Generated source maps and
    blueprints do not put [}] inside a string, so the last brace is the
    object closer. *)
val annotate_json : string -> t -> string

(** Located refusal for a route that does not implement the classes. *)
val refusal : route:string -> t -> string option
