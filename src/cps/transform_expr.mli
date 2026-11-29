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

(** CBL-77/A3: the picture of the declaration the shared resolution
    finds for [op] — the ONE picture every operator/kind dispatch on
    a name reads. *)
val cbl77_dispatch_pic :
  Transform_context.context ->
  Cabol_common.Ast.operand -> Cabol_common.Ast.picture_string option

(** D1 (lane 39 round 4): true when exactly one denotable DATA DIVISION
    declaration carries [name] (case-insensitive, 88s excluded). *)
val cbl77_single_data_declaration : Transform_context.context -> string -> bool

(** DEF-B-03: write path for numeric REDEFINES — splice [value_term]
    into the base field's digits; [None] when the target is not a
    REDEFINES field. *)
val redefines_splice_write :
  Transform_context.context ->
  string -> Cps_ast.term -> Cps_ast.term option

(** Lane 76 r7: record a write through a REDEFINES alias into its
    base field (whole window: the value's representation; partial
    window: native integer). *)
val lane76_record_splice_write :
  Transform_context.context ->
  string -> Transform_context.lane76_value_repr -> unit

(** G3.3: the TLet name a [SetCondition id] write targets (bare
    merge-key binding for singly-declared parents, qualified top
    binding otherwise) — the loop accumulator threads this. *)
val set_condition_write_name : Transform_context.context -> string -> string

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
  Transform_context.context ->
  ?introduction:bool ->
  ?varying_intro:bool ->
  target:int ->
  string ->
  unit

(** For every other value-write position: refuse when the
    REDEFINES-followed name denotes a LINKAGE item, unless it is a
    genuine iteration binder (SEARCH index / MAP key+value). WS
    membership does not save a plain write (plain reads resolve a
    WS/LINKAGE collision LINKAGE-first). No-op when CBL-57 is
    inactive. *)
val check_plain_write_target :
  Transform_context.context ->
  ?introduction:bool ->
  target:int ->
  string ->
  unit

(** Lane 69 r8, rule 1: record an unbound write emission for a
    WS-first counter/target position (INSPECT TALLYING and REPLACING
    target) at its own written-operand span, in lowering order (no
    CPS effect). Only [R_unknown] names are recorded. *)
val record_cbl84_unbound_write :
  Transform_context.context -> target:int -> string -> unit

(** Lane 69 r10 (R9-B3): tag a plain-write TLet for a user name (see
    the [.ml] comment). The [target] is the destination's
    written-operand index; [node] is the built TLet. *)
val tag_plain_write_binder :
  Transform_context.context ->
  target:int ->
  string ->
  Cps_ast.term ->
  unit

(** Lane 69 r10 (R9-B3): tag every [TLet] binder of [name] in an
    already-built term (see the [.ml] comment). The term is returned
    unchanged. *)
val tag_write_binders_deep :
  Transform_context.context ->
  target:int ->
  string ->
  Cps_ast.term ->
  unit

(** For a qualified write destination: refuse when the qualifiers
    resolve to LINKAGE storage (CBL-57, like a bare LINKAGE write),
    before the transform's unimplemented-qualified-write Unsupported
    (which stays for WORKING-STORAGE qualified writes). No-op when
    CBL-57 is inactive. *)
val check_qualified_write_target :
  Transform_context.context ->
  target:int -> string -> string list -> unit

(** The SET lowering writes the 88 condition's parent flag; refuse with
    the SET message form when that parent classifies as LINKAGE
    storage. No-op when CBL-57 is inactive. *)
val check_set_parent_write :
  Transform_context.context ->
  target:int -> string -> string -> unit

(** S4 (lane 40 r3, review N2): refuse a MATCHING arm bind whose name
    denotes more than one DATA DIVISION declaration with conflicting
    bind conversions, with CBL-77 at the binder's span ([loc]).
    Same-conversion duplicates keep first-match (lane 39 A2). No-op
    when CBL-57 is inactive. *)
val check_cbl77_match_bind :
  Transform_context.context ->
  loc:Cabol_common.Ast.loc -> string -> unit

(** The [target]-th written-operand location of the innermost
    statement (recorded by the parser, looked up by statement-node
    identity with the statement-location fallback): the exact span
    CBL-57 reports, reused by the CBL-62 destination refusals and the
    CBL-63/64/65 static checks so every rule points at the written
    operand with no new span machinery. *)
val write_operand_loc :
  Transform_context.context ->
  target:int -> Cabol_common.Ast.loc

(** Raise the located CBL-57 error for a write the site already
    resolved to LINKAGE storage (MOVE CORRESPONDING into a matching
    LINKAGE group). No-op when CBL-57 is inactive. *)
val refuse_linkage_write_at :
  Transform_context.context ->
  target:int -> written:string -> linkage:string -> unit

(** H2/H4: ONE shared MOVE CORRESPONDING group lookup + leaf pairing
    for the lowering, the proof collector and every other
    CORRESPONDING consumer. *)
type corr_group =
  | Corr_ws of string * Cabol_common.Ast.data_entry Cabol_common.Ast.node list
  | Corr_linkage of Cabol_common.Ast.data_entry Cabol_common.Ast.node list

val corr_find_group :
  Transform_context.context -> string -> corr_group option

