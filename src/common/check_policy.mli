(** Opt-out classes for run-time checks, shared by the five compilers.

    Default is every class on. A class is off when a source directive or
    [--unchecked] says so. [--checked] turns classes back on and beats both
    the source and [--unchecked], so an audit build is always possible.
    [-O] does not change these classes. The separate [d2] bit below keys
    the D2 reject-kind rule off the optimisation level instead. *)

(** Lane 48 (purpose-shape parity): [Payload_shape] owns the CABOL V3
    preamble payload-shape checks (TxOutRef, Credential,
    ProposalProcedure envelopes and their field kinds). It is on by
    default; [--unchecked=payload-shape] restores the pre-lane-48
    bytes for cross-version comparisons without touching the legacy
    ledger-context walks. *)
type klass =
  | Ledger_context
  | Fault_guards
  | Purpose
  | Payload_shape
  | Purpose_tag
  | Scriptinfo_payload
  | Txinfo_arity
  | Txoutref_walk
  | Field_kinds
(** Lane 57 (gate-cost attribution): the five fine classes name the
    check families the lane-48 gates emit, so [--unchecked=<family>]
    measures one family's cost. A fine class is independent of the
    coarse classes in this policy: every emission site keeps its
    coarse condition and additionally consults its fine family, so a
    site runs only when both are on. With every class on (the
    default) the emitted code is unchanged.

    - [Purpose_tag]: the per-purpose ScriptInfo tag equality.
    - [Scriptinfo_payload]: the per-purpose payload shape (field
      arities and nested envelopes past the tag).
    - [Txinfo_arity]: the ScriptContext envelope and the TxInfo
      tag-plus-arity envelope (exact-arity walks).
    - [Txoutref_walk]: the nested TxOutRef tag, arity and field-kind
      walk.
    - [Field_kinds]: the [chooseData] Data-kind probes ahead of
      unwraps. *)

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
  purpose_tag : bool; (** [true] means the purpose-tag checks run. *)
  scriptinfo_payload : bool;
  (** [true] means the ScriptInfo payload-shape checks run. *)
  txinfo_arity : bool;
  (** [true] means the ScriptContext/TxInfo arity checks run. *)
  txoutref_walk : bool;
  (** [true] means the nested TxOutRef walks run. *)
  field_kinds : bool; (** [true] means the Data-kind probes run. *)
  d2 : bool;
(** [true] means the D2 reject-kind rule applies (user decision
    2026-11-05): at default/O3 level, a kind probe whose guarded builtin
    rejects the same input is dropped, so a default-level reject may
    arrive as an evaluator fault instead of the named check. [-O0]/[-O1]
    keep every named check. [d2] is not a class: [--unchecked],
    [--checked], source directives, [suppressed], [report] and
    [annotate_json] never see it; only the effective optimisation level
    sets it, via [with_d2_for_level]. Explicit [--checked] or an [ON]
    directive restores the class but does not re-add D2-dropped probes
    at O3 (at O3 the class-off build and the default build coincide);
    [-O1] is the audit level that keeps every named check. *)
  suppressed : (klass * origin) list;
}

val all_on : t
val class_on : t -> klass -> bool
val any_off : t -> bool

(** [d2_on policy] is [policy.d2]. *)
val d2_on : t -> bool

(** [with_d2_for_level level policy] sets the D2 bit exactly when
    [level] is [O3] (the default): default/O3 builds drop D2-eligible
    kind probes, -O0/-O1/-O2 keep every named check. Pass the
    compilation's effective level (requested level, else backend
    default): a policy resolved for one level must never gate a
    compile running at another. Debug-only override:
    [CABOL_DEBUG_D2_DISABLE=1] in the process environment keeps the
    bit clear at every level, restoring the pre-D2 bytes for
    cross-version byte-identity comparisons; shipped builds never set
    it. *)
val with_d2_for_level : Optimization_level.t -> t -> t

(** [d2_checks_wanted level] is [not (d2_on (with_d2_for_level level
    all_on))]: the D2 decided kind checks run exactly when the
    level-keyed policy would keep them (every level but O3, honouring
    [CABOL_DEBUG_D2_DISABLE]). AdaBasic lowerings pass this to the
    shared fragment readers so the readers never depend on how (or
    whether) a caller keyed its policy. *)
val d2_checks_wanted : Optimization_level.t option -> bool

(** [p4_roundtrip_keep ()] is [true] exactly when
    [CABOL_DEBUG_P4_ROUNDTRIP_KEEP=1] is in the process environment: the
    CABOL preamble then keeps the pre-P4 (333fe80be) SI payload roundtrips
    (mint-currency unBData/bData/equalsData/error and the
    certifying/proposing unIData/iData/equalsData/error arms), restoring
    the pre-P4 bytes for cross-version byte-identity comparisons; shipped
    builds never set it. *)
val p4_roundtrip_keep : unit -> bool

(** [datumnone_disabled_by_env ()] is [true] exactly when
    [CABOL_DEBUG_DATUMNONE_DISABLE=1] is in the process environment: the
    V3 spending preamble then takes the require-Just datum path even when
    the body never reads its datum, restoring the pre-lane-95 bytes for
    cross-version byte-identity comparisons; shipped builds never set
    it. *)
val datumnone_disabled_by_env : unit -> bool

(** [--checked] and [--checked=all] beat source and [--unchecked].
    The first source directive for a class supplies the warning location.
    [suppressed] is in [all] order. *)
val merge : cli:cli -> source:source_directive list -> t

val add_unchecked : cli -> string -> (cli, string) result
val add_checked : cli -> string -> (cli, string) result

(** Strip [--unchecked]/[--checked] (equals form and the following argument).
    A bare [--unchecked] not followed by a valid class list erases every
    class, as does [=all]; [--unchecked=CLASSES] keeps its spelling.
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

(** The off classes, in canonical order. A route that honours a subset of
    classes refuses only the remainder: [refusal_for ~route classes policy]
    names the off classes of [policy] outside [classes]. *)
val suppressed_classes : t -> klass list

val refusal_for : route:string -> klass list -> t -> string option
