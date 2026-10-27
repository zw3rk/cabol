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
val check_ws_linkage_clashes :
  cbl57_active:bool ->
  Cabol_common.Ast.data_division Cabol_common.Ast.node ->
  unit

(** Lane 37 round 6 (controller decision 1 + user decision 2026-10-27):
    CBL-76 — refuse a numeric item (PIC 9 / S9, any digits, any level,
    WORKING-STORAGE and LINKAGE) with a non-numeric VALUE, located at
    the VALUE literal. No-op when CBL-57 is inactive (non-Cardano
    target). *)
val check_cbl76_numeric_values :
  cbl57_active:bool ->
  Cabol_common.Ast.data_division Cabol_common.Ast.node ->
  unit

(** Lane 37 round 7 (controller decision 1): the write-path
    greatest fixpoint over [paragraphs] and [entry_sentences]
    (flow-insensitive). Returns storage key to proven
    representation proofs. Pure: reads declarations from
    [context], writes nothing. *)
val collect_lane37_storage_kinds :
  Transform_context.context ->
  Cabol_common.Ast.paragraph Cabol_common.Ast.node list ->
  Cabol_common.Ast.sentence list list ->
  (string * [ `Int | `Bytes | `Bool | `List ] list) list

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

(** Lane 37 round 7 (controller decision 1): true iff the
    resolution [rd] reads a storage whose write-path fixpoint proofs
    include [Int]. The PIC gate is the caller's: the [Int] kind
    answer needs a numeric picture, the CBL-73 / delimiter tier-2
    rules need a missing one. *)
val lane37_storage_holds_int :
  Transform_context.context -> ws_read -> bool

(** Lane 37 round 7 (controller decision 5): the digit width of a
    LINKAGE scalar leaf read ([Some w] iff [name] denotes LINKAGE,
    is not an iteration binder, and its LINKAGE description proves
    [Int]), or [None]. *)
val lane37_linkage_int_width :
  Transform_context.context -> string -> int option

(** Lane 37 round 7 (controller decision 5): true iff binding the
    operand as a numeric STRING source must [PUnIData]-unwrap the
    read term first (direct LINKAGE reads and non-identity locals
    holding DATA; never accumulators or WS bindings). *)
val lane37_source_needs_unwrap :
  Transform_context.context -> Cabol_common.Ast.operand -> bool

(** Lane 37 round 8 (controller decision 2a): pre-pass observation
    point for the private [CABOL_DEBUG_OPERAND_KIND] debug hook —
    resolve each requested name with the real pre-pass context and
    print to stderr. Called once per compilation from
    [Transform.transform_program]; stderr only, never the term. *)
val lane37_debug_emit_prepass : Transform_context.context -> unit

(** Lane 37 round 8 (controller decision 2): ONE entry point to
    the run-time classifier for lanes 36/38 (and lane 37 itself).
    Built on the shared resolver
    ([resolve_ws_operand_for_classify]) and the write-path
    greatest fixpoint ([collect_lane37_storage_kinds], keyed by
    storage).

    Contract — the TYPED USE-SITE KIND (round 8, controller
    decision 2): what each answer guarantees about the value that
    TYPED use sites receive after the lowering's own read
    conversion. Typed use sites are: comparison and arithmetic
    operands (unwrapped by PIC), STRING/UNSTRING operands and
    delimiters, LENGTH OF operands, FUNCTION arguments prepared by
    PIC, and MOVE destinations into typed WS items.
    - [`Int]: typed use sites receive a UPLC Integer: an integer
      literal; a scalar WS storage whose every declaration is
      PIC 9/S9-shaped with an integer initial binding and whose
      every procedure write stores a proven integer; a
      PIC-converted binder (SEARCH index, integer PERFORM VARYING
      counter, integer EVALUATE MATCHING bind); or a LINKAGE
      PIC 9/S9 scalar leaf (a read-only datum the typed lowerings
      unwrap by PIC).
    - [`Bytes]: typed use sites receive a UPLC ByteString: an
      alphanumeric literal, a scalar WS storage with an
      alphanumeric-or-absent picture, bytes initial binding and
      all-bytes writes, a PIC-converted alphanumeric MATCHING
      bind, or a LINKAGE PIC X scalar leaf.
    - [`Bool]: the term is a UPLC Bool: a TRUE/FALSE literal or an
      allow-listed Bool builtin.
    - [`List]: typed list uses receive a UPLC list: an
      unsubscripted OCCURS table whose every write to the
      unsubscripted name stores a proven list.
    - [`Unknown]: no guarantee — write-unproven storages, table
      elements (Plutus Data until the use site unwraps), LINKAGE
      items without a proven PIC rule, SCRIPT-PARAMETERS/USAGE-DATA
      reads (Data), unproven FUNCTION results, raw (unconverted)
      binders, undeclared names, and refusal shapes.

    WS bindings hold native values, so a WS answer also describes
    raw reads ([GOBACK RETURNING] and any other raw position
    observes the same kind). LINKAGE leaves and PIC-converted
    MATCHING binds read as Plutus Data: a datum violating the
    declared PIC fails at the conversion at run time, at base as
    at HEAD. Raw positions of such bindings ([GOBACK RETURNING],
    Data-typed slots, CALL Data arguments) are OUTSIDE the
    guarantee — they observe Data.

    Target-independent (a representation truth, not a refusal);
    callers keep their own target gating. See the implementation
    for the [CABOL_DEBUG_OPERAND_KIND] debug hook, which prints
    the answer resolved in the real lowering context. *)
val operand_runtime_kind :
  Transform_context.context ->
  Cabol_common.Ast.operand ->
  [ `Int | `Bytes | `Bool | `List | `Unknown ]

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