val corr_group_subs :
  corr_group -> Cabol_common.Ast.data_entry Cabol_common.Ast.node list

val corr_group_top : corr_group -> string option

val corr_leaf_paths :
  Cabol_common.Ast.data_entry Cabol_common.Ast.node list ->
  (string * string list) list

val corr_match_pairs :
  (string * string list) list ->
  (string * string list) list ->
  ((string * string list) * (string * string list)) list

val corr_storage_binding :
  string option -> string -> string -> string

type group_move_leaf = {
  gm_name : string;
  gm_kind : [ `Num of int | `Alpha of int ];
}

val group_move_leaf_width : group_move_leaf -> int

type group_move_shape = {
  gms_src_top : string;
  gms_dst_top : string;
  gms_src : group_move_leaf list;
  gms_dst : group_move_leaf list;
}

type group_move_decision =
  | GmBytes of group_move_shape
  | GmHistorical
  | GmRefuse of string

val group_move_decide :
  Transform_context.context -> string -> string -> group_move_decision

val group_move_dest_bindings :
  Transform_context.context -> string -> group_move_leaf -> string list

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

(** Lane 45 G3: CBL-78 — refuse a BYTE-STRING item (any level,
    WORKING-STORAGE only) with a numeric or boolean VALUE, located at
    the VALUE literal. No-op when CBL-57 is inactive (non-Cardano
    target). *)
val check_cbl78_bytestring_values :
  cbl57_active:bool ->
  Cabol_common.Ast.data_division Cabol_common.Ast.node ->
  unit

(** Lane 45 R5: CBL-80 — refuse a numeric item (any usage, any level,
    WORKING-STORAGE only) whose integer VALUE does not fit its PIC
    (more digits than the picture holds, or a negative VALUE on an
    unsigned picture), located at the VALUE literal. No-op when
    CBL-57 is inactive (non-Cardano target). *)
val check_cbl80_numeric_value_fits :
  cbl57_active:bool ->
  Cabol_common.Ast.data_division Cabol_common.Ast.node ->
  unit

(** CBL-77 (user decision 2026-10-30, "Refuse ambiguous names"):
    refuse a bare data-name reference with more than one DATA
    DIVISION declaration it could denote, or a qualified reference
    still matching more than one declaration, located at the
    reference. No-op when CBL-57 is inactive (non-Cardano target).
    Lane 69 r9, rule FIX-3: [~introduction:true] marks a binding
    site (pattern/MATCHING binder, VARYING introduction), which is
    exempt from the reference checks against every declaration
    kind — only multi-declaration ambiguity still refuses. Lane 69
    r21 (controller correction): [~varying_intro:true] marks a
    PERFORM VARYING introduction, which stays a reference — a
    case-only spelling over a declared WS item refuses CBL-84. *)
val check_cbl77_bare :
  Transform_context.context ->
  ?loc:Cabol_common.Ast.loc ->
  ?introduction:bool ->
  ?varying_intro:bool ->
  string ->
  unit

(** CBL-77 for a whole operand (bare, qualified, array, FUNCTION
    arguments — the FUNCTION name itself is never a data
    reference). *)
val check_cbl77_operand :
  Transform_context.context ->
  ?loc:Cabol_common.Ast.loc ->
  Cabol_common.Ast.operand ->
  unit

(** CBL-77 for an 88 condition-name reference ([cond] with its parent
    [var_name], empty for a bare reference). *)
val check_cbl77_cond :
  Transform_context.context ->
  ?loc:Cabol_common.Ast.loc ->
  string ->
  string ->
  unit

(** CBL-77 reference pre-pass: walk every PROCEDURE DIVISION
    statement in source order with lowering binder scopes, refusing
    the first ambiguous reference. Runs before the CBL-61
    declaration check, so an ambiguous reference reports CBL-77,
    never CBL-61. No-op when CBL-57 is inactive. *)
val check_cbl77_program :
  Transform_context.context -> Cabol_common.Ast.program -> unit

