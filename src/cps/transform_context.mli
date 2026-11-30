(** Explicit compatibility interface for {!module:Transform_context}. *)

type txinfo_field_cache = {
  txinfo_field_index : int;
  txinfo_field_data_var : Cps_ast.var;
}
type txinfo_list_cache = {
  txinfo_list_field_index : int;
  txinfo_list_var : Cps_ast.var;
}
type indexed_value_pair_cache = {
  value_pair_txinfo_field_index : int;
  value_pair_position : int;
  value_pair_list_var : Cps_ast.var;
}
type indexed_txout_fields_cache = {
  txout_fields_txinfo_field_index : int;
  txout_fields_position : int;
  txout_fields_var : Cps_ast.var;
}
type script_credential_cache = {
  script_credential_hash_var : Cps_ast.var;
  script_credential_var : Cps_ast.var;
}
type bounded_asset_lookup_fn_cache = {
  bounded_asset_policy_var : Cps_ast.var;
  bounded_asset_name_var : Cps_ast.var;
  bounded_asset_policy_limit : int;
  bounded_asset_token_limit : int;
  bounded_asset_lookup_fn_var : Cps_ast.var;
}
type linkage_record_fields_cache = {
  linkage_record_param_name : Cabol_common.Ast.identifier;
  linkage_record_fields_var : Cps_ast.var;
}
type proven_output_script_hash = {
  proven_output_index : int;
  proven_output_script_hash : Cabol_common.Ast.identifier;
}
type proven_output_script_count_one = {
  proven_count_one_script_hash : Cabol_common.Ast.identifier;
}
type binding_kind =
  | K_table of string * int option
  | K_element
  | K_unknown

type binder_install =
  | B_map of Cabol_common.Ast.map_type
  | B_search
  | B_counter
(** Lane 34 round 9: which binder installed the innermost flow-local
    binding for a name. See the [.ml] comment. *)
(** The kind of value a name binding denotes (R5 round-5 ONE
    DERIVATION): [K_table (occurs_name, count)] for a table (a
    list-valued binding: OCCURS, OCCURS DYNAMIC, G1 subordinate lists,
    LINKAGE tables and exploded OCCURS roots — [count] is [None] for
    OCCURS DYNAMIC), [K_element] for a scalar read, [K_unknown] when
    the binding denotes no declared item. [K_unknown] never refuses. *)

(** CBL-77 (lane 39, user decision 2026-10-30): one denotable DATA
    DIVISION declaration. [c77_path] runs outermost-first (the
    top-level group or LINKAGE record first); [c77_parent] is the
    innermost enclosing item. *)
