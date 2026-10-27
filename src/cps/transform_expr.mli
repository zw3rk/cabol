(** Explicit compatibility interface for {!module:Transform_expr}. *)

module Error = Transform_error
module Utils = Transform_utils
val fresh_var : string -> Cps_ast.var
val fresh_cont : string -> Cps_ast.cont
val mk_var : Cps_ast.var -> Cps_ast.term
val mk_value : Cps_ast.value -> Cps_ast.term
val is_empty_literal_operand : Cabol_common.Ast.operand -> bool
val same_ident : string -> string -> bool
val bind_primop :
  Cps_ast.primop ->
  Cps_ast.term list ->
  Cps_ast.var -> Cps_ast.term -> Cps_ast.term
val select_from_cached_fields :
  Cps_ast.term -> int list -> Cps_ast.term
val cached_linkage_field_access :
  Transform_context.context ->
  Field_resolver.resolution_result -> Cps_ast.term option
val field_access_from_result :
  Transform_context.context ->
  Field_resolver.resolution_result -> Cps_ast.term
type occurs_shape = OccursList | OccursMap | OccursMap2
val classify_occurs_group :
  Transform_context.context -> string -> occurs_shape

(** [generate_numeric_extraction base total_len offset length] extracts
    the left-anchored digit window [offset, offset+length) of a
    total_len-digit numeric base (DEF-B-03). *)
val generate_numeric_extraction :
  Cps_ast.term -> int -> int -> int -> Cps_ast.term

(** True when the identifier is registered as a REDEFINES of a base. *)
val is_redefines_field : Transform_context.context -> string -> bool

(** DEF-B-03: write path for numeric REDEFINES — splice [value_term]
    into the base field's digits; [None] when the target is not a
    REDEFINES field. *)
val redefines_splice_write :
  Transform_context.context ->
  string -> Cps_ast.term -> Cps_ast.term option

(** CBL-57 (user decision 2026-10-24): ONE RESOLUTION for write
    targets, shared by every write-lowering site.

    [classify_write_target] decides what storage a write lands on with
    exactly the resolution the lowering uses: [Local] for flow-local
    override bindings (genuine iteration binders, loop accumulators,
    the linkage-leaf read cache), REDEFINES chains followed first
    exactly like [transform_identifier], [WorkingStorage] for the
    preamble-bound WORKING-STORAGE entries ([ctx.vars] stays empty
    through the lowering), [Linkage base] when the write would fall
    back to the LINKAGE item (the silently-lost binding),
    [Undeclared] otherwise. Two rules share it (see [check_write_target]
    vs [check_plain_write_target] below). Because every write site
    calls these with the live lowering context, the refusal and the
    lowering cannot disagree. *)
type write_storage =
  | Local
  | WorkingStorage
  | Linkage of string
  | Undeclared

val classify_write_target :
  Transform_context.context -> string -> write_storage

(** WS-first, for writes the lowering binds through the WS-only
    [lookup_var]: refuse when the name classifies as LINKAGE storage,
    at the [target]-th written-operand location of the innermost
    statement. A LINKAGE-denoting name in [local_overrides] that is
    not a WS item and not a genuine iteration binder (a loop
    accumulator, the read cache) is refused too. No-op when CBL-57 is
    inactive (non-Cardano target). *)
val check_write_target :
  Transform_context.context -> target:int -> string -> unit

(** For every other value-write position: refuse when the
    REDEFINES-followed name denotes a LINKAGE item, unless it is a
    genuine iteration binder (SEARCH index / MAP key+value). WS
    membership does not save a plain write (plain reads resolve a
    WS/LINKAGE collision LINKAGE-first). No-op when CBL-57 is
    inactive. *)
val check_plain_write_target :
  Transform_context.context -> target:int -> string -> unit

(** The SET lowering writes the 88 condition's parent flag; refuse with
    the SET message form when that parent classifies as LINKAGE
    storage. No-op when CBL-57 is inactive. *)
val check_set_parent_write :
  Transform_context.context ->
  target:int -> string -> string -> unit

(** Raise the located CBL-57 error for a write the site already
    resolved to LINKAGE storage (MOVE CORRESPONDING into a matching
    LINKAGE group). No-op when CBL-57 is inactive. *)
val refuse_linkage_write_at :
  Transform_context.context ->
  target:int -> written:string -> linkage:string -> unit