(** Lane 69 r7 (controller ruling 2026-11-12, shrink the seam): the
    MAP-OF key/value definition-site span for the post-splice scope
    check — the binder's own token span when recorded, else the
    installing statement's span. *)
val cbl84_map_binder_span :
  Transform_context.context -> Cabol_common.Ast.loc -> string -> Cabol_common.Ast.loc

(** Lane 69 r7: post-splice flow-scope CBL-84 check. Walks the final
    spliced CPS against the lowering's recorded binder installs and
    unbound-name emissions, refusing the first case-only mismatch in
    lowering order. No-op off the Cardano target and when the
    lowering installed no flow-local binder. *)
val check_cbl84_flow_scope :
  Transform_context.context -> Cps_ast.term -> unit

(** Lane 37 round 7 (controller decision 1): the write-path
    greatest fixpoint over [paragraphs] and [entry_sentences]
    (flow-insensitive). Returns storage key to proven
    representation proofs plus X2 built-in dropped names (uppercase)
    plus every targeted storage key (lane 34 round 8: written keys
    for the WS-USAGE-DATA gate) plus the lane-34 round-9 void
    spellings and written-DATA join plus the lane-34 round-11
    program-wide re-bind counts. Pure: reads declarations from
    [context], writes nothing. *)
val collect_lane37_storage_kinds :
  Transform_context.context ->
  Cabol_common.Ast.paragraph Cabol_common.Ast.node list ->
  Cabol_common.Ast.sentence list list ->
  (string * [ `Int | `Bytes | `Bool | `List ] list) list * string list
  * string list * string list * (string * int) list
  * (string * [ `Int | `Bytes | `Data | `Unknown ]) list

val find_pic :
  Transform_context.context ->
  string -> Cabol_common.Ast.picture_string option

(** Shared array-element unwrap decision (DEBT-CBL-DATA-ARRAY-
    BUILTIN-ARGS R3): [Some primop] exactly when [op] is an OCCURS
    element read, [None] otherwise. *)
val array_elem_unwrap_primop :
  Transform_context.context ->
  Cabol_common.Ast.operand -> Cps_ast.primop option

(** Wrap-side sibling of the item above (DEBT-CBL-DATA-ARRAY-
    REMAINDER G3): [Some primop] exactly when [op] is an OCCURS
    element, the [PIData]/[PBData] constructor for the array's
    declared PIC. *)
val array_elem_wrap_primop :
  Transform_context.context ->
  Cabol_common.Ast.operand -> Cps_ast.primop option

(** Round 11 (controller decision B3): the scalar-shaped element
    declaration an OCCURS element read observes (the qualified chain
    the read binds for a qualified array, else the bare array's
    declaration); [None] for group elements and linkage/undeclared
    arrays. *)
val lane37_element_desc :
  Transform_context.context ->
  Cabol_common.Ast.operand ->
  string ->
  Cabol_common.Ast.data_description option
val find_data_desc :
  Transform_context.context ->
  string -> Cabol_common.Ast.data_description option

(** Round 9 (controller decision 2): ONE WS read resolution — the
    declaration an operand read binds. [D_bare] wraps lane 29's
    [resolve_bare_decl] (overrides, REDEFINES, SCRIPT-PARAMETERS,
    LINKAGE, SELECT, WORKING-STORAGE chain, unknown); [D_linkage_qual]
    a LINKAGE qualified access; [D_ws_qual] the qualified-binding
    chain; the [D_fault] cases the DEF-B-12 / C-1 faults the lowering
    raises. Qualifier-dropping reads fall back to [D_bare] of the
    field, exactly like the lowering. *)
type resolved_decl =
  | R_override of (string * Transform_context.binding_kind)
  | R_redefines of Redefines_types.redefines_info
  | R_script_param of string
  | R_linkage of Field_resolver.resolution_result
  | R_select of string
  | R_ws of Cabol_common.Ast.data_description list
  | R_unknown

type operand_decl =
  | D_bare of resolved_decl
  | D_linkage_qual of Field_resolver.resolution_result
  | D_ws_qual of Cabol_common.Ast.data_description list
  | D_fault_field_not_found of string
  | D_fault_unresolved of string

(** The shared operand resolution: the lowering
    ([transform_identifier], [transform_operand]'s qualified arms),
    lane 29's binding-kind/CBL-62 classification and lane 37's
    [operand_runtime_kind] all call this — never a second resolver. *)
val resolve_operand_decl :
  Transform_context.context -> Cabol_common.Ast.operand -> operand_decl

(** Lane 44 r8 (G1): every OCCURS ... INDEXED BY name declared in
    the context's DATA DIVISION entries (WORKING-STORAGE and
    LINKAGE, at any nesting level). Exemption-only input for the
    undeclared-comparison refusal; the lowering never resolves
    through it. *)
val collect_data_index_names : Transform_context.context -> string list

(** Lane 65 (ITEM A): the INDEXED BY index name declared on the
    table's own OCCURS clause ([None] when absent or unknown). *)
val first_indexed_by_name :
  Transform_context.context -> string -> string option

(** Lane 65 (ITEM A): every index a SEARCH over the table steps,
    primary first (see implementation note for the VARYING and
    implicit-index rules). *)
val search_stepped_indices :
  Transform_context.context -> string -> string option -> string list

(** Lane 65 r2 (B2/B4): whether a [SEARCH ... VARYING] name reads as
    a plain integer in the pre-SEARCH context (flow-local binder,
    declared [INDEXED BY] name, or numeric-picture data item). *)
val search_varying_reads_as_integer :
  Transform_context.context -> string -> bool

(** Lane 65 r2 (B2): whether the [VARYING] entry read arrives as Data
    (LINKAGE-denoting, unshadowed) and needs a [PUnIData] unwrap. *)
val search_varying_is_data : Transform_context.context -> string -> bool

(** Lane 65 r3 (N1): whether [SEARCH ... VARYING v] over [table_name]
    uses a name nothing declares (undeclared on an INDEXED BY table;
    tables without one always answer false). *)
val search_varying_is_undeclared :
  Transform_context.context -> string -> string -> bool

(** Lane 65 r3 (N1): located CBL-83 refusal for an undeclared
    [SEARCH ... VARYING] name on an INDEXED BY table. Returns the
    recorded flow searchref sequence ([None] when the VARYING
    occurrence is declaration-bound or unrecorded). *)
val refuse_undeclared_search_varying :
  Transform_context.context -> string -> string -> int option

(** The declared picture an [EVALUATE MATCHING] arm bind converts by
    (round 12, F3): the picture of the declaration the shared bare
    resolution binds; [None] when the bind shadows no declared
    picture. *)
val lane37_bind_pic :
  Transform_context.context -> string -> string option

(** Lane 40 P3: the MAP-OF declaration an [EVALUATE MATCHING] arm
    bind observes — the first-match declaration, like the bind's
    picture rule. *)
val bind_map_decl :
  Transform_context.context -> string -> Cabol_common.Ast.map_decl option

(** Lane 37 round 15 (controller decision J1): the ONE function
    lane 37's decided checks and values read — only what the lowering
    itself reads, never a name scan. Unknown means MAIN's term and
    outcome. *)
val lowered_desc_of_decl :
  Transform_context.context ->
  Cabol_common.Ast.operand ->
  operand_decl ->
  Cabol_common.Ast.data_description option

(** Main-side descriptor (controller decision J2): historical
    first-match WS homonym for H_other/R_select and REDEFINES windows.
    Lane 37 must not call this. *)
val ws_desc_of_decl :
  Transform_context.context ->
  Cabol_common.Ast.operand ->
  operand_decl ->
  Cabol_common.Ast.data_description option

(** True iff the read binds through a REDEFINES window (through a
    carrying override, the shadowed holding decides). *)
val decl_is_redefines_alias :
  Transform_context.context ->
  Cabol_common.Ast.operand ->
  operand_decl ->
  bool

(** Lane 37 round 7 (controller decision 1): true iff the shared
    resolution [decl] of operand [op] reads a storage whose
    write-path fixpoint proofs include [Int]. The PIC gate is the
    caller's: the [Int] kind answer needs a numeric picture, the
    CBL-73 / delimiter tier-2 rules need a missing one. *)
val lane37_storage_holds_int :
  Transform_context.context ->
  Cabol_common.Ast.operand ->
  operand_decl ->
  bool

(** Lane 76 r7: the REACHING representation of a MOVE source
    operand — the representation of the value that actually reaches
    the MOVE. See the implementation comment for the arms. *)
val lane76_reaching_repr :
  Transform_context.context ->
  Cabol_common.Ast.operand ->
  Transform_context.lane76_value_repr

(** Lane 76 r7: the representation of an already-built stored term.
    See the implementation comment. *)
val lane76_repr_of_term :
  Transform_context.context ->
  Cps_ast.term -> Transform_context.lane76_value_repr

(** Lane 76 r7: the representation a MAP loop binder holds. See
    the implementation comment. *)
val lane76_map_binder_repr :
  Transform_context.context ->
  Cabol_common.Ast.identifier -> Transform_context.lane76_value_repr

(** Lane 76 r7: the representation of a WORKING-STORAGE preamble
    initial-value term — the exact mirror of
    [Transform_perf.scalar_default]: an integer VALUE (even under
    USAGE DATA) or a value-less numeric picture binds a native
    integer; a literal, LOW-VALUE or empty VALUE binds a native
    bytestring. Anything else (OCCURS list builds and other
    non-scalar shapes) answers [Lane76_unknown]: bare table names
    never reach the scalar consumers (CBL-62 refuses them first). *)
val lane76_repr_of_init_term :
  Cps_ast.term -> Transform_context.lane76_value_repr

(** Lane 37 round 7 (controller decision 5): the digit width of a
    LINKAGE scalar leaf read ([Some w] iff [name] denotes LINKAGE,
    is not an iteration binder, and its LINKAGE description proves
    [Int]), or [None]. *)
val lane37_linkage_int_width :
  Transform_context.context -> string -> int option

(** Lane 45 R1/R2/R4: true iff a description declares a scalar WS
    USAGE BINARY/DATA numeric item — the shape a CBL-79
    character-role refusal reasons about. *)
val ws_desc_is_binary_data_int :
  Cabol_common.Ast.data_description -> bool

(** Lane 45 R1/R2/R4: [Some (name, usage, pic)] iff [op] reads a
    scalar WS USAGE BINARY/DATA numeric item that holds an integer
    (proven [Int] kind). [name] is the authored spelling, [usage]
    ["BINARY"] or ["DATA"], [pic] the declared picture; [None] keeps
    today's path. *)
val binary_data_int_operand :
  Transform_context.context ->
  Cabol_common.Ast.operand ->
  (string * string * string) option

(** Lane 45 R4: [Some (name, usage, pic)] iff [op] reads a scalar WS
    USAGE BINARY/DATA numeric item whose INITIAL binding is an
    integer. Used only for INSPECT targets (TALLYING and REPLACING). *)
val binary_data_int_decl_operand :
  Transform_context.context ->
  Cabol_common.Ast.operand ->
  (string * string * string) option

(** Round 12 (controller decision F3): the LINKAGE declaration chain
    of the datum [name] — the shared hierarchical resolution's own
    chain, never a bare scan; [None] when [name] does not resolve or
    the chain no longer walks. *)
val lane37_datum_chain :
  Transform_context.context ->
  string ->
  Cabol_common.Ast.data_description list option

(** Round 12 (controller decision F3): the picture of the LINKAGE
    datum an override holding names; [None] for non-linkage holdings
    or when the chain no longer walks. *)
val lane37_holding_linkage_pic :
  Transform_context.context -> string -> string option

(** Round 11 (controller decision B4): the proven kind of a LINKAGE
    leaf description (PIC 9/S9 scalar is [Int], PIC X scalar is
    [Bytes], anything else [Unknown]). *)
val lane37_linkage_desc_kind :
  Cabol_common.Ast.data_description ->
  [ `Int | `Bytes | `Unknown ]

(** Round 11 (controller decision B4): the LINKAGE leaf description
    the read [op] binds through the shared resolution (the last
    declaration of the resolved LINKAGE chain); [None] for
    non-linkage resolutions or unwalkable declarations. *)
val lane37_linkage_leaf_of_decl :
  Transform_context.context ->
  Cabol_common.Ast.operand ->
  operand_decl ->
  Cabol_common.Ast.data_description option

(** Lane 40 P3: the MAP-OF declaration a map operand references —
    through the shared operand resolution (see the implementation
    note at the definition). *)
val map_decl_of_operand :
  Transform_context.context ->
  Cabol_common.Ast.operand -> Cabol_common.Ast.map_decl option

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

(** Lane 38 R6 R2: the read site a [operand_runtime_kind] answer is
    for. Comparison and arithmetic reads of CURRENT-POLICY-ID and the
    minting payload symbols ignore statement writes in the lowering
    ([`Bytes]); every other read ([`Other], the default) sees the
    write (the shared write-aware answer). *)
type operand_read_site = [ `Compare | `Arith | `Other ]

(** Lane 37 round 8 (controller decision 2), round 9 (controller
    decision 2): ONE entry point to the run-time classifier for
    lanes 36/38 (and lane 37 itself). Built on the shared
    resolution ([resolve_operand_decl] with the one override
    rule) and the write-path greatest fixpoint
    ([collect_lane37_storage_kinds], keyed by storage).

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
      counter, integer EVALUATE MATCHING bind); a MAP-OF INTEGER
      iteration binder (lane 34 round 6); or a LINKAGE
      PIC 9/S9 scalar leaf (a read-only datum the typed lowerings
      unwrap by PIC).
    - [`Bytes]: typed use sites receive a UPLC ByteString: an
      alphanumeric literal, a scalar WS storage with an
      alphanumeric-or-absent picture, bytes initial binding and
      all-bytes writes, a PIC-converted alphanumeric MATCHING
      bind, a MAP-OF BYTESTRING iteration binder (lane 34 round
      6), or a LINKAGE PIC X scalar leaf.
    - [`Bool]: the term is a UPLC Bool: a TRUE/FALSE literal or an
      allow-listed Bool builtin.
    - [`List]: typed list uses receive a UPLC list: an
      unsubscripted OCCURS table — or a field with an OCCURS
      ancestor or its own OCCURS, read unsubscripted — whose
      owning table's every write stores a proven list. A
      subscripted element read answers its element kind instead
      (see below).
    - [`Data]: the term is a UPLC Data value: a MAP-OF DATA
      iteration binder, a SELECT-bound name (every SELECT form
      binds a Data term), or a scalar WS USAGE DATA item (lane 34
      round 6). Data = Data comparisons keep compiling; a Data
      operand compared with a proven numeric or alphanumeric is
      CBL-67.
    - [`Unknown]: no guarantee — write-unproven storages,
      unproven table reads (never [Int]/[Bytes]/[Bool]), unproven
      table elements (Plutus Data until the use site unwraps),
      LINKAGE items without a proven PIC rule (LINKAGE USAGE DATA
      included: unwrapped by the other operand's kind),
      SCRIPT-PARAMETER reads (Data), unproven FUNCTION
      results, raw (unconverted) binders other than MAP-OF
      iteration binders, undeclared names, and
      refusal shapes. A subscripted element read whose owning
      table keeps the [List] proof answers the element
      declaration's kind ([Int] for numeric, [Bytes] for
      alphanumeric scalar shapes).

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
    the answer resolved in the real lowering context. [`Utxo]
    (lane 38): the Spending ScriptInfo UTXO reference
    (CURRENT-SPENDING-UTXO), read exactly where the lowering binds
    it. [`Data] (lane 34 round 6, round-8 site rule): a MAP-OF
    DATA iteration binder or a non-UTXO-REFERENCE SELECT-bound name
    at a comparison position, or a scalar WS USAGE DATA item no
    procedure write targets (an unwritten item holds its initial
    Data term).
    Every existing consumer keeps its outcome: equality tests
    against [`Int] are unaffected, and lane 36's checks never see
    it (the txoutref pre-leg) or stay silent on it. *)
val operand_runtime_kind :
  ?site:operand_read_site ->
  Transform_context.context ->
  Cabol_common.Ast.operand ->
  [ `Int | `Bytes | `Bool | `List | `Data | `Utxo | `Unknown ]

(** Lane 34 round 6/8, round-11 Z1 liveness (lane 76 exposes the
    existing decision for the CBL-85 MOVE-site test): the proven kind
    of a MAP iteration binder (from the map's declared MAP-OF
    key/value types) or a SELECT-bound name (non-UTXO-REFERENCE
    forms prove Data, UTXO-REFERENCE proves Utxo), or [None] when no
    live binder/SELECT fact covers the operand. Site-gated like
    [operand_runtime_kind]: the facts answer at [`Compare]. Fires
    only for live bindings (not voided by a procedure write,
    rebind-count checked); term-free. *)
val lane34_binder_kind :
  site:operand_read_site ->
  Transform_context.context ->
  Cabol_common.Ast.operand ->
  operand_decl ->
  [ `Bytes | `Data | `Int | `Utxo ] option

(** Lane 37 round 4: true iff the description's bound value is a
    UPLC integer (mirror of [Transform_perf.scalar_default]). *)
val ws_desc_binds_integer : Cabol_common.Ast.data_description -> bool

(** Lane 37 round 7 (review R4 F4, controller decision 4): true iff
    the description has subordinate DATA items — a level-88
    condition-name child never makes an item a group. *)
val has_data_children : Cabol_common.Ast.data_description -> bool

(** A table reference mark: the nearest OCCURS item and its
    repetition count — [None] for OCCURS DYNAMIC, a variable-length
    Data list with no static count. *)
type table_mark = string * int option

(** Classify a resolved declaration chain (outermost group first, the
    referenced item itself last): [Some] mark for the nearest OCCURS
    or OCCURS DYNAMIC item at or above the referenced item, [None]
    when no enclosing declaration carries either. *)
val classify_chain :
  Cabol_common.Ast.data_description list -> table_mark option

(** The declaration chain whose element an OCCURS element read
    observes (round 11, controller decision B3): for a qualified
    array the qualified chain the read binds; otherwise the bare
    array's declaration (LINKAGE through its own chain, with
    override holdings resolved like the kind rule). [None] for
    REDEFINES/undeclared arrays and non-item holdings. *)
