(** Transform context — shared types and utilities for CPS transformation.

    The transformation context tracks variable bindings, LINKAGE field
    mappings, condition names, and REDEFINES information needed throughout
    the CPS pipeline. *)

open Cabol_common.Ast
open Cps_ast

type txinfo_field_cache = {
  txinfo_field_index : int;
  txinfo_field_data_var : var;
}

type txinfo_list_cache = {
  txinfo_list_field_index : int;
  txinfo_list_var : var;
}

type indexed_value_pair_cache = {
  value_pair_txinfo_field_index : int;
  value_pair_position : int;
  value_pair_list_var : var;
}

type indexed_txout_fields_cache = {
  txout_fields_txinfo_field_index : int;
  txout_fields_position : int;
  txout_fields_var : var;
}

type script_credential_cache = {
  script_credential_hash_var : var;
  script_credential_var : var;
}

type bounded_asset_lookup_fn_cache = {
  bounded_asset_policy_var : var;
  bounded_asset_name_var : var;
  bounded_asset_policy_limit : int;
  bounded_asset_token_limit : int;
  bounded_asset_lookup_fn_var : var;
}

type linkage_record_fields_cache = {
  linkage_record_param_name : identifier;
  linkage_record_fields_var : var;
}

type proven_output_script_hash = {
  proven_output_index : int;
  proven_output_script_hash : identifier;
}

type proven_output_script_count_one = {
  proven_count_one_script_hash : identifier;
}

type binding_kind =
  | K_table of string * int option
  | K_element
  | K_unknown

type binder_install =
  | B_map of map_type
  | B_search
  | B_counter