type cbl77_decl = {
  c77_spelling : string;
  c77_ws : bool;
  c77_path : string list;
  c77_parent : string option;
  c77_cond : bool;
  c77_loc : Cabol_common.Ast.loc;
  (** The declaration entry's span (same convention as CBL-61). G1
      (user decision 2026-10-30 "Restrict WS duplicates") reports the
      declaration rule at the second declaration's span. *)
  c77_alias : bool;
  (** True when the item carries its own REDEFINES clause. *)
  c77_group_leaf : bool;
  (** True when the item sits strictly under a redefining entry (an
      ancestor carries REDEFINES). Together with [c77_alias] this is
      the structural form of [desc_is_redefines_alias]. *)
}

(** G1 (user decision 2026-10-30 "Restrict WS duplicates"): the 01
    (or 77) record a WS declaration belongs to, uppercase (its own
    spelling for a top-level 01/77). *)
val cbl77_record_key : cbl77_decl -> string

(** The display spelling of the record a declaration belongs to. *)
val cbl77_record_display : cbl77_decl -> string

(** Collect every denotable declaration, in declaration order
    (WORKING-STORAGE pre-order, then LINKAGE records in order).
    FILLER is excluded; LEDGER- and WITNESS-STORAGE are excluded. *)
val cbl77_collect_decls :
  Cabol_common.Ast.data_entry Cabol_common.Ast.node list ->
  (string * Cabol_common.Ast.loc * Cabol_common.Ast.data_entry Cabol_common.Ast.node list) list ->
  cbl77_decl list

(** Lane 76 r7: the representation of the value the lowering binds
    for a user name: raw Plutus Data, a native integer, a native
    bytestring, or unknown (fall back to main's decision
    byte-for-byte). *)
type lane76_value_repr =
  | Lane76_data
  | Lane76_int
  | Lane76_bytes
  | Lane76_unknown

(** Uppercase user-name spelling used as a [lane76_value_repr] key. *)
type lane76_repr_key = string

(** CBL-88 (ADDENDUM 12(8) txid rule + ADDENDUM 12(1) fixed-width
    ledger fields): the byte-slot kind of a SELECT binding.
    [Cbl88_hash w] is a hex-decoded fixed-width hash ([w] is 28 or
    32 bytes); [Cbl88_asset] is a raw token-name literal (at most 32
    bytes); [Cbl88_txoutref] is a whole-TxOutRef term (never bare
    bytes — its comparisons stay kind-gated by lane 38). DATUM,
    ADDRESS and REFERENCE-INPUT bindings carry no CBL-88 slot. *)
type cbl88_select_kind =
  | Cbl88_hash of int
  | Cbl88_asset
  | Cbl88_txoutref

type context = {
  vars : (Cabol_common.Ast.identifier * Cps_ast.var) list;
  linkage_fields : (string * (Cabol_common.Ast.identifier * int) list) list;
  linkage_param_names : string list;
  script_params : (string * Cabol_common.Ast.loc) list;
  (** SCRIPT-PARAMETERS SECTION declarations (CBL-41, R4-P1), in
      declaration order: the LEADING binders of the compiled entry,
      above the ctx binder. Each is a compile-time constant whose value
      arrives from the deployment sidecar through
      [Backend_config.script_params] (SUB-PARAM-1) — never from source
      text. References resolve to the leading lambda binder as raw
      Plutus Data (the name is data-bound); procedures may read but
      never write a parameter. *)
  script_purpose : Cabol_common.Ast.program_purpose;
  reference_input_names : string list;
  linkage_pieces : Cabol_common.Linkage_role.pieces;
  omitted_flags : (string * Cps_ast.var) list;
  linkage_records :
    (string * Cabol_common.Ast.loc *
     Cabol_common.Ast.data_entry Cabol_common.Ast.node list)
    list;
  condition_values : (string * (string * string) list) list;
  redefines :
    (string * (string * Redefines_types.redefines_info)) list;
  paragraph_names : string list;
  working_storage_entries :
    Cabol_common.Ast.data_entry Cabol_common.Ast.node list;
  cbl77_decls : cbl77_decl list;
      (** CBL-77 candidacy snapshot: every denotable DATA DIVISION
          declaration, taken before the linkage role explosion. *)
  select_utxo_names : string list;
  select_cbl88 : (string * cbl88_select_kind * string) list;
      (** CBL-88 SELECT byte slots: authored name, slot kind, literal
          text — populated from the ENVIRONMENT DIVISION SELECT
          clauses in [Transform.transform_program_unlocked]; empty on
          hand-built lowering-API contexts. *)
  select_script_names : string list;
  select_env_loc : Cabol_common.Ast.loc;
      (** ENVIRONMENT DIVISION span for the CBL-84 "declared at" of a
          case-variant SELECT binder use (the clauses carry no
          per-clause span). *)
  local_overrides :
    (Cabol_common.Ast.identifier * (Cps_ast.var * binding_kind)) list;
  loop_carried : string list;
  paragraph_bodies :
    (Cabol_common.Ast.identifier * Cps_ast.term) list;
  paragraph_function_writes :
    (Cabol_common.Ast.identifier * Cps_ast.var list) list;
  paragraph_callees :
    (Cabol_common.Ast.identifier * Cabol_common.Ast.identifier list) list;
  paragraph_stmts :
    (Cabol_common.Ast.identifier
     * Cabol_common.Ast.statement Cabol_common.Ast.node list)
    list;
      (** Paragraph statement lists (AST, entry paragraph included) in
          declaration order — lets loop-accumulator collection gather
          writes of PERFORMed paragraphs transitively (lane 40 P2). *)
  map_fields : (Cabol_common.Ast.identifier * Cabol_common.Ast.map_decl) list;
  txinfo_field_caches : txinfo_field_cache list;
  txinfo_list_caches : txinfo_list_cache list;
  indexed_value_pair_caches : indexed_value_pair_cache list;
  indexed_txout_fields_caches : indexed_txout_fields_cache list;
  script_credential_caches : script_credential_cache list;
  bounded_asset_lookup_fn_caches : bounded_asset_lookup_fn_cache list;
  ada_data_cache_var : Cps_ast.var option;
  linkage_record_fields_caches : linkage_record_fields_cache list;
  proven_output_script_hashes : proven_output_script_hash list;
  proven_output_script_count_ones : proven_output_script_count_one list;
  current_loop_exits : (Cps_ast.cont * Cps_ast.var list) list;
  current_loop_cycles : (Cps_ast.cont * Cps_ast.var list) list;
      (** Lane 44 r7 (G1): the innermost-first stack of in-scope
          EXIT PERFORM CYCLE continue joins, mirroring
          [current_loop_exits]. A loop installs one only when its
          body can cycle (VARYING / UNTIL with a CYCLE in the
          body); a MAP loop refuses CYCLE instead. *)
  in_scriptinfo_match : bool;
      (** Set while transforming the arm bodies of an [EVALUATE
          MATCHING <script-info item>] under [Any_purpose], where
          purpose-specific CURRENT-* names are allowed. *)
  check_policy : Cabol_common.Check_policy.t;
      (** Run-time check classes. Default [all_on]. The preamble drops a
          class only when it is off, so the default term stays the one
          compiled with every check. *)
  cbl57_active : bool;
      (** Cardano-target gate for the located refusal rules CBL-57,
          CBL-61 and CBL-62. Set by
          [Transform.transform_program_unlocked] from the program's
          compiler target; default [false]. *)
  cbl57_spans : Cabol_common.Ast.write_spans;
      (** Written-operand locations by statement location
          ([program.write_spans], filled by the parser). *)
  cbl57_span_stmts : Cabol_common.Ast.write_span_stmts;
      (** Written-operand locations by statement node
          ([program.write_span_stmts], filled by the parser). *)
  function_call_spans : (Cabol_common.Ast.operand * Cabol_common.Ast.loc) list;
      (** Source spans of FUNCTION-call operands
          ([program.function_call_spans], filled by the parser). *)
  read_operand_spans : (Cabol_common.Ast.operand * Cabol_common.Ast.loc) list;
      (** Read-operand locations ([program.read_operand_spans], filled
          by the parser). See the [.ml] comment. *)
  read_qual_chains : (string * string list) list;
      (** Qualifier lists of the qualifier-dropping read productions
          ([program.read_qual_chains], filled by the parser). See the
          [.ml] comment. *)
  occ_identities : (string * int * Cabol_common.Ast.loc) list;
      (** Parser-assigned occurrence identity
          ([program.occ_identities], filled by the parser). See the
          [.ml] comment. *)
  iteration_binders : string list;
      (** Genuine flow-local iteration binders (SEARCH VARYING index,
          PERFORM VARYING MAP key+value); loop accumulators are NOT
          listed. See the [.ml] comment. *)
  lane34_binder_stack : (Cabol_common.Ast.identifier * binder_install) list;
      (** Lane 34 round 9: binder install stack. See the [.ml] comment. *)
  lane34_void_spellings : string list;
      (** Lane 34 round 9: authored spellings with a non-binder
          procedure write (tested case-insensitively since round 11).
          See the [.ml] comment. *)
  lane34_rebind_counts : (string * int) list;
      (** Lane 34 round 11 (Z1): uppercase spelling to program-wide
          binder-form bind occurrence count. See the [.ml]
          comment. *)
  lane34_data_kinds
    : (string * [ `Int | `Bytes | `Data | `Unknown ]) list;
      (** Lane 34 round 9: written scalar WS USAGE DATA storage key to
          its write-join kind. See the [.ml] comment. *)
  string_digits_use : (string * Cabol_common.Ast.loc) option ref;
      (** Lane 37 (user decision 2026-10-27): first-use record for the
          shared COBOL-digits formatter. See the [.ml] comment. *)
  datum_presence_probed : bool ref;
      (** Lane 95 (user decision 2026-11-13): set when the body probes
          the datum root's presence ([transform_omitted_probe]: [IF
          <datum-root> IS [NOT] OMITTED] on a non-optional datum, or a
          tag-optional datum with no allocated flag). A reference cell
          so every [{ ctx with ... }] copy shares one program-level
          record; the V3 spending preamble consults it when deciding
          whether the program reads the datum. See the [.ml]
          comment. *)
  lane37_kinds : (string * [ `Int | `Bytes | `Bool | `List ] list) list;
      (** Lane 37 round 7 (controller decision 1): storage key to
          proven representation proofs, from the write-path
          greatest fixpoint. See the [.ml] comment. *)
  pattern_binders : string list;
      (** EVALUATE MATCHING arm binds (CONSTR field names) in scope for
          the arm body being lowered: each names the scalar the arm's
          TLet binds (unwrapped by PIC, or raw Data), shadowing any
          same-named declaration for reads and writes through the
          shadow. Installed per arm (never leaked to sibling arms or
          WHEN OTHER); a LINKAGE resolution underneath still reads the
          field chain, so the check classifies that case as declared.
          See the [.ml] comment and [Transform_expr.is_pattern_bound]. *)
  cbl62_multiply_bound : string list;
      (** CBL-62 single-binding rule (user decision 2026-10-27): uppercase
          names bound more than once in the program (case-insensitive,
          after copybook expansion). A name declared more than once, or
          declared once and also bound by a pattern binder, SELECT, MAP
          key/value, SEARCH binder, or procedure/entry USING parameter,
          is never refused by CBL-62 anywhere in that program. Computed
          once per program by [Transform.transform_program_unlocked];
          default [] so hand-built contexts keep their previous
          behaviour. *)
  lane38_builtin_dropped : string list;
      (** Lane 38 R4 X2: uppercase built-in names whose built-in proof is
          dropped by procedure writes. See the [.ml] comment. *)
  lane37_written_keys : string list;
      (** Lane 34 round 8: every storage key targeted by at least one
          procedure write, from the same write walk the lane-37
          fixpoint consumes. See the [.ml] comment. *)
  program_bound_names : string list;
      (** Lane 44 r5 (F2/N1): every name bound by a procedure write
          anywhere in the program. See the [.ml] comment. *)
  data_index_names : string list;
      (** Lane 44 r8 (G1): every OCCURS ... INDEXED BY name declared
          in the DATA DIVISION. See the [.ml] comment. *)
  program_binders_available : bool;
      (** Lane 44 r8 (G2): the whole-program binder pre-pass ran, so
          the undeclared-comparison refusal may fire. See the [.ml]
          comment. *)
  lane76_value_repr : (lane76_repr_key * lane76_value_repr) list ref;
      (** Lane 76 r7: user-name spelling (uppercase) to the
          representation of the value a read of that name observes
          at the current lowering point. See the [.ml] comment. *)
  lane86_pending_checked : lane86_pending_checked option ref;
      (** Lane 86 r2 (review r1 B2): a checked arithmetic statement
          whose size-join is ambiguous stashes its per-arm reaching
          states and rest-combining closure here. See the [.ml]
          comment. *)
  lane86_loop_flag : string option ref;
      (** Lane 86 r2 (review r1 B2): arm flag variable installed by a
          loop lowering a single-statement body. See the [.ml]
          comment. *)
  lane86_loop_single : bool ref;
      (** Lane 86 r2 (review r1 B3): single-statement loop body gate.
          See the [.ml] comment. *)
  lane86_has_size_clause : bool;
      (** Lane 86 r3 (review r2 F1): the program carries an ON SIZE
          ERROR or NOT ON SIZE ERROR clause. See the [.ml]
          comment. *)
  lane86_arm_sinks : lane86_arm_sink list ref;
      (** Lane 86 r3 (review r2 F6): stack of enclosing arm-record
          sinks. See the [.ml] comment. *)
      (* r8 (review r6 B2): the r6 pre-loop snapshot stack is gone
         with the divisor-take refusal it fed. *)
  lane86_para_arms :
    (string * lane86_arm_record) list ref;
      (** Lane 86 r3 (review r2 F6): per-paragraph arm records for
          single-flag-source paragraphs. See the [.ml] comment. *)
  lane86_arm_complex : bool ref;
      (** Lane 86 r3 (review r2 F6): a divisor take or per-receiver
          tree fired inside the current sink (its arms need more
          than a boolean flag). See the [.ml] comment. *)
  lane86_outer_esc : string option ref;
      (** Lane 86 r3 (nested value export): the enclosing loop's
          exit-capture variable ([Some esc] when the directly
          enclosing loop body is a single nested TEST AFTER loop or
          paragraph PERFORM whose value it binds, [None] otherwise).
          A nested TEST AFTER exit tuple-exports its shadows only
          when the enclosing loop captures them; otherwise the
          historical exit is kept byte-identical. See the [.ml]
          comment. *)
  lane86_take_below : int ref;
      (** Lane 86 r11 (review r9 B3): maximum take depth in the
          current loop-body lowering. See the [.ml] comment. *)
  lane86_loop_depth : int ref;
      (** Lane 86 r11 (review r9 B3): number of inline-loop
          lowerings enclosing the statement currently lowering.
          See the [.ml] comment. *)
}