val lane37_element_chain :
  Transform_context.context ->
  Cabol_common.Ast.operand ->
  string -> Cabol_common.Ast.data_description list option

(** CBL-62 (R5 round-5 ONE DERIVATION): the kind of a bare-name
    read, WITHOUT building a term — the term-free twin of the kind
    [transform_identifier] returns, over the same resolution and
    sharing every leaf helper. For check-only pre-passes (notably
    CALL USING) that classify operands once, before the lowering
    classifies them again. *)
val binding_kind_of :
  Transform_context.context -> string -> Transform_context.binding_kind

val introduction_shadows_decl :
  Transform_context.context -> string -> bool

(** Resolve a bare name to the declaration the read binds, following
    [transform_identifier] branch for branch (lane 69 r10: exported
    for the shared-function parameter filter, so a body-local
    VARYING counter that denotes no declaration takes no value
    parameter). *)
val resolve_bare_decl :
  Transform_context.context -> string -> resolved_decl

(** H3: the CBL-62 kind of the 88's OWN WS parent chain (by identity)
    — the twin of [binding_kind_of]'s [R_ws] arm for an explicitly
    supplied chain. *)
val set_condition_parent_kind :
  Transform_context.context ->
  Cabol_common.Ast.data_description list ->
  Transform_context.binding_kind

