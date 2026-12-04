(** Cabol CALL-spelling resolution for the shared datum-schema product
    library (lane D-S, gap-closure 2026-10-03).

    The locked cabol surface references builtins by [CALL "<name>"] string
    literals; this hook adds the [datum-schema-<module>] family to that
    existing surface, so a cabol artifact can reference a mined datum
    module and have the reference checked (not just parsed):

    {[
      CALL "datum-schema-vesting_datum_v1" RETURNING WS-TAG.
    ]}

    Resolution is check-time (transform), never runtime: a known module
    yields its declared primary Constr tag as an integer constant; an
    unknown module name inside the family fails with a located diagnostic
    naming near-miss modules. Names outside the family are untouched (the
    pre-existing "Unknown function" behavior). Additive: only names
    beginning [datum-schema-] change disposition. *)

type resolved = {
  schema : Family_datums.schema;
  canonical : string;  (** canonical [datum-schema-<snake>] spelling *)
}

(** [resolve "datum-schema-vesting_datum_v1"]: [Some r] when [name] is in
    the [datum-schema-*] family and the module is known (either spelling,
    case-insensitive); [None] otherwise. *)
val resolve : string -> resolved option

(** True when [name] is inside the [datum-schema-*] family (regardless of
    whether the module resolves). *)
val is_family_spelling : string -> bool

(** The declared primary Constr tag of a resolved module; [None] for
    shape-unrecorded modules (name known, no tag recorded). *)
val primary_tag : resolved -> int option

(** Located-diagnostic text for a family name that does not resolve:
    names the module and lists the nearest known module spellings. *)
val unknown_module_message : string -> string

(** Diagnostic text for a resolved module whose constr shape is not
    recorded in the library. *)
val unrecorded_shape_message : resolved -> string

(** Arity-misuse diagnostic texts (mirroring [tx-valid-from]'s rules). *)
val using_params_message : resolved -> string
val missing_returning_message : resolved -> string
