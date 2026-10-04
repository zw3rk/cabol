(** Datum-schema product library — lane D-S, gap-closure 2026-10-03.

    The corpus-idiomatic campaign's artifacts import per-contract datum
    modules by name (Karda [imports:`PlutusV3`<T>DatumV1;], AdaBasic
    [USES <T>DatumV1], CardaLog [:- use_module(<t>_datum_v1).]). At the
    campaign base those names were stand-ins: no module resolved anywhere
    in src/ (GAP-ANALYSIS-2026-10-02 §2 cross-cutting gap 2, "datum-schema
    products"). This library provisions the mined set as machine-readable
    data so every language's imports/USES can resolve.

    Everything here is mined, never invented: each schema cites the corpus
    unit record (LIMITATIONS.md, artifact banner, or clog constructor use)
    its shape was read from, under
    [examples/corpus-idiomatic/cardano-2026-08-29/] (READ-ONLY). Modules
    whose shapes no unit record pins carry an empty [constructors] list —
    name-resolvable, shape-unrecorded — rather than a fabricated shape.
    Where units disagree about one module's shape (a recorded corpus
    collision, e.g. [vesting_datum_v1]), the canonical shape follows the
    recorded majority / fixture-attested shape and every divergent unit
    shape is preserved as a cited entry of [alternates].

    The loader is deterministic and total: it reads no filesystem and has
    no mutable state; [load] always returns the same 135-schema set in the
    same order. *)

(** Plutus-level type of a datum field, as recorded by the corpus unit
    records. [T_unrecorded] marks a field whose type no record pins (the
    field position itself is attested); it is distinct from [T_data],
    which the records use for deliberately raw Data payloads. *)
type plutus_type =
  | T_bool
  | T_int
  | T_bytes
  | T_string
  | T_pub_key_hash
  | T_script_hash
  | T_posix_time
  | T_data
  | T_value
  | T_list of plutus_type
  | T_map of plutus_type * plutus_type
  | T_pair of plutus_type * plutus_type
  | T_option of plutus_type
  | T_unrecorded

type field = {
  fname : string;            (** source field spelling, verbatim *)
  ftype : plutus_type;
}

type constructor = {
  cname : string;            (** constructor name as recorded *)
  ctag : int;                (** Constr tag *)
  cfields : field list;      (** ordered payload fields *)
}

type schema = {
  module_name : string;      (** canonical CamelCase module, e.g. "VestingDatumV1" *)
  snake_name : string;       (** canonical snake_case, e.g. "vesting_datum_v1" *)
  constructors : constructor list;  (** empty = shape unrecorded (see header) *)
  shape_source : string;     (** citation of the unit record the shape was mined from *)
  note : string option;      (** recorded evidence limits, when any *)
  alternates : string list;  (** cited divergent unit shapes (collisions) *)
}

(** The exact mined import census: one row per artifact import line,
    [(language, corpus unit id, canonical module name)] with language one
    of "KARDA" | "ABAS" | "CLOG" (the three languages whose locked surface
    imports datum modules; cabol/pascard artifacts import none). *)
val census_rows : (string * string * string) list

(** [(import lines, distinct units, distinct modules)] — derived from
    [census_rows], total and constant: (310, 124, 135) at the mined base. *)
val census_stats : unit -> int * int * int

(** The loader: all schemas, sorted by [module_name]. Deterministic,
    total, allocation-free apart from the returned list cells. *)
val load : unit -> schema list

(** [modules ()] is [load ()] (reading alias for FE lanes). *)
val modules : unit -> schema list

(** Case-insensitive lookups by canonical CamelCase / snake_case spelling.
    Both accept either spelling (the corpus uses CamelCase in Karda/AdaBasic
    and snake_case in CardaLog for the same module). *)
val find : string -> schema option
val find_snake : string -> schema option

(** Either spelling -> canonical CamelCase (no existence check). *)
val normalize : string -> string
val snake_of_camel : string -> string
val camel_of_snake : string -> string

(** Primary constructor = the first recorded one (tag order). [None] only
    for shape-unrecorded modules. *)
val primary : schema -> constructor option

(** Positional / named field access on the primary constructor. *)
val field_at : schema -> pos:int -> field option
val field_named : schema -> string -> field option

val type_to_string : plutus_type -> string
val pp_type : Format.formatter -> plutus_type -> unit
val schema_to_string : schema -> string

(** {1 Cabol CALL-spelling family}

    Cabol's locked surface references builtins by [CALL "<name>"] string
    literals (LD-C4). The datum-schema products ride that existing surface:
    [CALL "datum-schema-<module>" RETURNING <var>.] resolves <module>
    (either spelling, case-insensitive) at check time and yields the
    module's declared primary Constr tag as an integer constant. Unknown
    modules in the family fail at check time with a located diagnostic
    (src/cps/datum_schema.ml wires the family into CALL resolution). *)

val call_spelling_prefix : string  (** ["datum-schema-"] *)

(** True when [name] (already lowercased by the caller or not) is inside
    the [datum-schema-*] CALL family. *)
val is_call_spelling : string -> bool

(** [resolve_call_spelling "datum-schema-vesting_datum_v1"] returns the
    resolved schema and the canonical spelling; [None] when the name is
    outside the family or the module is unknown (distinguish with
    [is_call_spelling]). *)
val resolve_call_spelling : string -> (schema * string) option

(** The canonical CALL spelling of a module. *)
val call_spelling_of_module : schema -> string