(** CBL-61 (user decision 2026-10-25): refuse a data name declared in
    both WORKING-STORAGE and LINKAGE, reported at the later
    declaration and naming both. Runs on declarations, before
    lowering, so it fires before any CBL-57 refusal of that name.
    No-op when CBL-57 is inactive (non-Cardano target). *)
val check_ws_linkage_clashes : Transform_context.context -> unit

(** Lane 37 round 6 (controller decision 1 + user decision 2026-10-27):
    CBL-76 — refuse a numeric item (PIC 9 / S9, any digits, any level,
    WORKING-STORAGE and LINKAGE) with a non-numeric VALUE, located at
    the VALUE literal. No-op when CBL-57 is inactive (non-Cardano
    target). *)
val check_cbl76_numeric_values : Transform_context.context -> unit

(** Lane 37 round 6 (controller decision 2): true iff [name] may hold
    bytes after a procedure write — it is in the write-path pre-pass
    set ([collect_lane37_taint]). Consulted for scalar reads only;
    table-element reads keep their declared-pic rules. *)
val lane37_tainted : Transform_context.context -> string -> bool

(** Lane 37 round 6 (controller decision 2): the write-path pre-pass
    over [paragraphs] and [entry_sentences] (flow-insensitive, to a
    fixpoint for MOVE chains). Returns the uppercased names of
    WORKING-STORAGE items (and OCCURS tables, for source
    capability) that a procedure statement may store bytes into.
    Pure: reads declarations from [context], writes nothing. *)
val collect_lane37_taint :
  Transform_context.context ->
  Cabol_common.Ast.paragraph Cabol_common.Ast.node list ->
  Cabol_common.Ast.sentence list list ->
  string list

(** The [target]-th written-operand location of the innermost
    statement (the same resolution the CBL-57 refusal uses): by
    physical statement-node identity first, then the statement
    location, then a dummy location. Lets lane-31 static checks report
    at the operand with no new span machinery. *)
val write_operand_loc :
  Transform_context.context -> target:int -> Cabol_common.Ast.loc
val find_pic :
  Transform_context.context ->
  string -> Cabol_common.Ast.picture_string option
val find_data_desc :
  Transform_context.context ->
  string -> Cabol_common.Ast.data_description option