(** Lane 34 round 9 (controller decision 2026-11-01, "Prove more,
    refuse the rest"): which binder installed the innermost flow-local
    binding for a name. [B_map] carries the declared MAP-OF element
    type of a [PERFORM VARYING key, value IN map] iteration binder;
    [B_search] marks a [SEARCH ... VARYING] index (the lowering binds
    an integer); [B_counter] marks a [PERFORM VARYING] counter (the
    fix-combinator parameter shadows any outer binder). Innermost
    first, installed next to [local_overrides]/[iteration_binders] on
    the loop-body context only, so shadowing restores by
    construction. Replaces [map_binder_types]: the stack answers
    which binder a read observes, not just the MAP type. *)
(** The kind of value a name binding denotes (R5 round-5 ONE
    DERIVATION): [K_table (occurs_name, count)] for a table (a
    list-valued binding: OCCURS, OCCURS DYNAMIC, G1 subordinate lists,
    LINKAGE tables and exploded OCCURS roots — [count] is [None] for
    OCCURS DYNAMIC), [K_element] for a scalar read, [K_unknown] when
    the binding denotes no declared item. [K_unknown] never refuses. *)

(** CBL-77 (lane 39, user decision 2026-10-30): one denotable DATA
    DIVISION declaration. [c77_path] runs outermost-first (the
    top-level group or LINKAGE record first); [c77_parent] is the
    innermost enclosing item. Collected once per program from the
    declared sections — before [Linkage_role.explode_field_roots]
    prepends its synthetic datum/redeemer role records (same storage
    under a second path, never a second declaration) — so the
    reference pre-pass and the lowering seam share one candidacy. *)
type cbl77_decl = {
  c77_spelling : string;
  c77_ws : bool;
  c77_path : string list;
  c77_parent : string option;
  c77_cond : bool;
  c77_loc : Cabol_common.Ast.loc;
  c77_alias : bool;
  c77_group_leaf : bool;
}

(** Case-insensitive DATA DIVISION name equality (DEF-B-10; COBOL
    names are case-insensitive). *)
let cbl77_same_ident a b =
  String.uppercase_ascii a = String.uppercase_ascii b

(** Collect every denotable declaration, in declaration order
    (WORKING-STORAGE pre-order, then LINKAGE records in order, each
    record name before its entries pre-order — the same WS-then-
    LINKAGE order CBL-61 reports). FILLER (any case) is excluded (A2);
    REDEFINES aliases and group-REDEFINES leaves are ordinary
    [DataDescription] entries so they are collected like any other
    item; LINKAGE 01 record names count as data names (a bare record
    name reads the whole record, [linkage_result_chain]). LEDGER-
    and WITNESS-STORAGE are excluded: the lowering never reads them,
    so their declarations can never be denoted. *)
let cbl77_collect_decls ws_entries linkage_records =
  (* [under_redef] is true inside a redefining entry: any ancestor
     carries REDEFINES (the structural form of
     [desc_is_redefines_alias] without the own clause). *)
  let rec walk ws under_redef path parent acc entries =
    List.fold_left
      (fun acc entry ->
        match entry.node with
        | DataDescription desc ->
            let alias = desc.redefines <> None in
            let acc =
              if cbl77_same_ident desc.name "FILLER" then acc
              else
                {
                  c77_spelling = desc.name;
                  c77_ws = ws;
                  c77_path = path;
                  c77_parent = parent;
                  c77_cond = false;
                  c77_loc = entry.loc;
                  c77_alias = alias;
                  c77_group_leaf = under_redef;
                }
                :: acc
            in
            walk ws
              (under_redef || alias)
              (path @ [ desc.name ])
              (Some desc.name) acc desc.subordinates
        | ConditionName cn ->
            {
              c77_spelling = cn.cn_name;
              c77_ws = ws;
              c77_path = path;
              c77_parent = parent;
              c77_cond = true;
              c77_loc = entry.loc;
              c77_alias = false;
              c77_group_leaf = under_redef;
            }
            :: acc)
      acc entries
  in
  let ws = walk true false [] None [] ws_entries in
  let all =
    List.fold_left
      (fun acc (rname, rloc, entries) ->
        let acc =
          if cbl77_same_ident rname "FILLER" then acc
          else
            {
              c77_spelling = rname;
              c77_ws = false;
              c77_path = [];
              c77_parent = None;
              c77_cond = false;
              c77_loc = rloc;
              c77_alias = false;
              c77_group_leaf = false;
            }
            :: acc
        in
        walk false false [ rname ] (Some rname) acc entries)
      ws linkage_records
  in
  List.rev all

(** G1 (user decision 2026-10-30 "Restrict WS duplicates"): the
    01 (or 77) record a WS declaration belongs to — its outermost
    ancestor, or its own spelling for a top-level 01/77. Two
    declarations share a record iff these match case-insensitively.
    Uppercase form. *)
let cbl77_record_key d =
  match d.c77_path with
  | [] -> String.uppercase_ascii d.c77_spelling
  | top :: _ -> String.uppercase_ascii top

(** The display name of the record [d] belongs to: the declared
    spelling of its outermost ancestor (the 01/77's own spelling for
    a top-level item). *)
let cbl77_record_display d =
  match d.c77_path with
  | [] -> d.c77_spelling
  | top :: _ -> top

(** Transformation context passed through all CPS transforms *)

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
  vars : (identifier * var) list;
  (** Variable name mappings *)
  linkage_fields : (string * (identifier * int) list) list;
  (** Linkage record field mappings: record name -> (field name -> position) *)
  linkage_param_names : string list;
  (** Actual parameter names from LINKAGE SECTION in declaration order *)
  script_params : (string * loc) list;
  (** SCRIPT-PARAMETERS SECTION declarations (CBL-41, R4-P1), in
      declaration order: the LEADING binders of the compiled entry,
      above the ctx binder. Each is a compile-time constant whose value
      arrives from the deployment sidecar through
      [Backend_config.script_params] (SUB-PARAM-1) — never from source
      text. References resolve to the leading lambda binder as raw
      Plutus Data (the name is data-bound); procedures may read but
      never write a parameter. *)
  script_purpose : program_purpose;
  (** SCRIPT-PURPOSE. LINKAGE is one ScriptContext 01; 05s are Constr fields. *)
  reference_input_names : string list;
  (** SELECT … REFERENCE-INPUT record names. They sit in LINKAGE for
      field resolution but are not script-argument slots. *)
  linkage_pieces : Cabol_common.Linkage_role.pieces;
  (** Names of the ScriptContext 01 and its Constr-field children. *)
  omitted_flags : (string * var) list;
  (** OPTIONAL script-info children: upper-cased child name to the
      preamble boolean flag the M4 walker binds (true when the
      child's Maybe field is Nothing). Allocated in
      [Transform.transform_program] before the body lowers, since the
      preamble wraps the already-lowered body. *)
  linkage_records : (string * loc * data_entry node list) list;
  (** Full linkage records for hierarchical field resolution *)
  condition_values : (string * (string * string) list) list;
  (** Condition name mappings: variable -> (condition name, value) list *)
  redefines : (string * (string * Redefines_types.redefines_info)) list;
  (** REDEFINES mappings: redefining field -> (base field, extraction info) *)
  paragraph_names : string list;
  (** Paragraph names in declaration order — needed for PERFORM THRU *)
  working_storage_entries : data_entry node list;
  (** Raw WORKING-STORAGE data entries — needed for MOVE CORRESPONDING *)
  cbl77_decls : cbl77_decl list;
  (** CBL-77 candidacy snapshot: every denotable DATA DIVISION
      declaration ([cbl77_collect_decls] over the declared sections),
      taken before [Linkage_role.explode_field_roots] prepends its
      synthetic role records. The reference pre-pass and the lowering
      seam consult this — never the exploded records. *)
  select_utxo_names : string list;
  (** Identifiers bound by SELECT ... ASSIGN TO UTXO-REFERENCE.
      Values bound to these names are TxOutRef Data constants —
      INSPECT TALLYING uses this to project field 0 of TxInInfo
      list elements before comparing via equalsData. *)
  select_cbl88 : (string * cbl88_select_kind * string) list;
  (** CBL-88 SELECT byte slots: authored name, slot kind, literal
      text — populated from the ENVIRONMENT DIVISION SELECT clauses
      in [Transform.transform_program_unlocked] next to the SELECT
      name lists above; empty on hand-built lowering-API contexts
      (whose checks stay off the Cardano target anyway). *)
  select_script_names : string list;
  (** Identifiers bound by SELECT ... ASSIGN TO byte-string constants.
      Values bound to these names are [B bytes] Data ByteStrings.
      [lift_identifier_to_data] consults this set to skip the
      re-lift that would otherwise crash pluc with a type
      mismatch when comparing an already-Data binding. *)
  select_env_loc : loc;
  (** ENVIRONMENT DIVISION span: the SELECT clauses bind no
      per-clause source span in the AST, so a case-variant use of a
      SELECT binder (CBL-84, lane 69 r2) renders its "declared at"
      here — the division holding every SELECT clause. Set from
      [prog.environment.loc] in [Transform.transform_program_unlocked];
      dummy on hand-built lowering-API contexts (whose checks are off
      the Cardano target anyway). *)
  local_overrides : (identifier * (var * binding_kind)) list;
  (** Highest-priority name bindings, checked BEFORE LINKAGE field
      resolution. Used by PERFORM VARYING / UNTIL to shadow a
      LINKAGE-bound accumulator with the loop's lambda parameter, so
      [ADD I TO TOTAL] inside the body reads/writes the threaded local
      rather than the immutable LINKAGE field.

      Each entry records the kind its binder holds (R5 round-5 ONE
      DERIVATION): the CBL-62 element check consumes the kind stored
      with the override when it was installed, so no second
      classification pass can miss a binding form. Genuine iteration
      binders (SEARCH index, MAP key/value) record [K_element]; loop
      accumulators, linkage-leaf caches and function parameters record
      the kind the shadowed binding has in the installing (parent)
      context — exactly what peeling the layer would classify. *)
  loop_carried : string list;
  (** Lane 86 r26 (review r22 B5): names bound by enclosing inline-loop
      fix-spine accumulator lambdas (counters/key-values plus body
      accumulators, outermost first), visible to a nested loop lowered
      in the enclosing loop's rest position. A nested loop threads the
      names it does not itself bind as pass-through accumulator
      parameters, so state written before, inside and after every loop
      reaches the code after the nested loop instead of being dropped
      at its application boundary. Plain field: [{ ctx with ... }]
      copies preserve it; each loop lowering extends it around its own
      rest lowering only (body lowering inherits it unchanged). *)
  paragraph_bodies : (identifier * Cps_ast.term) list;
  (** Pre-transformed CPS bodies of named paragraphs, indexed by name.
      [PERFORM] and [PERFORM ... THRU] retrieve these and splice them
      inline at the call site so that ADD / MOVE / etc. mutations
      threaded through TLet shadows survive across the PERFORM into
      subsequent statements. *)
  paragraph_function_writes : (identifier * var list) list;
  (** Transitive WORKING-STORAGE writes of paragraphs compiled to
      shared functions (DEBT-D9 hybrid), indexed by paragraph name.
      PERFORM VARYING / UNTIL / VARYING-MAP consult this so a loop
      body that PERFORMs a function paragraph threads every variable
      the paragraph writes — the same accumulator threading direct
      mutations get. Empty on the default path (no paragraph becomes
      a function), so loop terms are unchanged there. *)
  paragraph_callees : (identifier * identifier list) list;
  (** Direct PERFORM callees of every paragraph, indexed by paragraph
      name. Lets loop threading see through pasted paragraphs to the
      function paragraphs called transitively beneath them. Empty on
      the default path. *)
  paragraph_stmts : (identifier * statement node list) list;
  (** Paragraph statement lists (AST, entry paragraph included) in
      declaration order — lets loop-accumulator collection gather
      writes of PERFORMed paragraphs transitively (lane 40 P2). *)
  map_fields : (identifier * map_decl) list;
  (** Identifiers declared with [MAP-OF KEY-TYPE TO VALUE-TYPE].
      Used by OpArrayAccess lowering to dispatch onto a Plutus
      Map walker rather than an OCCURS positional access, and by
      FOR EACH iteration to decide which leaf-unwrap to apply. *)
  txinfo_field_caches : txinfo_field_cache list;
  (** TxInfo fields declared bounded in LINKAGE metadata and bound once
      by the V3 preamble. Helper lowerings can reuse these bindings
      instead of repeatedly decoding the same ScriptContext field. *)
  txinfo_list_caches : txinfo_list_cache list;
  (** List-valued TxInfo fields whose cached Data value is also decoded
      once by the V3 preamble. Bounded scan helpers reuse these lists
      instead of repeatedly applying [UnListData] to the cached field. *)
  indexed_value_pair_caches : indexed_value_pair_cache list;
  (** Indexed [TxOut.value] pair lists that have already been decoded
      at a previous statement in the same reachable sequence. These are
      first-use caches, so they do not move possibly-failing list/field
      reads before the program point that originally performed them. *)
  indexed_txout_fields_caches : indexed_txout_fields_cache list;
  (** Indexed [TxOut] field lists decoded at a previous statement in the
      same reachable sequence. These let value/datum/assertion helpers
      share the same output/input-resolved field list once a statement has
      already reached that exact indexed [TxOut]. *)
  script_credential_caches : script_credential_cache list;
  (** [ScriptCredential] Data values constructed once for selected
      script-hash constants. Bounded script-hash scans reuse these instead
      of rebuilding [Constr 1 [hash]] at every helper call. *)
  bounded_asset_lookup_fn_caches : bounded_asset_lookup_fn_cache list;
  (** Shared bounded Value lookup functions keyed by already-bound Data
      policy/token variables and declared map bounds. These factor repeated
      non-lovelace asset scans without hoisting operand evaluation. *)
  ada_data_cache_var : var option;
  (** Shared [B ""] Data value for repeated lovelace lookups. This avoids
      rebuilding the ADA policy/token empty bytestring key across multiple
      direct lovelace scans. *)
  linkage_record_fields_caches : linkage_record_fields_cache list;
  (** LINKAGE record Constr field lists decoded at a previous statement in
      the same reachable sequence. These are first-use caches: they share
      sibling field access without moving the partial [UnConstrData] decode
      before the first source statement that reads that record. *)
  proven_output_script_hashes : proven_output_script_hash list;
  (** Flow facts established by earlier bounded exact-count guards.
      [count-tx-outputs-at-script X == 1] with [OUTPUTS OCCURS 1] proves
      that output index 0 is at immutable selected script hash [X] for
      subsequent statements in the same reachable sequence. *)
  proven_output_script_count_ones : proven_output_script_count_one list;
  (** Flow facts established by earlier successful
      [count-tx-outputs-at-script X == 1] guards for immutable selected
      script hashes. Later sum guards for the same hash may use this to
      replace aggregate-at-script checks with single matching-output checks
      inside the already-guarded branch. *)
  current_loop_exits : (cont * var list) list;
  (** Loop-exit join continuations in scope, innermost first (lane
      44). Each entry is [(exit_cont, params)]: [exit_cont] is bound
      by a [TLetCont] around the loop kernel whose body runs the
      loop's exit code, and [params] are its parameters in order —
      the kernel state (counter, then accumulators) the exit jump
      must carry. EXIT PERFORM in a loop body lowers to
      [TContApp (exit_cont, params)] reading the current bindings,
      so the loop completes at once with the current state and no
      later statement of the iteration runs. Nested PERFORMs push
      their own entry (innermost wins), so EXIT PERFORM only escapes
      the closest enclosing inline loop — matching COBOL semantics.
      Rests lowered after a nested loop inherit the outer entries
      (no reset), so an EXIT PERFORM there binds the lexically
      enclosing loop. Paragraph bodies start with [[]], so a bare
      EXIT PERFORM outside any inline loop keeps its located
      refusal. *)
  current_loop_cycles : (cont * var list) list;
      (** Lane 44 r7 (G1): the innermost-first stack of in-scope
          EXIT PERFORM CYCLE continue joins, mirroring
          [current_loop_exits]. *)
  in_scriptinfo_match : bool;
  check_policy : Cabol_common.Check_policy.t;
  (** Run-time check classes. Default [all_on]. The preamble drops a
      class only when it is off. *)
  cbl57_active : bool;
  (** Cardano-target gate for the located refusal rules: CBL-57 (user
      decision 2026-10-24, a procedure write to a LINKAGE item),
      CBL-61 (user decision 2026-10-25, a WS/LINKAGE name clash) and
      CBL-62 (round-2 user decision, an unsubscripted table-field
      reference) all refuse only on the Cardano target, where LINKAGE
      items are read-only transaction inputs. Set by
      [Transform.transform_program_unlocked] from the program's
      compiler target; default [false] so contexts built by hand
      (unit-level lowerings in tests) keep their previous behaviour. *)
  cbl57_spans : write_spans;
  (** Written-operand locations by statement location
      ([program.write_spans], filled by the parser). The CBL-57 refusal
      falls back to this lookup when the statement node misses in
      [cbl57_span_stmts]. *)
  cbl57_span_stmts : Cabol_common.Ast.write_span_stmts;
  (** Written-operand locations by statement node
      ([program.write_span_stmts], filled by the parser). The CBL-57
      refusal looks the written operand's location up here first, by
      physical identity of the innermost statement node, so identical
      locations from different COPY-expansions cannot collide. *)
  function_call_spans : (operand * loc) list;
  (** Source spans of FUNCTION-call operands
      ([program.function_call_spans], filled by the parser). The CBL-74
      FUNCTION-argument check resolves the offending call's span from
      this carrier by physical identity of the call operand; a call
      with no entry (a parser desugar that builds a fresh call, such as
      word-form MOD) keeps today's behavior. *)
  read_operand_spans : (Cabol_common.Ast.operand * Cabol_common.Ast.loc) list;
  (** Read-operand locations ([program.read_operand_spans], filled by
      the parser): one (operand, span) pair per identifier-carrying
      [operand]-rule reduction plus one ([OpIdentifier id], span) pair
      per bare-identifier read position. Lookup is by physical identity
      ([==]); a miss falls back to the enclosing span. *)
  read_qual_chains : (string * string list) list;
  (** Qualifier lists of the qualifier-dropping read productions
      ([program.read_qual_chains], filled by the parser): one
      (field-token, qualifiers) pair per reduction, [[]] for the
      unqualified spellings. Lookup is by physical identity of the
      field token object; a miss behaves as [[]]. *)
  occ_identities : (string * int * Cabol_common.Ast.loc) list;
  (** Parser-assigned occurrence identity ([program.occ_identities],
      filled by the parser): one (token object, per-parse id, token
      span) triple per identifier occurrence. Lookup is by physical
      identity ([==]) of the token string object, never by spelling
      or span; a miss means the name has no occurrence identity
      (a desugared or synthesized identifier). *)
  iteration_binders : string list;
  (** Names bound as iteration variables by the enclosing SEARCH
      VARYING index / PERFORM VARYING MAP key+value constructs — the
      genuine flow-local binders CBL-57 never refuses (they shadow
      consistently within the loop body). Loop ACCUMULATORS
      (body-mutated names threaded as lambda parameters, including
      LINKAGE names) are NOT listed here: a LINKAGE-denoting
      accumulator is a lost-write vehicle and is refused. Scoped by
      construction: installed with [{ ctx with ... }] on the body
      context only. *)
  lane34_binder_stack : (identifier * binder_install) list;
  (** Lane 34 round 9 (controller decision 2026-11-01, "Prove more,
      refuse the rest"): the binder install stack — which binder
      installed the innermost flow-local binding for each name
      ([B_map] with the declared MAP-OF element type, [B_search] for a
      SEARCH index, [B_counter] for a PERFORM VARYING counter).
      Innermost first, installed next to
      [local_overrides]/[iteration_binders] on the loop-body context
      only. Lets the shared classifier answer the kind the lowering's
      read observes — a MAP fact only while the innermost install is
      the MAP binder itself — following the lowering's own resolution
      order, never a WS-homonym name scan. *)
  lane34_void_spellings : string list;
  (** Lane 34 round 9, tested case-insensitively since round 11 (Z1):
      authored spellings targeted by at least one non-binder
      procedure write anywhere in the program (the binder's own
      binding writes are exempt), from the same write walk the
      lane-37 fixpoint consumes. A binder/SELECT fact for a name
      matching (case-insensitively, like SELECT resolution) a
      listed spelling has ended: the lowering reads the write's
      binding, not the original. *)
  lane34_rebind_counts : (string * int) list;
  (** Lane 34 round 11 (Z1): uppercase spelling to program-wide
      binder-form bind occurrence count — one entry per SEARCH
      VARYING index, EVALUATE MATCHING arm bind (["_"] excluded),
      PERFORM VARYING ... IN key/value install and PERFORM VARYING
      counter occurrence, over every paragraph and entry point body
      (a performed paragraph's own body is its own unit; the
      lowering pastes it at the PERFORM site, so its binds count
      program-wide). A binder name keeps its fact iff its count is
      at most 1 (its own install, never re-bound); a SELECT name
      keeps its fact iff its count is 0. Case-insensitive, like
      SELECT resolution itself (the lowering's own assoc is exact,
      so this over-voids — sound). *)
  lane34_data_kinds
    : (string * [ `Int | `Bytes | `Data | `Unknown ]) list;
  (** Lane 34 round 9: written scalar WS USAGE DATA storage key to its
      write-join kind — the join of every targeting write's source
      kind with the native empty-bytestring initial value (all Bytes
      -> Bytes, all Int -> Int, all Data -> Data, mixed or unknown ->
      Unknown). Computed once per program in
      [collect_lane37_storage_kinds]; the classifier consults it. *)
  string_digits_use : (string * Cabol_common.Ast.loc) option ref;
  (** Lane 37 (user decision 2026-10-27): first-use record for the
      shared COBOL-digits formatter. [None] until a STRING statement
      lowers an unsigned PIC 9 source; then [Some (var, loc)] naming
      the program-level helper binding and the first using STRING
      statement's location (for the helper's source-map spans).
      A reference cell so every [{ ctx with ... }] copy shares one
      program-level record; [Transform] binds the helper around the
      lowered body only when set, so programs without a numeric
      source keep byte-identical output. *)
  datum_presence_probed : bool ref;
  (** Lane 95 (user decision 2026-11-13): [false] until an
      [IS [NOT] OMITTED] probe on the datum root lowers (see
      [transform_omitted_probe]); then [true]. A reference cell so
      every [{ ctx with ... }] copy shares one program-level record;
      the probe lowers before [generate_v3_preamble] wraps the body,
      so the spending arm observes the whole body. Programs that
      never probe keep the previous behaviour bit-for-bit (the cell
      is never read for them). *)
  lane37_kinds : (string * [ `Int | `Bytes | `Bool | `List ] list) list;
  (** Lane 37 round 7 (controller decision 1): storage key to
      proven representation proofs, from the write-path greatest
      fixpoint ([Transform_expr.collect_lane37_storage_kinds]).
      Set once before lowering; the lane-37 classifiers (and
      lanes 36/38 through [operand_runtime_kind]) answer from
      this. Plain list (not a ref): computed once per program. *)
  pattern_binders : string list;
  (** EVALUATE MATCHING arm binds (CONSTR field names, ["_"] excluded)
      in scope for the arm body being lowered. Each arm binds its
      names through TLet to one Constr-field scalar (unwrapped by PIC,
      or raw Data via mark_data_bound), so reads and writes of that
      spelling in the arm body use the shadow, never the declared
      item — CBL-62 classifies them as scalars (see
      [Transform_expr.is_pattern_bound]), unless the name resolves to
      LINKAGE storage, whose field-chain read the TLet does not
      shadow. Installed per arm on the arm-body context only (sibling
      arms and WHEN OTHER keep the caller's binders). Term-neutral:
      check-only metadata, like [iteration_binders]. *)
  cbl62_multiply_bound : string list;
  (** Uppercase names bound more than once in the program (CBL-62
      single-binding rule, user decision 2026-10-27). Computed once per
      program; default []. *)
  lane38_builtin_dropped : string list;
  (** Lane 38 R4 X2: uppercase built-in names whose built-in proof is
      dropped by procedure writes (MOVE, SET, COMPUTE, ...). A built-in
      name that any statement writes gets the written kind only where
      X1 would keep it, else Unknown. Computed once per program in
      [collect_lane37_storage_kinds]; the classifier consults it. *)
  lane37_written_keys : string list;
  (** Lane 34 round 8: every storage key targeted by at least one
      procedure write, from the same write walk the lane-37 fixpoint
      consumes ([Transform_expr.collect_lane37_storage_kinds] third
      return). A scalar WS USAGE DATA item whose key is listed holds
      a written value, so the lane-34 N1 join
      ([lane34_data_kinds], same walk's fifth return) answers; an
      unlisted item holds its native empty-bytestring initial value
      (round 9, N2: Bytes, no longer the Data term). *)
  program_bound_names : string list;
  (** Lane 44 r5 (F2/N1): every name bound by a procedure write
      anywhere in the program (MOVE/COMPUTE/ADD/SUBTRACT/SET/STRING/
      UNSTRING/INSPECT destinations, CALL RETURNING, loop counters),
      flow-insensitive over every paragraph and entry-point body.
      An undeclared name on this list is an implicit flow-local
      (the write's [TLet] binds the raw name), so a comparison read
      of it is bound exactly as main compiled it; a name off this
      list (and off every flow binder) is genuinely unbound.
      Computed once per program in [Transform.transform_program_
      unlocked]; default []. *)
  data_index_names : string list;
  (** Lane 44 r8 (G1): every OCCURS ... INDEXED BY name declared
      anywhere in the DATA DIVISION (WORKING-STORAGE and LINKAGE, at
      any nesting level). An INDEXED BY name denotes the table's
      current position (the SEARCH lowering TLet's the index per
      position; an explicit VARYING or the generated TABLE_IDX
      shadows it through [local_overrides]). Declaration-side
      binder-form re-check against the DATA DIVISION (parser.mly):
      the grammar introduces no other bare-name binders — no
      DEPENDING ON, no KEY IS, no FILE SECTION/FD; REDEFINES items
      are DataDescriptions (found by [Transform_expr.
      ws_last_match_chain]), SELECT names resolve [R_select], 88s
      are condition-names (the refusal wording names them), and
      script-parameter/LINKAGE names resolve on their own arms. So
      this list is the only declaration-side gap in the shared
      resolution, and it exempts exactly that gap from the
      undeclared-comparison refusal — the lowering itself still
      reads such a name exactly as main does. Computed once per
      program in [Transform.transform_program_unlocked]; default
      []. *)
  program_binders_available : bool;
  (** Lane 44 r8 (G2): the whole-program binder pre-pass ran, so
      [program_bound_names] and [data_index_names] above are
      complete for this program and the undeclared-comparison
      refusal may fire. A hand-built context (a lowering-API caller
      with no program, e.g. the CPS producer seam tests) keeps the
      default [false]: the refusal stays silent and the lowering
      behaves as on main. An API caller that does supply complete
      binder lists may set this to [true] to opt into the refusal.
      Set once per program in [Transform.transform_program_
      unlocked]; default [false]. *)
  lane76_value_repr : (lane76_repr_key * lane76_value_repr) list ref;
  (** Lane 76 r7, lane 80 r2 (review r1 B1): the exact emitted
      binding spelling to the representation of the value a read of
      that binding observes at the current lowering point: the
      representation of the term the lowering itself bound (VALUE
      initialisation, MOVE/COMPUTE/STRING/SET writes, CALL
      RETURNING invalidation, loop counter/accumulator installs,
      MAP/SELECT/MATCHING binder installs, paragraph and branch
      joins), or [Lane76_unknown] (fall back to main's decision
      byte-for-byte). A reference cell so every [{ ctx with ... }]
      copy shares one program-order record, like
      [string_digits_use]: straight-line lowering order is program
      order, so a write site's install is visible to every later
      read; every merge point (IF/EVALUATE arms, loop back-edges
      and exits, paragraph PERFORM boundaries, scoped binder
      installs) snapshots, restores and joins explicitly — never
      leaks across scopes. The key is the binding the lowering
      creates, never a normalised spelling: the lowering preserves
      authored case in the emitted bindings ([TLet (id, ...)]
      binds [id] verbatim and a read observes [lookup_var ctx
      id]), so differently cased spellings bind distinct
      variables. A fact recorded under one spelling must never
      answer a read that resolves to another; anything the record
      does not prove under the read's own binding is
      [Lane76_unknown]. *)
  lane86_pending_checked : lane86_pending_checked option ref;
  (** Lane 86 r2 (review r1 B2): a checked arithmetic statement
      (ADD/SUBTRACT/COMPUTE with ON SIZE ERROR and/or NOT ON SIZE
      ERROR) whose size-join is ambiguous stashes its per-arm
      reaching states and a rest-combining closure here while its
      own lowering returns; the immediately enclosing statement
      sequencer takes it (matched by physical statement identity),
      lowers the following statements once per distinct arm state,
      and assembles the arms. A reference cell so every
      [{ ctx with ... }] copy shares it; each stash is consumed by
      exactly one sequencer step (stale entries are cleared
      unread). *)
  lane86_loop_flag : string option ref;
  (** Lane 86 r2 (review r1 B2): arm flag variable for loop
      cooperation, minted on demand (see [lane86_loop_single]):
      [None] unless an ambiguous checked statement in a
      single-statement loop body stashed and bound it. A reference
      cell so every [{ ctx with ... }] copy shares it; saved and
      restored around nested loops. *)
  lane86_loop_single : bool ref;
  (** Lane 86 r2 (review r1 B3): true while a loop lowers a
      single-statement body that may be an ambiguous checked
      statement. Checked lowering mints [lane86_loop_flag] on demand
      only in this case, so no-clause programs (which never stash)
      mint no fresh variables and keep byte-identical output. A
      reference cell so every [{ ctx with ... }] copy shares it;
      saved and restored around nested loops. *)
  lane86_has_size_clause : bool;
  (** Lane 86 r3 (review r2 F1): true when the program carries an
      ON SIZE ERROR or NOT ON SIZE ERROR clause on any
      ADD/SUBTRACT/COMPUTE (computed by a read-only pre-pass over
      every paragraph before lowering). The WS-PIC-Data to group
      conversion applies only then; clause-free programs keep the
      CBL-85 refusal byte-for-byte. A plain field: set once at
      procedure entry, every [{ ctx with ... }] copy preserves it. *)
  lane86_arm_sinks : lane86_arm_sink list ref;
  (** Lane 86 r3 (review r2 F6): stack of enclosing arm-record
      sinks. A loop lowering pushes [LoopSink] around its body
      lowering; a paragraph lowering pushes [ParaSink]. A
      statement-level take whose stash splits exactly two ways (no
      divisor arm, no per-receiver tree) records its arm flag and
      post-tail end states on the top sink and rebinds the flag as
      the take assembly's value, so an enclosing TEST AFTER loop
      exit (or a single-PERFORM loop body via the paragraph table)
      can lower the post-loop rest once per arm and select by the
      flag. Empty in straight-line code, so takes there keep the
      historical value and record nothing. A reference cell so
      every [{ ctx with ... }] copy shares it; each loop/paragraph
      lowering saves, pushes a fresh sink, and restores.
      r8 (review r6 B2) removed the r6 pre-loop snapshot stack with
      the divisor-take refusal it fed. *)
  lane86_para_arms : (string * lane86_arm_record) list ref;
  (** Lane 86 r3 (review r2 F6): arm records for paragraphs whose
      lowering recorded exactly one arm split, keyed by paragraph
      name. A TEST AFTER loop whose body is a single PERFORM of
      such a paragraph binds the pasted flag value and selects its
      post-loop rest per arm. Paragraphs selected as shared
      functions have their entry dropped (their flag stays inside
      the function). A reference cell so every [{ ctx with ... }]
      copy shares it. *)
  lane86_arm_complex : bool ref;
  (** Lane 86 r3 (review r2 F6): set when a divisor take or
      per-receiver tree fires inside the current sink. Those splits
      need more than one boolean flag, so a loop exit with exactly
      one boolean record still declines selection when this is set.
      Saved and restored by each loop/paragraph sink push/pop. *)
  lane86_outer_esc : string option ref;
  (** Lane 86 r3 (nested value export): the enclosing loop's
      exit-capture variable. Set from the loop's own [esc_opt]
      before its body is lowered (so a nested exit knows whether
      its tuple will be captured); saved and restored by each
      loop/paragraph sink push/pop. *)
  lane86_take_below : int ref;
  (** Lane 86 r11 (review r9 B3): maximum [lane86_loop_depth] at
      which a SIZE ERROR take lowered inside the current loop-body
      lowering (0 when none). Every split-producing take lowering
      marks it ([lane86_flag_wrap] fires on all of them: both arm
      bodies, the divisor zero-test body, and every per-receiver
      tree leaf body). Saved and reset by each sink push; popped by
      accumulation (the parent sees the deepest take in the whole
      subtree). A custom single-nested-loop splice with no selectable
      record above a take at depth >= 3 discards the take's split
      (the nested exit tuple is dropped by the splice-through), so
      it refuses located (see the until-exit selection). *)
  lane86_loop_depth : int ref;
  (** Lane 86 r11 (review r9 B3): number of inline-loop lowerings
      enclosing the statement currently lowering. Incremented by
      every loop lowering (UNTIL/VARYING via [lane86_push_sink],
      TIMES around its body lowering); paragraphs do not count.
      Saved and restored with the sink cells. Compared against the
      sink count at take time: a strict excess means a loop on the
      path pushed no arm sink (PERFORM TIMES), so the enclosing
      splice cannot thread the take's flag scope outward. *)
}

(** Lane 86 r3 (review r2 F6): one recorded checked-statement arm
    split. [arm_flag] is the flag variable the take rebound as its
    assembly's value (bound by both arms, dominating the loop
    exit); [arm_ovf_end]/[arm_fit_end] are the representation end
    states after that statement's intra-body tail;
    [arm_stmt] is the checked statement (physical identity, kept
    to the loop body's top level: takes nested in handlers or
    IF/EVALUATE arms record too, and the loop only selects on a
    record whose statement is its own top-level body).
    [arm_nesting] is the number of loops enclosing the take at
    lowering time (the [LoopSink] entries below the sink-stack top
    then; paragraph sinks are not loops and do not count). A take
    nested two loops deep needs the depth-3 tuple repack chain the
    loop exits do not build, so a real split at [arm_nesting >= 2]
    is refused with a located diagnostic instead of faulting; a
    take with one enclosing loop (or none) forwards as today.
    [arm_gap_up] is the take-time excess of [lane86_loop_depth]
    over the sink count (own sink included): the number of loops
    above the take's loop that pushed no arm sink. A TEST AFTER
    consumer above such a loop reads the arm flag out of scope,
    so it refuses located (see the until-exit selection). *)
and lane86_arm_record = {
  arm_flag : string;
  arm_ovf_end : (lane76_repr_key * lane76_value_repr) list;
  arm_fit_end : (lane76_repr_key * lane76_value_repr) list;
  arm_stmt : statement node;
  arm_exports : string list;
  arm_nesting : int;
  arm_gap_up : int;
}

(** Lane 86 r3 (review r2 F6): where a take records its arm split.
    [LoopSink] collects one loop body lowering's records (exactly
    one top-level record selects the loop exit; a TEST AFTER loop
    with an empty rest and exactly one record re-exports it to the
    enclosing sink and exits with the flag as its value, so nested
    loops compose). [ParaSink] collects one paragraph lowering's
    records (exactly one is saved to [lane86_para_arms]). *)
and lane86_arm_sink =
  | LoopSink of lane86_arm_record list ref
  | ParaSink of string * lane86_arm_record list ref

(** Lane 86 r2 (review r1 B1/B2): per-arm continuation data for one
    checked arithmetic statement. The statement lowering builds its
    core (value, checks, stores, handler bodies) as usual, snapshots
    the representation state at the end of each arm, and — when the
    arm-end states disagree — stashes this record; the enclosing
    sequencer lowers the rest of the statement list once per
    distinct arm state ([pending_div0]/[pending_ovf]/[pending_fit])
    and calls [pending_combine] with the three rest terms (the
    divisor rest is ignored when [pending_div0] is [None]). When the
    arm-end states agree the statement keeps the historical single
    lowering and nothing is stashed. *)
and lane86_pending_checked = {
  pending_stmt : statement node;
  (** Physical identity of the checked statement (matched with [==]
      by the enclosing sequencer). *)
  pending_div0 : (lane76_repr_key * lane76_value_repr) list option;
  (** Reaching state down the zero-divisor arm ([None] when the
      expression does not divide). *)
  pending_ovf : (lane76_repr_key * lane76_value_repr) list;
  (** Reaching state down the size-overflow arm (after the fitting
      receivers stored and the ON body ran). *)
  pending_fit : (lane76_repr_key * lane76_value_repr) list;
  (** Reaching state down the fit arm (after every store and the NOT
      body ran). *)
  pending_combine :
    (Cps_ast.term -> Cps_ast.term -> Cps_ast.term) ->
    Cps_ast.term ->
    Cps_ast.term ->
    Cps_ast.term ->
    Cps_ast.term;
  (** [pending_combine seq rest_div0 rest_ovf rest_fit] builds the
      complete statement-plus-rest term, sequencing each arm prefix
      with its rest via [seq] (the sequencer's completion-point
      threading, already closed over the in-scope loop-exit
      stack). The divisor rest is ignored when [pending_div0] is
      [None]. Unused when [pending_ovf_tree] is [Some] (the tree
      path assembles instead). *)
  pending_ovf_tree : lane86_ovf_tree option;
  (** Per-receiver overflow patterns (Lane 86 r3, review r2 F5):
      [None] for a single overflow arm ([pending_ovf] serves every
      overflow pattern). [Some] when two or more bounded receivers
      disagree with their stored representations: the overflow arm
      splits by which receivers preserved, and the take lowers the
      rest once per pattern end state. *)
}

and lane86_ovf_tree = {
  tree_leaf_ends :
    (int * (lane76_repr_key * lane76_value_repr) list) list;
  (** Handler-end reaching state per non-empty overflow pattern
      ([mask] bit [i] = the [i]-th ambiguous bounded receiver
      overflowed; mask 0 = the all-ambiguous-fit pattern, present
      only when some unambiguous bounded receiver can overflow
      alone). The take lowers the rest under each distinct end
      state. *)
  tree_combine :
    (Cps_ast.term -> Cps_ast.term -> Cps_ast.term) ->
    Cps_ast.term ->
    (int -> Cps_ast.term) ->
    Cps_ast.term ->
    Cps_ast.term;
  (** [tree_combine seq rest_div0 rest_of_leaf rest_fit] builds the
      shared skeleton with full pattern selection:
      [rest_of_leaf mask] is the rest lowered under that leaf's end
      state (mask 0 included when present); the fit arm uses
      [rest_fit]. *)
}

(** Lane 86 r3: loops enclosing the statement currently lowering:
    the [LoopSink] entries below the sink-stack top. At take-lowering
    time the top is the take's own sink (a loop lowering its body) or
    a paragraph sink (a take directly in a paragraph); either way
    everything below the top encloses the take. Paragraph sinks are
    not loops and do not count. *)
let lane86_enclosing_loop_count ctx =
  match !(ctx.lane86_arm_sinks) with
  | _ :: rest ->
      List.fold_left
        (fun n -> function LoopSink _ -> n + 1 | ParaSink _ -> n)
        0 rest
  | [] -> 0

(** Lane 86 r2 (review r1 B2): normalise a representation snapshot
    for comparison (newest install per key wins, then sort): two
    arm-end states are equal iff the same names prove the same
    representations. *)
let lane86_norm_state st =
  let rec dedupe seen = function
    | [] -> []
    | (k, r) :: rest ->
        if List.mem k seen then dedupe seen rest
        else (k, r) :: dedupe (k :: seen) rest
  in
  List.sort compare (dedupe [] st)

(** Lane 86 r2: true iff every given arm-end state proves the same
    representations (the checked statement's join is exact, so one
    lowering of the following statements serves every arm). *)
let lane86_states_agree states =
  match states with
  | [] | [ _ ] -> true
  | first :: rest ->
      let norm = lane86_norm_state first in
      List.for_all (fun s -> lane86_norm_state s = norm) rest

(** Lane 86 r2: take this statement's stashed checked-statement data
    (set while its own lowering returns), clearing the cell either
    way. A stash for any other statement is stale and is cleared
    unread. Shared with the loop lowerings (module-cycle freedom). *)
let take_lane86_pending ctx stmt =
  match !(ctx.lane86_pending_checked) with
  | None -> None
  | Some p ->
      ctx.lane86_pending_checked := None;
      if p.pending_stmt == stmt then Some p else None

(** Key a user name by the exact binding spelling the lowering
    creates. COBOL names are case-insensitive, but the lowering
    preserves authored case in the emitted bindings, so two
    differently cased spellings are two distinct variables (review
    r1 B1); normalising here would let a fact about one binding
    answer a read of another. Callers record under the spelling
    the write binds and look up under the spelling the read
    resolves to ([lookup_var ctx id]); anything else stays
    [Lane76_unknown]. *)
let lane76_key id = id

(** Record the representation a lowering bind establishes for [id] —
    the exact spelling the bind emits — shadowing any older entry
    (straight-line program order: the newest install is the
    reaching write). *)
let lane76_record_repr ctx id repr =
  ctx.lane76_value_repr :=
    (lane76_key id, repr) :: !(ctx.lane76_value_repr)

(** Invalidate [id]: the reaching representation is no longer
    proven (CALL RETURNING, alias writes, merge joins, PERFORM
    callee effects, loop-carried writes). Lane 76 r8 (rule 1):
    invalidation records an explicit [Lane76_unknown] entry, never
    a removal — joins treat a key missing from any incoming state
    as that state's value (entry value or [Lane76_unknown]), so a
    name invalidated in all arms is [Lane76_unknown] after the join
    instead of resurrecting its stale entry fact (review r7 B1). *)
let lane76_invalidate_repr ctx id =
  lane76_record_repr ctx id Lane76_unknown

(** The reaching representation of [id] — the exact binding the
    read resolves to ([lookup_var ctx id] at the read site): the
    newest install under that spelling, or [Lane76_unknown] when
    nothing proves it. *)
let lane76_lookup_repr ctx id =
  let key = lane76_key id in
  match List.assoc_opt key !(ctx.lane76_value_repr) with
  | Some r -> r
  | None -> Lane76_unknown

(** Lane 80: element-level reaching representation. A DATA-table
    element's held value is tracked per [(array, 1-based literal
    index)] under a composite key [[ARR#idx]] in the same cell, so
    snapshots, restores and branch joins handle it with no extra
    merge code (those walk keys agnostically). COBOL user names never
    contain ['#'], so element keys cannot collide with scalar keys.
    The array spelling is likewise exact (lane 80 r2, review r1
    B1): a write through one spelling never answers a read
    through another. Dynamic-index writes and any other statement
    that may write an unknown element invalidate every index of
    the array ([lane76_invalidate_array_elems]). *)
let lane76_elem_key arr idx = lane76_key arr ^ "#" ^ string_of_int idx

let lane76_record_elem_repr ctx arr idx repr =
  ctx.lane76_value_repr :=
    (lane76_elem_key arr idx, repr) :: !(ctx.lane76_value_repr)

let lane76_lookup_elem_repr ctx arr idx =
  match
    List.assoc_opt (lane76_elem_key arr idx) !(ctx.lane76_value_repr)
  with
  | Some r -> r
  | None -> Lane76_unknown

let lane76_invalidate_array_elems ctx arr =
  let prefix = lane76_key arr ^ "#" in
  let plen = String.length prefix in
  let keys =
    List.fold_left
      (fun acc (k, _) ->
        if String.length k >= plen
           && String.sub k 0 plen = prefix
           && not (List.mem k acc)
        then k :: acc
        else acc)
      [] !(ctx.lane76_value_repr)
  in
  List.iter
    (fun k ->
      ctx.lane76_value_repr :=
        (k, Lane76_unknown) :: !(ctx.lane76_value_repr))
    keys

(** Invalidate [id] and every tracked element of the array [id]
    names (no-op for a pure scalar: user names never contain ['#']).
    Use at every write-list-driven invalidation (loop exits, PERFORM
    boundaries), where the list may carry an array base name. *)
let lane76_invalidate_name_for_writes ctx id =
  lane76_invalidate_repr ctx id;
  lane76_invalidate_array_elems ctx id

(** Join two reaching representations: agreement keeps it, any
    disagreement is [Lane76_unknown] (main's behaviour
    byte-for-byte). *)
let lane76_join_repr a b = if a = b then a else Lane76_unknown

(** Snapshot the current record (branch/loop/paragraph merge
    handling): later [lane76_restore_repr] brings it back,
    discarding installs made inside the merged region. *)
let lane76_snapshot_repr ctx = !(ctx.lane76_value_repr)

(** Restore a snapshot, discarding the region's installs. *)
let lane76_restore_repr ctx saved = ctx.lane76_value_repr := saved

(** Install the join of two branch-end states. Lane 76 r8
    (rule 1): [entry] is the state the branches forked from. A key
    missing from any incoming state counts as that state's value
    (its entry value, or [Lane76_unknown] when the entry has none)
    — a name invalidated in all arms is [Lane76_unknown] after the
    join (review r7 B1). Names untouched on both paths keep their
    entry state. *)
let lane76_join_branches ctx entry s_then s_else =
  let lookup_in s k =
    match List.assoc_opt k s with
    | Some r -> r
    | None -> (
        match List.assoc_opt k entry with
        | Some r -> r
        | None -> Lane76_unknown)
  in
  let keys =
    List.sort_uniq String.compare
      (List.map fst entry @ List.map fst s_then @ List.map fst s_else)
  in
  List.iter
    (fun k ->
      match lane76_join_repr (lookup_in s_then k) (lookup_in s_else k) with
      | Lane76_unknown -> lane76_invalidate_repr ctx k
      | r ->
          if lane76_lookup_repr ctx k = r then ()
          else lane76_record_repr ctx k r)
    keys

(** Empty context for initialization *)
let empty_context =
  {
    vars = [];
    linkage_fields = [];
    linkage_param_names = [];
    script_params = [];
    script_purpose = No_context;
    reference_input_names = [];
    linkage_pieces = Cabol_common.Linkage_role.empty;
    omitted_flags = [];
    linkage_records = [];
    condition_values = [];
    redefines = [];
    paragraph_names = [];
    working_storage_entries = [];
    cbl77_decls = [];
    select_utxo_names = [];
    select_cbl88 = [];
    select_script_names = [];
    select_env_loc = dummy_loc;
    local_overrides = [];
    loop_carried = [];
    paragraph_bodies = [];
    paragraph_function_writes = [];
    paragraph_callees = [];
    paragraph_stmts = [];
    map_fields = [];
    txinfo_field_caches = [];
    txinfo_list_caches = [];
    indexed_value_pair_caches = [];
    indexed_txout_fields_caches = [];
    script_credential_caches = [];
    bounded_asset_lookup_fn_caches = [];
    ada_data_cache_var = None;
    linkage_record_fields_caches = [];
    proven_output_script_hashes = [];
    proven_output_script_count_ones = [];
    current_loop_exits = [];
    current_loop_cycles = [];
    in_scriptinfo_match = false;
    check_policy = Cabol_common.Check_policy.all_on;
    cbl57_active = false;
    cbl57_spans = [];
    cbl57_span_stmts = [];
    function_call_spans = [];
    read_operand_spans = [];
    read_qual_chains = [];
    occ_identities = [];
    iteration_binders = [];
    lane34_binder_stack = [];
    lane34_void_spellings = [];
    lane34_rebind_counts = [];
    lane34_data_kinds = [];
    string_digits_use = ref None;
    datum_presence_probed = ref false;
    lane37_kinds = [];
    pattern_binders = [];
    cbl62_multiply_bound = [];
    lane38_builtin_dropped = [];
    lane37_written_keys = [];
    program_bound_names = [];
    data_index_names = [];
    program_binders_available = false;
    lane76_value_repr = ref [];
    lane86_pending_checked = ref None;
    lane86_loop_flag = ref None;
    lane86_loop_single = ref false;
    lane86_has_size_clause = false;
    lane86_arm_sinks = ref [];
    lane86_para_arms = ref [];
    lane86_arm_complex = ref false;
    lane86_outer_esc = ref None;
    lane86_take_below = ref 0;
    lane86_loop_depth = ref 0;
  }

(** {2 LINKAGE ScriptContext pieces}

    The one argument is a record. {!Cabol_common.Linkage_role.of_records}
    reads its 05s as Constr fields. *)

(** Look up a variable in context, falling back to the original name.
    Lane 69 r3 (user decision 2026-11-11, "names are case-sensitive"):
    the match is exact — a case-variant reference must never resolve
    through this fallback (the CBL-84 pre-pass refuses it first). *)
let lookup_var ctx id =
  match List.find_opt (fun (k, _) -> String.equal k id) ctx.vars with
  | Some (_, v) -> v
  | None -> id

let lowering_purpose ctx =
  match ctx.script_purpose with
  | Named purpose -> purpose
  | No_context | Any_purpose -> Spending

let is_r1 ctx =
  match ctx.script_purpose with
  | No_context -> ctx.linkage_pieces.context = None
  | Named _ | Any_purpose -> false