(** Lane 86 r3 (review r2 F6): one recorded checked-statement arm
    split — the arm flag variable plus the representation end states
    after that statement's intra-body tail, for the loop-exit
    per-arm rest selection. [arm_exports] names the loop-carried
    accumulator shadows that escape with a nested-loop exit
    (r3 value-export fix): empty for a same-scope record, whose
    shadows are already in scope at the selection point. See the
    [.ml] comment. *)
and lane86_arm_record = {
  arm_flag : string;
  arm_ovf_end :
    (lane76_repr_key * lane76_value_repr) list;
  arm_fit_end :
    (lane76_repr_key * lane76_value_repr) list;
  arm_stmt :
    Cabol_common.Ast.statement Cabol_common.Ast.node;
  arm_exports : string list;
  arm_nesting : int;
  arm_gap_up : int;
}

(** Lane 86 r3 (review r2 F6): where a take records its arm split —
    the enclosing loop body's list, or a paragraph lowering (saved
    to [lane86_para_arms] when exactly one). See the [.ml]
    comment. *)
and lane86_arm_sink =
  | LoopSink of lane86_arm_record list ref
  | ParaSink of string * lane86_arm_record list ref

(** Lane 86 r2 (review r1 B1/B2): per-arm continuation data for one
    checked arithmetic statement. See the [.ml] comment. *)