(** Lane 37 round 5 (controller decision, ONE resolution): the single
    WORKING-STORAGE read resolution shared by the lowering and the
    lane-37 classifiers. See the implementation for the case-by-case
    contract; in short: [WsLocal]/[WsScriptParam]/[WsLinkage] are
    non-WS bindings, [WsBare]/[WsQualified] carry the declaration
    that built the read binding, [WsAlias] carries the alias's own
    declaration with the extraction window over [base_name], and the
    [WsFault]/[WsUndeclared] cases keep today's lowering. *)
type ws_read =
  | WsLocal of Cps_ast.var
  | WsScriptParam of string
  | WsLinkage of Field_resolver.resolution_result
  | WsBare of Cabol_common.Ast.data_description option
  | WsQualified of string * Cabol_common.Ast.data_description
  | WsAlias of {
      alias : Cabol_common.Ast.data_description option;
      base_name : string;
      info : Redefines_types.redefines_info;
      whole : bool;
    }
  | WsFaultFieldNotFound of string
  | WsFaultUnresolved of string
  | WsUndeclared

(** ONE resolution for a bare name, in [transform_identifier]'s
    order (overrides, REDEFINES, binders, LINKAGE, WS). *)
val resolve_ws_name :
  Transform_context.context -> Cabol_common.Ast.identifier -> ws_read

(** ONE resolution for single-level [field OF record]. *)
val resolve_ws_qualified :
  Transform_context.context ->
  Cabol_common.Ast.identifier ->
  Cabol_common.Ast.identifier ->
  ws_read

(** ONE resolution for [field OF r1 OF ...] (the bare fallback —
    multi-level qualification emits no qualified binding). *)
val resolve_ws_multi :
  Transform_context.context ->
  Cabol_common.Ast.identifier ->
  Cabol_common.Ast.identifier list ->
  ws_read

(** ONE resolution for a STRING/UNSTRING/LENGTH OF operand. *)
val resolve_ws_operand :
  Transform_context.context -> Cabol_common.Ast.operand -> ws_read

(** Lane 37 round 6 (R3 F3, controller decision 4): the resolution
    lane-37 classifiers use for an operand — the shared
    [resolve_ws_operand] answer, except a carrying override (an
    identity local that is not a genuine iteration binder, holding
    the SAME item's value) re-resolves to the item's own
    declaration. The lowering is untouched: it keeps reading the
    override variable. *)
val resolve_ws_operand_for_classify :
  Transform_context.context -> Cabol_common.Ast.operand -> ws_read

(** Lane 37 round 6 (controller addendum B): ONE entry point to the
    run-time representation classifier, for lanes 36/38 (and lane 37
    itself). Built on the shared resolver
    ([resolve_ws_operand_for_classify], hence F3-aware) and the
    write-path pre-pass ([lane37_tainted]).

    Contract — what each answer guarantees about the operand's
    COMPILED term, evaluated without any use-site unwrap:
    - [`Int]: the term is a UPLC Integer on every reaching path:
      an integer literal, or a scalar whose initial binding is an
      integer, that is not write-tainted (no procedure store can
      put bytes in it) and whose declaration is not a
      byte-binding usage.
    - [`Bytes]: the term is a UPLC ByteString on every reaching
      path: an alphanumeric literal, or an untainted scalar whose
      initial binding is bytes.
    - [`Bool]: the term is a UPLC Bool: a TRUE/FALSE literal.
    - [`Unknown]: anything else — write-tainted scalars (either
      representation may arrive), table elements and MAP-OF
      lookups (Plutus Data until the use site unwraps),
      LINKAGE/SCRIPT-PARAMETERS/USAGE-DATA reads (Data),
      FUNCTION results (the builtin table mixes all shapes),
      undeclared names, and refusal shapes.
    Target-independent (a representation truth, not a refusal);
    callers keep their own target gating. *)
val operand_runtime_kind :
  Transform_context.context ->
  Cabol_common.Ast.operand ->
  [ `Int | `Bytes | `Bool | `Unknown ]

(** Lane 37 round 4: true iff the description's bound value is a
    UPLC integer (mirror of [Transform_perf.scalar_default]). *)
val ws_desc_binds_integer : Cabol_common.Ast.data_description -> bool

(** Lane 37 round 7 (review R4 F4, controller decision 4): true iff
    the description has subordinate DATA items — a level-88
    condition-name child never makes an item a group. *)
val has_data_children : Cabol_common.Ast.data_description -> bool
val find_datum_description :
  (Cabol_common.Ast.identifier * Cabol_common.Ast.loc
   * Cabol_common.Ast.data_entry Cabol_common.Ast.node list) list ->
  string -> Cabol_common.Ast.data_description option
val transform_identifier :
  Transform_context.context ->
  Cabol_common.Ast.identifier -> Cps_ast.term
val transform_operand :
  Transform_context.context ->
  Cabol_common.Ast.operand -> Cps_ast.term
val transform_arith_op :
  Cabol_common.Ast.arithmetic_op -> Cps_ast.primop
val is_linkage_field_expr :
  Transform_context.context ->
  Cabol_common.Ast.arithmetic_expr Cabol_common.Ast.node -> bool
val is_bytestring_expr :
  Transform_context.context ->
  Cabol_common.Ast.arithmetic_expr Cabol_common.Ast.node -> bool
val is_txoutref_data_expr :
  Transform_context.context ->
  Cabol_common.Ast.arithmetic_expr Cabol_common.Ast.node -> bool
val maybe_unwrap_int :
  bool ->
  Cps_ast.var ->
  (Cps_ast.var -> Cps_ast.term) -> Cps_ast.term
val maybe_unwrap_bs :
  bool ->
  Cps_ast.var ->
  (Cps_ast.var -> Cps_ast.term) -> Cps_ast.term
val lift_operand_to_data :
  Transform_context.context ->
  Cabol_common.Ast.operand -> Cps_ast.term
val transform_arith_expr :
  Transform_context.context ->
  Cabol_common.Ast.arithmetic_expr Cabol_common.Ast.node ->
  Cps_ast.term
val cond_contains_walker :
  Transform_context.context ->
  Cabol_common.Ast.identifier ->
  Cps_ast.term -> Cps_ast.term
val transform_condition :
  Transform_context.context ->
  Cabol_common.Ast.condition Cabol_common.Ast.node -> Cps_ast.term