(** The kind of a LINKAGE resolution — the same resolution the read
    uses (exploded roots classify as tables). *)
val kind_of_linkage_result :
  Transform_context.context ->
  string -> Field_resolver.resolution_result -> Transform_context.binding_kind

(** True when [name] is an EVALUATE MATCHING arm bind in scope:
    reads and writes of that spelling in the arm body use the TLet's
    Constr-field scalar. *)
val is_pattern_bound : Transform_context.context -> string -> bool

(** CBL-62: true when [name] is bound as a genuine iteration variable
    (SEARCH VARYING index / PERFORM VARYING MAP key+value) — reads and
    writes through it are never refused. Loop accumulators are NOT
    included: they still denote table storage. *)
val is_iteration_binder : Transform_context.context -> string -> bool

(** CBL-62 single-binding rule (user decision 2026-10-27): true when
    [name] is multiply-bound in the program (case-insensitive); such
    names never refuse. *)
val is_cbl62_exempt : Transform_context.context -> string -> bool

(** CBL-62 single-binding filter: [K_unknown] for multiply-bound
    names, the input kind otherwise. *)
val filter_cbl62_kind :
  Transform_context.context ->
  string -> Transform_context.binding_kind -> Transform_context.binding_kind

(** CBL-62 single-binding pre-pass: uppercase names bound more than
    once in the program (declarations after copybook expansion plus
    88 names and pattern/SELECT/SEARCH/MAP/USING binders; threaded
    function-paragraph parameters carry the same item's value and are
    excluded, like accumulators and leaf caches). *)