and lane86_pending_checked = {
  pending_stmt : Cabol_common.Ast.statement Cabol_common.Ast.node;
  pending_div0 : (lane76_repr_key * lane76_value_repr) list option;
  pending_ovf : (lane76_repr_key * lane76_value_repr) list;
  pending_fit : (lane76_repr_key * lane76_value_repr) list;
  pending_combine :
    (Cps_ast.term -> Cps_ast.term -> Cps_ast.term) ->
    Cps_ast.term ->
    Cps_ast.term ->
    Cps_ast.term ->
    Cps_ast.term;
  pending_ovf_tree : lane86_ovf_tree option;
}

and lane86_ovf_tree = {
  tree_leaf_ends :
    (int * (lane76_repr_key * lane76_value_repr) list) list;
  tree_combine :
    (Cps_ast.term -> Cps_ast.term -> Cps_ast.term) ->
    Cps_ast.term ->
    (int -> Cps_ast.term) ->
    Cps_ast.term ->
    Cps_ast.term;
}

val lane86_enclosing_loop_count : context -> int
(** Lane 86 r3: loops enclosing the statement currently lowering:
    the [LoopSink] entries below the sink-stack top. See the [.ml]
    comment. *)

val lane86_norm_state :
  (lane76_repr_key * lane76_value_repr) list ->
  (lane76_repr_key * lane76_value_repr) list

