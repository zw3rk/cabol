(** Compile-time script-parameter application (R4-P0).

    Design review (RESIDUAL-CLOSURE 2026-10-05, R4-parameterization-design/
    DESIGN-REVIEW.md) option (i-a): a deployment sidecar supplies raw Plutus
    Data values for declared LEADING binders at compile time; the compiler
    substitutes them PRE-optimize (so constant folding treats parameters as
    constants) and the APPLIED instance is the only deployable artifact —
    hash-after-apply, never the unapplied form.

    Binder-order law: parameter binders are LEADING; application removes
    leading binders; the instance's remaining entry binders are the
    program's. FAM-2 wall: this module carries VALUES only — no identity
    is ever derived from a parameter; identity still arrives from the
    script context at runtime.

    Effect boundary: pure. No filesystem, no process. The sidecar TEXT is
    passed in by the caller (CLI flag wiring lands with the R4-P1 language
    spellings, per the recorded design realignment). *)

(** A parsed deployment sidecar: one file per deployment. *)
type sidecar = {
  sc_path : string;
  (** The deployment file's path — used as the diagnostic filename. *)
  sc_text : string;
  (** The raw sidecar text — kept so [bind] can locate errors at the
      offending entry. *)
  sc_entries : (string * Cabol_uplc.Uplc_ast.data) list;
  (** Ordered (name, value) entries, in sidecar (declaration) order. *)
}

(** Sidecar contract (design review §4 item 2): JSON, one file per
    deployment:
    {[
      {"params": [ {"name": "fee", "data": "182a"},
                   {"name": "owner", "data": "5820..."} ]}
    ]}
    - [data] is Plutus Data CBOR hex (optional [0x] prefix, case-
      insensitive; whitespace inside the hex is ignored). Values decode
      through [Cabol_kernel.Plutus_data_cbor] (fail-closed). The canonical
      rendering digested by [digest] is encoding-independent: values are
      re-rendered as a canonical data literal ([canonical_rendering]), so
      two spellings of the same Data value yield one digest.
    - Order is declaration order; entry names must match the artifact's
      declared list exactly ([bind] enforces: unknown, missing, duplicate,
      and out-of-order names are hard located errors).
    - The file is referenced by CLI flag, never inlined into source.
    - Strict shape: unknown keys (top level or per entry) are errors —
      fail-closed, matching the exact-match name law. *)

val parse_sidecar :
  path:string -> text:string -> (sidecar, Diagnostic.t list) result
(** Parse and structurally validate sidecar text. JSON syntax/shape errors
    are [BE-PARAM-SIDECAR], located in the sidecar file (parser position
    when the JSON parser reports one; entry-name scan otherwise). A value
    that is not decodable Plutus Data CBOR is [BE-PARAM-DATA], located at
    its entry. *)

val bind :
  declared:string list ->
  sidecar:sidecar ->
  (Backend_config.script_param list, Diagnostic.t list) result
(** Match a parsed sidecar against a declaration (the artifact's declared
    binder names, in order) producing valued [Backend_config.script_param]s.
    Count mismatch is [BE-PARAM-ARITY]; an unknown or out-of-order name is
    [BE-PARAM-NAME]; both located in the sidecar file. Every returned
    parameter is valued — a sidecar supplies all values or the compile is
    refused. *)

val parse_and_bind :
  declared:string list ->
  path:string ->
  text:string ->
  (Backend_config.script_param list, Diagnostic.t list) result
(** [parse_sidecar] then [bind]. *)

(** Expected shape of a sidecar value: any Data, an integer, or a byte
    string with an optional exact length. *)
type param_shape = Any_data | Integer_data | Bytes_data of int option

type param_expect = {
  pe_name : string;
  pe_shape : param_shape;
  pe_label : string;
      (** The predicate after the quoted name, e.g.
          ["is declared PaymentKeyHash (28 bytes)"]. *)
}

val check_types :
  ?sidecar:string * string ->
  expect:param_expect list ->
  Backend_config.script_param list ->
  Diagnostic.t list
(** Ruling of 2026-10-13: one [BE-PARAM-TYPE] error per valued parameter
    (paired with [expect] by name) whose Data does not fit its shape.
    A bound parameter with no [expect] entry is not checked; an entry
    with no bound parameter gives nothing; neither length nor order
    matters. Errors follow the order of the bound parameters. Message: ["parameter '<n>' <label>, but the sidecar value
    is <what>"]. [?sidecar] is [(path, text)]; with it the error is
    located at the first occurrence of the quoted name (column from 0),
    without it there is no location. Unvalued parameters pass. *)

val declared_names : Backend_config.script_param list -> string list

val canonical_data : Cabol_uplc.Uplc_ast.data -> string
(** The encoding-independent canonical data literal used by
    [canonical_rendering] (see its documentation for the grammar). *)

val all_valued : Backend_config.script_param list -> bool

val unvalued_names : Backend_config.script_param list -> string list

val canonical_rendering : Backend_config.script_param list -> string
(** The canonical params rendering digested by [digest]: JSON
    [ {"params":[...]} ] in declaration order, each valued entry
    [ {"name":"<n>","data":"<canonical data literal>"} ] and each unvalued
    entry [ {"name":"<n>"} ], no whitespace. The data literal is the
    encoding-independent structural form [canonical_data]: [i(<int>)] for
    integer data, [b(<lowercase hex>)] for bytestring data, [con(<tag>;
    <fields>)] for constructors, [[<elements>]] for lists and
    [{<key>=<value>; ...>} (sorted-by-rendering)] for maps — so identical
    declared values produce identical digests regardless of sidecar
    formatting or CBOR encoding. *)

val digest : Backend_config.script_param list -> string
(** sha256 hex ([Cabol_common.Sha256]) of [canonical_rendering]. This is
    the envelope's [params_digest]: recorded next to [build_fingerprint],
    but the DEPLOYMENT hash is the applied instance's own hash — the
    digest pins WHICH values were applied, never substitutes for
    hash-after-apply. *)

val check_declared_binders :
  ?language_id:string ->
  declared:Backend_config.script_param list ->
  entry_binders:string list ->
  unit ->
  Diagnostic.t list
(** Binder-order law check for [Compile]: every declared name must equal
    the corresponding leading entry of the program's entry binders. Any
    mismatch (including more declared parameters than entry binders) is a
    hard located [BE-PARAM-BINDER] error naming the index, the expected
    and the found binder. *)

val apply_leading :
  Cabol_uplc.Uplc_ast.program ->
  values:Cabol_uplc.Uplc_ast.data list ->
  (Cabol_uplc.Uplc_ast.program, string) result
(** Substitute the LEADING [Lambda] binders of [program]'s term with the
    given raw Data values as constants, left to right
    ([Constant (Data d)] — closed values, so the substitution is
    capture-safe by construction). [Error] when the term runs out of
    leading lambdas before the values (arity defence; [Compile] refuses
    with [BE-PARAM-ARITY] before codegen ever reaches this). The result's
    leading binders are the program's remaining entry binders. *)