val compute_cbl62_multiply_bound : Cabol_common.Ast.program -> string list

(** CBL-62: refuse an unsubscripted table-field reference at an
    element-value position, consuming a RETURNED kind (never a
    re-derived one): the kind the call that produced the term
    returned. No-op unless the kind is a table, in which case the
    located [CBL-62] diagnostic is raised. [~loc] carries the
    reference's own span when the caller has one, else the enclosing
    statement span is used. *)
val refuse_returned_kind :
  Transform_context.context ->
  ?loc:Cabol_common.Ast.loc ->
  string -> Transform_context.binding_kind -> unit

(** CBL-62: check-only classification of one operand — the same checks
    [transform_operand]'s element arms run, without building any term.
    For pre-passes (notably CALL USING) that classify operands once,
    before the lowering classifies them again. *)
val refuse_operand_element :
  Transform_context.context ->
  ?loc:Cabol_common.Ast.loc -> Cabol_common.Ast.operand -> unit

(** CBL-62 locations: resolve an operand's own recorded span (or a
    bare identifier's token span) from the parser's read-operand
    table. [None] when absent. *)
val resolve_operand_loc :
  Transform_context.context ->
  Cabol_common.Ast.operand -> Cabol_common.Ast.loc option

val resolve_id_loc :
  Transform_context.context -> string -> Cabol_common.Ast.loc option