val lane86_states_agree :
  (lane76_repr_key * lane76_value_repr) list list -> bool

val take_lane86_pending :
  context ->
  Cabol_common.Ast.statement Cabol_common.Ast.node ->
  lane86_pending_checked option

(** Record the representation a lowering bind establishes for [id],
    shadowing any older entry (straight-line program order: the
    newest install is the reaching write). *)
val lane76_record_repr :
  context -> Cabol_common.Ast.identifier -> lane76_value_repr -> unit

(** Invalidate [id] (lane 76 r8 rule 1): record an explicit
    [Lane76_unknown] entry, never a removal. *)
val lane76_invalidate_repr :
  context -> Cabol_common.Ast.identifier -> unit

(** The reaching representation of [id]: the newest install, or
    [Lane76_unknown] when nothing proves it. *)
val lane76_lookup_repr :
  context -> Cabol_common.Ast.identifier -> lane76_value_repr

(** Lane 80: record the representation a lowering bind establishes
    for element [idx] (1-based literal) of DATA table [arr]. *)
val lane76_record_elem_repr :
  context -> Cabol_common.Ast.identifier -> int -> lane76_value_repr -> unit

(** Lane 80: the reaching representation of element [idx] of [arr],
    or [Lane76_unknown] when nothing proves it. *)
val lane76_lookup_elem_repr :
  context -> Cabol_common.Ast.identifier -> int -> lane76_value_repr

(** Lane 80: invalidate every tracked element of the array [arr]. *)
val lane76_invalidate_array_elems :
  context -> Cabol_common.Ast.identifier -> unit

(** Lane 80: invalidate [id] and every tracked element of the array
    [id] names (no-op for a pure scalar). Use at every
    write-list-driven invalidation (loop exits, PERFORM boundaries). *)
val lane76_invalidate_name_for_writes :
  context -> Cabol_common.Ast.identifier -> unit

(** Join two reaching representations: agreement keeps it, any
    disagreement is [Lane76_unknown] (main's behaviour
    byte-for-byte). *)
val lane76_join_repr :
  lane76_value_repr -> lane76_value_repr -> lane76_value_repr

(** Snapshot the current record (branch/loop/paragraph merge
    handling): later [lane76_restore_repr] brings it back,
    discarding installs made inside the merged region. *)
val lane76_snapshot_repr : context -> (lane76_repr_key * lane76_value_repr) list

(** Restore a snapshot, discarding the region's installs. *)
val lane76_restore_repr :
  context -> (lane76_repr_key * lane76_value_repr) list -> unit

(** Install the join of two branch-end states forked from
    [entry] (lane 76 r8 rule 1): a key missing from any incoming
    state counts as that state's value (entry value or
    [Lane76_unknown]). *)
val lane76_join_branches :
  context ->
  (lane76_repr_key * lane76_value_repr) list ->
  (lane76_repr_key * lane76_value_repr) list ->
  (lane76_repr_key * lane76_value_repr) list ->
  unit

val empty_context : context
val lookup_var :
  context -> Cabol_common.Ast.identifier -> Cps_ast.var

(** The six-way purpose the preamble and gates lower against: the
    named purpose, or Spending for validation-bypassed programs (the
    CLI validation step rejects a context without a paragraph, and
    Any_purpose programs lower their body against Spending while the
    preamble stays raw). *)
val lowering_purpose : context -> Cabol_common.Ast.script_purpose

(** [is_r1] holds for a program with no paragraph and no LINKAGE
    context record: it must not read the ledger. *)
val is_r1 : context -> bool