(** CBL-62: refuse a DISPLAY operand when it is an unsubscripted
    subordinate table-field reference; an OCCURS item itself traces
    the whole list and stays legal. *)
val refuse_display_operand :
  Transform_context.context ->
  ?loc:Cabol_common.Ast.loc -> Cabol_common.Ast.operand -> unit

(** CBL-62: raise the located diagnostic for a known table field
    ([count] is [None] for OCCURS DYNAMIC). Cardano target only
    (same gate as CBL-57); no-op otherwise. *)
val raise_cbl62 :
  Transform_context.context ->
  ?loc:Cabol_common.Ast.loc ->
  string -> Cabol_common.Ast.identifier -> int option -> unit

(** CBL-62: refuse a group operand that is or contains a table field
    (group MOVE); no-op for plain groups. *)
val refuse_group_operand :
  Transform_context.context -> ?loc:Cabol_common.Ast.loc -> string -> unit

(** CBL-62: [Some (occurs_name, count)] when [leaf_name] names a table
    field under the [group_name] declaration ([count] is [None] for
    OCCURS DYNAMIC). For MOVE CORRESPONDING pairs, whose leaves
    resolve through qualified bindings. *)
val table_field_under_group :
  Transform_context.context -> string -> string -> table_mark option

(** CBL-62: [Some (field_name, occurs_name, count)] for the first
    table-field item in pre-order under the named group (the group
    itself when it is a table field, else the first contained table
    field). For group-MOVE operands. *)
val first_table_field_in_group :
  Transform_context.context ->
  string
  -> (Cabol_common.Ast.identifier * Cabol_common.Ast.identifier * int option)
     option
val find_datum_description :
  (Cabol_common.Ast.identifier * Cabol_common.Ast.loc
   * Cabol_common.Ast.data_entry Cabol_common.Ast.node list) list ->
  string -> Cabol_common.Ast.data_description option
val transform_identifier :
  ?skip_cbl77:bool ->
  ?loc:Cabol_common.Ast.loc ->
  Transform_context.context ->
  Cabol_common.Ast.identifier ->
  Cps_ast.term * Transform_context.binding_kind

(** A whole-table position opting out of the CBL-62 element check
    (checked by default); each constructor names the reason at the
    call site. *)
type whole_reason =
  | Display_occurs  (** DISPLAY trace of an OCCURS item itself *)
  | List_param of string  (** whole-list FUNCTION parameter of builtin [string] *)
  | Data_any of string
      (** any-Data FUNCTION parameter of builtin [string]: the parameter
          accepts ANY Data value (SERIALISE-DATA, EQ-DATA, LIST-DATA
          items), so a whole table is one legal value there *)

val transform_operand :
  ?whole:whole_reason option ->
  ?loc:Cabol_common.Ast.loc ->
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
  ?whole:whole_reason option ->
  Transform_context.context ->
  Cabol_common.Ast.operand -> Cps_ast.term

(** Lane 38 (user decision 2026-10-27): refuse an arithmetic operand
    with a definite non-numeric kind at its own span. [statement]
    names the enclosing statement (COMPUTE, ADD, SUBTRACT) for the
    diagnostic. [site] is the site of the read the lowering performs
    on this path (required, no default): direct-operand reads through
    [transform_operand] pass [`Other] (they see the written value);
    reads that unwrap by name as Data pass [`Arith]. No-op when CBL-57
    is inactive. *)
val check_cbl75_arith_operand :
  Transform_context.context ->
  statement:string ->
  site:operand_read_site ->
  loc:Cabol_common.Ast.loc -> Cabol_common.Ast.operand -> unit

(** Lane 86 r25 (ADDENDUM 14(1)): the per-binary direct-side check the
    classic arithmetic lowering runs (see [transform_arith_expr]):
    only [AEOperand] sides are checked, at [`Arith]. The exact-fraction
    lowering calls this at every [AEBinary] node so rounded statements
    refuse the same operands with the same diagnostics. *)
val check_cbl75_arith_sides :
  Transform_context.context ->
  statement:string ->
  Cabol_common.Ast.arithmetic_expr Cabol_common.Ast.node ->
  Cabol_common.Ast.arithmetic_expr Cabol_common.Ast.node ->
  unit

val transform_arith_expr :
  ?statement:string ->
  Transform_context.context ->
  Cabol_common.Ast.arithmetic_expr Cabol_common.Ast.node ->
  Cps_ast.term
val cond_contains_walker :
  Transform_context.context ->
  Cabol_common.Ast.identifier ->
  Cps_ast.term -> Cps_ast.term
val transform_condition :
  ?position:string ->
  Transform_context.context ->
  Cabol_common.Ast.condition Cabol_common.Ast.node -> Cps_ast.term

(** Lane 44 r5 (F2/N1), r8 (G2), r9 (review R5 B3): a bare
    identifier operand that denotes nothing — no DATA DIVISION item
    and no flow-local binding — is a located user error (the
    historical [UndefinedCondition] wording), never a backend free
    variable. Only bare top-level identifier sides are checked;
    anything else passes through. Silent without the
    whole-program binder lists ([program_binders_available]).
    Reused by the PERFORM TIMES count check, whose synthesized
    comparison otherwise reads a fresh alias and loses the
    original name. *)
val refuse_undeclared_compare_operand :
  Transform_context.context ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.arithmetic_expr Cabol_common.Ast.node -> unit

(** CBL-68 (user decision 2026-10-27): declared PIC width in bytes,
    shared by the VALUE rule and the MOVE-literal rule. *)
val pic_display_width : string -> string -> Cabol_common.Ast.loc -> int

(** CBL-68 (user decision 2026-10-27, enforced lane 36 R2): refuse a
    MOVE literal whose length differs from the destination PIC X
    width, located at the MOVE literal's span. Only literal sources
    onto alphanumeric destinations are checked; MOVE of a variable is
    unchanged. No-op when CBL-57 is inactive (non-Cardano
    target). *)
val check_move_literal_width :
  Transform_context.context ->
  Cabol_common.Ast.operand Cabol_common.Ast.node ->
  Cabol_common.Ast.operand -> unit

(** Lane 86 r25/r29 (ADDENDUM 14(1), 17(1)): exact-decimal engine and
    scale helpers shared with [Transform] (ADD/SUBTRACT/COMPUTE/MOVE
    alignment). [num]/[den] are terms at the exact intermediate,
    [slots]/[tens] the receiver fraction digits and trailing-P
    positions, [rvar]/[tvar] the bound result. *)
val lane86_binop :
  Cps_ast.primop ->
  Cps_ast.term -> Cps_ast.term -> Cps_ast.var -> Cps_ast.term -> Cps_ast.term

val lane86_bind_pow10 :
  int -> Cps_ast.var -> Cps_ast.term -> Cps_ast.term

val lane86_bind_round :
  Cps_ast.term ->
  Cps_ast.term ->
  int -> int -> Cps_ast.var -> Cps_ast.term -> Cps_ast.term

val lane86_bind_trunc :
  abs:bool ->
  Cps_ast.term ->
  Cps_ast.term ->
  int -> int -> Cps_ast.var -> Cps_ast.term -> Cps_ast.term

val lane86_exact_combine :
  Cabol_common.Ast.arithmetic_op ->
  Cps_ast.term ->
  Cps_ast.term ->
  bool -> Cps_ast.term -> Cps_ast.term -> bool -> (Cps_ast.term -> Cps_ast.term -> bool -> Cps_ast.term) -> Cps_ast.term

val lane86_operand_scale :
  Transform_context.context -> Cabol_common.Ast.operand -> int

val lane86_align_subscript :
  Transform_context.context ->
  Cabol_common.Ast.operand ->
  Cps_ast.term ->
  (Cps_ast.term -> Cps_ast.term) ->
  Cps_ast.term

val lane86_convert_scale :
  abs:bool ->
  Cps_ast.term ->
  int ->
  int ->
  int ->
  Cps_ast.var -> (Cps_ast.var -> Cps_ast.term) -> Cps_ast.term

val lane86_receiver_rounding :
  Transform_context.context -> string -> (int * int) option

val lane86_expr_max_scale :
  Transform_context.context ->
  Cabol_common.Ast.arithmetic_expr Cabol_common.Ast.node -> int

val lane86_expr_has_divide :
  Cabol_common.Ast.arithmetic_expr Cabol_common.Ast.node -> bool

val lane86_exact :
  Transform_context.context ->
  statement:string ->
  zero:Cps_ast.term ->
  Cabol_common.Ast.arithmetic_expr Cabol_common.Ast.node ->
  (Cps_ast.term -> Cps_ast.term -> bool -> Cps_ast.term) -> Cps_ast.term

(** CBL-88 (ADDENDUM 12(8) txid rule + ADDENDUM 12(1) fixed-width
    ledger fields): the byte-slot kind for width judgments. *)
type cbl88_slot =
  | Cbl88_fixed of int
  | Cbl88_max of int

val check_cbl88_comparison :
  Transform_context.context ->
  op:Cabol_common.Ast.comparison_op ->
  Cabol_common.Ast.arithmetic_expr Cabol_common.Ast.node ->
  Cabol_common.Ast.arithmetic_expr Cabol_common.Ast.node ->
  unit

val check_cbl88_hash_operand :
  Transform_context.context ->
  slot:cbl88_slot ->
  what:string -> Cabol_common.Ast.operand -> unit

val check_cbl88_hex_literal :
  Transform_context.context ->
  slot:cbl88_slot -> what:string -> string -> unit

val check_cbl88_policy_name_operands :
  Transform_context.context ->
  what:string ->
  Cabol_common.Ast.operand -> Cabol_common.Ast.operand -> unit

val check_cbl88_builtin_operands :
  Transform_context.context ->
  surface:string -> string -> Cabol_common.Ast.operand list -> unit

val check_cbl88_inspect_for :
  Transform_context.context ->
  target:string -> Cabol_common.Ast.identifier -> unit
