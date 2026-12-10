(** Utility functions for CPS transformation
    
    This module contains common utility functions extracted from the main
    transform module to reduce code duplication. *)

open Cabol_common.Ast
open Cps_ast

(** The AST-to-CPS transform and the CPS-to-UPLC backend share the mutable
    name supply below. Keep both phases on one process-wide lock so a backend
    reset cannot interleave with a concurrent source transform. *)
let compiler_state_mutex = Mutex.create ()

let with_compiler_state_lock body =
  Mutex.lock compiler_state_mutex;
  Fun.protect
    ~finally:(fun () -> Mutex.unlock compiler_state_mutex)
    body

(** Generate fresh variable names *)
let var_counter = ref 0

(** Source location currently being transformed. Set by
    [transform_stmt] before descending into a CABOL statement,
    restored afterwards. [fresh_var] records this against the freshly
    minted name so the sourcemap layer can map structural CPS terms
    back to the statement that produced them. *)
let current_stmt_loc : Cabol_common.Ast.loc option ref = ref None

(** Innermost statement node currently being transformed. Set alongside
    [current_stmt_loc] by [with_stmt_node] (which [transform_stmt] and
    the direct PERFORM lowering paths use), restored afterwards. The
    CBL-57/CBL-61 refusal layer reads it to key written-operand
    locations by physical identity of the statement node, so two
    COPY-expansions sharing one source location cannot collide (desugaring
    re-keys rebuilt statements, so they still hit); a miss (a statement
    the parser did not record) falls back to the location. *)
let current_stmt_node
    : Cabol_common.Ast.statement Cabol_common.Ast.node option ref =
  ref None

(** [name -> loc] side-table populated by [fresh_var]. Copied by
    [Transform.transform_program_with_locations] to enrich the AST-derived
    loc_map with locations for synthetic names that don't exist in the AST.

    Reset alongside [reset_var_counter] between compilations. *)
let fresh_var_locs : (string, Cabol_common.Ast.loc) Hashtbl.t =
  Hashtbl.create 256

(** Names bound to raw Data values by CALL "data-constr-field-data".
    Subsequent references to these names — typically as the USING
    argument of another data-constr-* CALL — must not be re-lifted
    via PIData / PBData by [lift_operand_to_data]; they already are
    Data. Populated by the CALL builder, consulted by the operand
    lifter, reset alongside [reset_var_counter] between
    compilations. *)
let data_bound_names : (string, unit) Hashtbl.t = Hashtbl.create 16

let mark_data_bound name =
  Hashtbl.replace data_bound_names name ()

let is_data_bound name =
  Hashtbl.mem data_bound_names name

(** Lane 59 r3: remove a declaration-time mark. Only the r3
    whole-program analysis calls this, once per compilation, to leave a
    WORKING-STORAGE leaf scalar with no Data-valued write on any path
    unmarked (its init scalar is native, so operand lifting must wrap
    it). Names with a Data-valued write keep their mark. *)
let unmark_data_bound name =
  Hashtbl.remove data_bound_names name

(** Lane 68 r2 B1: loop-machinery provenance. Maps a loop fix spine's
    self binder to the (variable, declared-store) pairs the lowering
    generated for the loop's own counter or step (VARYING/TIMES: the
    single counter; UNTIL/MAP: none — those forms generate no counter
    rebind). The flag tells whether the counter denotes a declared
    store (a WS/LINKAGE/table item shared across executions) rather
    than a loop-local implicit (fresh per execution): lane 86 r18
    (N2) pushes a caller rest observing an undeclared counter only
    where execution carries it, and always pushes for a declared
    one. A loop-body accumulator write rebinds a kernel parameter
    too, but it is a body write, not machinery, however it is
    lowered. The gate in [Transform_perform] consults this table
    instead of guessing by term shape. Populated by the four loop
    lowerings as they build their spines; cleared by
    [reset_var_counter] between compilations. Entries from an earlier
    compilation can never collide: the self binder is a
    process-unique fresh name within a compilation (the counter
    resets only alongside this table), and every spine built in this
    compilation registers before any gate reads it. Spines from
    non-PERFORM fix builders have no entry and keep the historical
    shape rule. *)
let loop_machinery_names : (string, (string * bool) list) Hashtbl.t =
  Hashtbl.create 16

let mark_loop_machinery self vars =
  Hashtbl.replace loop_machinery_names self vars

let loop_machinery_of self =
  Hashtbl.find_opt loop_machinery_names self

let fresh_var prefix =
  incr var_counter;
  let name = Printf.sprintf "%s_%d" prefix !var_counter in
  (match !current_stmt_loc with
   | Some loc -> Hashtbl.replace fresh_var_locs name loc
   | None -> ());
  name

(** Lane 86 r29 (ADDENDUM 17(1)): exact-power-of-10 by integer
    arithmetic (a float [10.0 **] would round above 2^53; [n] is at
    most 18 at literal sites — wider powers are chunked by the
    binders). Moved verbatim from [Transform.lane86] so the exact
    engine in [Transform_expr] and the capacity binders share it. *)
let int_pow10 n =
  let rec go i acc = if i <= 0 then acc else go (i - 1) (acc * 10) in
  go n 1

(** Lane 38 R6 R1: recorded lane-38 refusals (CBL-74/75 and the
    CBL-67 extension). During lowering the checks only RECORD
    (check-only: no fresh variables, no term change). If the lowering
    of the whole program raises any error (any BASE error: validator,
    purpose gates, CBL-57/61/62.., lanes 36/37 checks, unsupported
    patterns, ...), that error propagates exactly as BASE reports it
    and the recorded refusals are discarded ([lane38_clear] on the
    lowering error path; the next compilation's reset clears anyway).
    If the whole lowering succeeds, [lane38_raise_recorded] raises the
    recorded refusal with the smallest source position (line, then
    column; ties keep the recording order) — the final phase of the
    lowering, before the backend/optimizer runs (the single raise
    point; backend-phase errors after lowering are out of scope).
    Consequence: a program with a lane-38 mismatch and any other
    compile error reports the other error first; after it is fixed,
    the lane-38 error appears. R1 replaces the R4/R5 per-statement
    deferral (Z2/X4); the Z3 source order stays. *)
let lane38_pending : (Cabol_common.Ast.loc * string * string) list ref =
  ref []

let lane38_record loc code msg =
  lane38_pending := !lane38_pending @ [ (loc, code, msg) ]

(** Lane 38 R6 R1 (kept from R5 Z3): source-order final raise. The
    recorded refusal with the smallest source position (line, then
    column) wins; ties keep the lowering (recorded) order. Comparison
    is on the 1-based positions the parser records (the same positions
    X5 pins). *)
let lane38_position_key (loc : Cabol_common.Ast.loc) =
  (loc.line_start, loc.col_start)

let lane38_first_in_source_order () =
  match !lane38_pending with
  | [] -> None
  | first :: rest ->
      Some
        (List.fold_left
           (fun (bloc, _, _ as best) (loc, _, _ as cand) ->
             if lane38_position_key loc < lane38_position_key bloc then cand
             else best)
           first rest)

(** Lane 38 R6 R1: discard recorded lane-38 refusals. Called on the
    lowering error path so a BASE error never reports a stale lane-38
    refusal. *)
let lane38_clear () = lane38_pending := []

(** Lane 38 R6 R1: the final phase of the CPS lowering. Raises the
    smallest-source-order recorded refusal (when any), clearing the
    record first. No-op when nothing is recorded; allocates nothing.
    Single raise point: called once per compilation after the whole
    lowering succeeds, before the backend/optimizer runs
    ([Transform.transform_program_unlocked]). *)
let lane38_raise_recorded () =
  match lane38_first_in_source_order () with
  | None -> ()
  | Some (loc, code, msg) ->
      lane38_pending := [];
      raise
        (Transform_error.Error (Transform_error.StringRule (loc, code, msg)))

(** Lane 69 r7 (controller ruling 2026-11-12, shrink the seam): the
    lowering's own record of flow-local binder scope. [cbl84_flow_installs]
    holds every flow-local binder installation the lowering performs —
    PERFORM VARYING counters (declared or not), MAP-OF key/value,
    EVALUATE MATCHING arm binds, SEARCH stepped names — as
    (spelling, definition-site span, installing-statement span) in
    lowering order. [cbl84_unbound_uses] holds every read of a name
    nothing binds exactly (the [R_unknown] arm of identifier
    resolution, which emits the unbound reference that dies as
    [BE-CPS-WF] when nothing captures it) as (spelling, operand span,
    enclosing-statement span) in lowering order. Both are populated
    during lowering only (never by the reference pre-pass) and carry
    no CPS effect: entries are appended, never read, until the
    post-splice scope check ([Transform_expr.check_cbl84_flow_scope])
    consumes them after paragraph splicing. Cleared per compilation
    with the other transform-time state below. *)
let cbl84_seq = ref 0

let next_cbl84_seq () =
  let s = !cbl84_seq in
  incr cbl84_seq;
  s

let cbl84_flow_installs : (string * Cabol_common.Ast.loc * Cabol_common.Ast.loc * int) list ref =
  ref []

let cbl84_unbound_uses : (string * Cabol_common.Ast.loc * Cabol_common.Ast.loc * int) list ref =
  ref []

let cbl84_unbound_writes : (string * Cabol_common.Ast.loc * Cabol_common.Ast.loc * int) list ref =
  ref []

(** Lane 69 r8 (review r7 B4): shared-PERFORM call arguments. On the
    shared-function route a call passes its parameters by name
    ([build_call]); an argument naming a value no binder dominates
    is a free variable in the final term, exactly like an unbound
    source read. Each emission carries its OWN source operand span:
    the operand token of the body's read or write the argument (or
    result rebinding) stands for — [build_call] resolves it from the
    body's unbound-name emissions within the called paragraph's
    transitive body (nothing is recorded when the body has no such
    emission: an exact or bound name never produces a candidate).
    The body emission's statement anchors dominance inside the
    callee; the call-site span anchors it at the call; [pname] scopes
    body-operand and SEARCH-copy lookups to the called paragraph's
    transitive body. Only consumed for free spellings, like the
    other tables. *)
let cbl84_callarg_uses : (string * Cabol_common.Ast.loc * Cabol_common.Ast.loc * Cabol_common.Ast.loc * string * int * int) list ref =
  ref []

(** Lane 69 r10 (R9-B2): the dedup key carries the body's emission
    sequence — one argument per body occurrence, so two COPY
    expansions of one copybook line (same spelling, same span) plant
    distinct copies. A re-recorded occurrence reuses its sequence
    (identity-keyed allocation), so repeated lowering passes still
    share one copy per (occurrence, site). *)
let cbl84_record_callarg name body_op_loc body_stmt_loc site_loc pname body_seq =
  match
    List.find_opt
      (fun (n, o, _, c, _, b, _) ->
        n = name && o = body_op_loc && c = site_loc && b = body_seq)
      !cbl84_callarg_uses
  with
  | Some (_, _, _, _, _, _, q) -> q
  | None ->
      let q = next_cbl84_seq () in
      cbl84_callarg_uses :=
        !cbl84_callarg_uses
        @ [ (name, body_op_loc, body_stmt_loc, site_loc, pname, body_seq, q) ];
      q

(** Lane 69 r8 (review r7 B2): SEARCH VARYING references. The unrolled
    SEARCH compiles the VARYING operand away (it binds the stepped
    names to literals), so the post-splice walk cannot see the
    reference. The lowering records every R_unknown VARYING name here
    — the VARYING operand span, the anchor span the post-splice check
    evaluates (the SEARCH statement span; a call-site span for copies
    planted by [build_call] for shared callees) — in lowering order.
    The walk evaluates each entry against the scope at its anchor:
    CBL-84 when no exact binder dominates and a case-differing binder
    does. The declaration-side checks (CBL-84 for UNIQUE denotations,
    CBL-83 on INDEXED BY tables) run first at lowering and keep
    precedence. *)
let cbl84_search_refs :
    (string * Cabol_common.Ast.loc * Cabol_common.Ast.loc * int * int option)
    list ref =
  ref []

(** Lane 69 r10: parser-assigned occurrence identity for a token
    string object. [occ_id_of names name] is the per-parse id the
    parser assigned to this exact occurrence ([==]), or [None] for a
    desugared or synthesized identifier with no source occurrence. *)
let occ_id_of names name =
  match List.find_opt (fun (s, _, _) -> s == name) names with
  | Some (_, q, _) -> Some q
  | None -> None

(** Lane 69 r10: source span of a token string object. [occ_loc_of
    names name] is the span the parser recorded for this exact
    occurrence ([==]), or [None] for a desugared or synthesized
    identifier with no source occurrence. Refusals locate the
    specific mismatching token through this (R9-B4), falling back
    to the enclosing span when the token was never noted. *)
let occ_loc_of names name =
  match List.find_opt (fun (s, _, _) -> s == name) names with
  | Some (_, _, l) -> Some l
  | None -> None

(** Lane 69 r10: occurrence-keyed record allocation. Each table maps a
    parser occurrence id to the lowering sequence allocated for it, so
    one source occurrence re-recorded (re-lowered shared bodies,
    repeated lowering passes) reuses its sequence, while separate
    occurrences — including two COPY expansions of one copybook line
    (same spelling, same span, distinct ids) — always allocate fresh
    sequences. A request with no occurrence id (generated plumbing:
    desugared or synthesized identifiers) keeps the legacy
    spelling-and-span dedup; plumbing has no source occurrence to
    share. *)
let cbl84_install_by_occ : (int, int) Hashtbl.t = Hashtbl.create 64
let cbl84_use_by_occ : (int, int) Hashtbl.t = Hashtbl.create 64
let cbl84_write_by_occ : (int, int) Hashtbl.t = Hashtbl.create 64
let cbl84_search_by_occ : (int, int) Hashtbl.t = Hashtbl.create 64

(** Lane 69 r11 (review r10 ruling 5): lowering sequences allocated
    for plumbing without a parser occurrence id — desugared or
    synthesized identifiers with no source occurrence. A plumbing
    sequence never decides a verdict for a user name: when such a
    node is the only evidence, the walk records a coverage gap and
    never refuses. Marked at allocation in every [None]-occurrence
    branch below; consulted by the post-splice scope check. *)
let cbl84_plumbing_seqs : (int, unit) Hashtbl.t = Hashtbl.create 64

let cbl84_mark_plumbing q = Hashtbl.replace cbl84_plumbing_seqs q ()

let cbl84_is_plumbing_seq q = Hashtbl.mem cbl84_plumbing_seqs q

let cbl84_record_searchref ?(occ = None) name vary_op_loc anchor_loc =
  match occ with
  | Some q0 -> (
      match Hashtbl.find_opt cbl84_search_by_occ q0 with
      | Some q -> q
      | None ->
          let q = next_cbl84_seq () in
          Hashtbl.replace cbl84_search_by_occ q0 q;
          cbl84_search_refs :=
            !cbl84_search_refs
            @ [ (name, vary_op_loc, anchor_loc, q, occ) ];
          q)
  | None -> (
      (* Lane 69 r12 (review r11 missing-ID invariant): an occurrence
         without a parser id never borrows a user record — only an
         already-plumbing record is reused (see [cbl84_record_install]
         for the invariant). *)
      match
        List.find_opt
          (fun (n, _, a, _, _) -> n = name && a = anchor_loc)
          !cbl84_search_refs
      with
      | Some (_, _, _, q, _) when cbl84_is_plumbing_seq q -> q
      | _ ->
          let q = next_cbl84_seq () in
          cbl84_mark_plumbing q;
          cbl84_search_refs :=
            !cbl84_search_refs
            @ [ (name, vary_op_loc, anchor_loc, q, occ) ];
          q)

(** Lane 69 r10 (R9-B1): a call-site copy of a body SEARCH emission.
    Copies are keyed by (body occurrence, call site): each body
    occurrence — including two COPY expansions of one copybook line
    with the same span — plants its own copy per call site under a
    fresh sequence, carrying the body's occurrence identity, never
    merged with the body emission or with a same-spelled copy.
    Re-recorded copies (repeated lowering passes) reuse their
    sequence. *)
let cbl84_record_searchref_copy occ name vary_op_loc site_loc =
  match
    List.find_opt
      (fun (_, _, c, _, o) -> o = Some occ && c = site_loc)
      !cbl84_search_refs
  with
  | Some (_, _, _, q, _) -> q
  | None ->
      let q = next_cbl84_seq () in
      cbl84_search_refs :=
        !cbl84_search_refs @ [ (name, vary_op_loc, site_loc, q, Some occ) ];
      q

(** Lane 69 r12 (review r11 B2): the original body record sequence
    behind a call-site SEARCH copy [q] — through the copy's own body
    occurrence back to the body emission's sequence. [None] for the
    body's own emission (it maps to itself), for plumbing copies
    without an occurrence, and for unknown sequences. Lets the
    shared-body collector tell whether a nested anchor already
    settles a transitive record, by lowered identity only. *)
let cbl84_searchref_orig_seq q =
  match
    List.find_opt (fun (_, _, _, qq, _) -> qq = q) !cbl84_search_refs
  with
  | None -> None
  | Some (_, _, _, _, occ) -> (
      match occ with
      | None -> None
      | Some o -> (
          match Hashtbl.find_opt cbl84_search_by_occ o with
          | Some orig when orig <> q -> Some orig
          | _ -> None))

(** Lane 69 r11 (review r10 B1): SEARCH anchor tags. The lowering
    tags the SEARCH statement's own top term node with its searchref
    record sequence; the post-splice walk evaluates exactly the
    tagged records at each node — selection by lowered identity,
    never by anchor-span matching. Distinct COPY expansions of one
    SEARCH line lower distinct nodes, so each anchor evaluates only
    its own occurrence. Carried through spine rebuilds together with
    the binder and occurrence tags (see [cbl84_carry_binder]). *)
let cbl84_search_anchor_tags : (Cps_ast.term * int list) list ref =
  ref []

let cbl84_tag_search_anchor node seq =
  cbl84_search_anchor_tags := (node, [ seq ]) :: !cbl84_search_anchor_tags

let cbl84_search_anchor_tagged node =
  List.concat_map
    (fun (n, qs) -> if n == node then qs else [])
    !cbl84_search_anchor_tags

(** Lane 69 r11 (review r10 B3): a shared function's body-occurrence
    sets, keyed by generated function name. Computed once per built
    chunk by traversing the built body term — every set member is
    physically present in the body, never selected by spelling or
    source containment:
    - [searches]: body SEARCH record sequences with a flag telling
      whether the VARYING occurrence is bound by the body's own
      installation (scope-resolved at traversal time), in which case
      no call-site copy is planted for it;
    - [uses]/[writes]: body unbound-use/write record sequences, for
      call-site argument planting;
    - [result_installs]: per result name, the installation sequences
      dominating the body's return points (all of them when there
      are several, as a set).
    A missing entry (a paragraph lowered with no shared body, or a
    unit-tested call) plants nothing: the walk then has no
    body-occurrence evidence and records gaps instead of refusing. *)
type cbl84_body_occs = {
  searches : (int * bool) list;
  uses : int list;
  writes : int list;
  result_installs : (string * int list) list;
  uses_self_bound : int list;
}

let cbl84_empty_body_occs =
  {
    searches = [];
    uses = [];
    writes = [];
    result_installs = [];
    uses_self_bound = [];
  }

let cbl84_func_body_occs : (string, cbl84_body_occs) Hashtbl.t =
  Hashtbl.create 64

(** Lane 69 r11: SEARCH copy sequences planted at nested shared
    calls. A built outer body physically contains its nested calls'
    linkage; the outer traversal must not reclaim nested copies as
    the outer body's own occurrences. Marked at planting;
    the traversal filters them out (the walk still evaluates each
    copy once, at its own call node). *)
let cbl84_call_owned_search : (int, unit) Hashtbl.t = Hashtbl.create 64

let cbl84_mark_call_owned_search q =
  Hashtbl.replace cbl84_call_owned_search q ()

let cbl84_is_call_owned_search q = Hashtbl.mem cbl84_call_owned_search q

(** Lane 69 r11: the installation sequence allocated for the same
    source occurrence as write-emission sequence [wq] — the
    occurrence-id link between a body write and the installation it
    performs. [None] when either side has no parser occurrence
    (plumbing) or the occurrence recorded no installation. *)
let cbl84_install_of_write_seq wq =
  let occ_of tbl =
    Hashtbl.fold
      (fun occ q acc -> if q = wq then Some occ else acc)
      tbl None
  in
  match occ_of cbl84_write_by_occ with
  | None -> None
  | Some occ -> Hashtbl.find_opt cbl84_install_by_occ occ

let cbl84_record_install ?(occ = None) name def_loc stmt_loc =
  match occ with
  | Some q0 -> (
      match Hashtbl.find_opt cbl84_install_by_occ q0 with
      | Some q -> q
      | None ->
          let q = next_cbl84_seq () in
          Hashtbl.replace cbl84_install_by_occ q0 q;
          cbl84_flow_installs :=
            !cbl84_flow_installs @ [ (name, def_loc, stmt_loc, q) ];
          q)
  | None -> (
      (* Lane 69 r12 (review r11 missing-ID invariant): an occurrence
         without a parser id never borrows a user record — only an
         already-plumbing record is reused. A hit on an unmarked user
         sequence mints a fresh plumbing record instead, so the walk
         gaps instead of refusing for the ID-less occurrence. *)
      match
        List.find_opt
          (fun (n, d, _, _) -> n = name && d = def_loc)
          !cbl84_flow_installs
      with
      | Some (_, _, _, q) when cbl84_is_plumbing_seq q -> q
      | _ ->
          let q = next_cbl84_seq () in
          cbl84_mark_plumbing q;
          cbl84_flow_installs :=
            !cbl84_flow_installs @ [ (name, def_loc, stmt_loc, q) ];
          q)

let cbl84_record_use ?(occ = None) name op_loc stmt_loc =
  match occ with
  | Some q0 -> (
      match Hashtbl.find_opt cbl84_use_by_occ q0 with
      | Some q -> q
      | None ->
          let q = next_cbl84_seq () in
          Hashtbl.replace cbl84_use_by_occ q0 q;
          cbl84_unbound_uses :=
            !cbl84_unbound_uses @ [ (name, op_loc, stmt_loc, q) ];
          q)
  | None -> (
      (* Lane 69 r12 (review r11 missing-ID invariant): see
         [cbl84_record_install] — never borrow an unmarked user
         record. *)
      match
        List.find_opt
          (fun (n, o, _, _) -> n = name && o = op_loc)
          !cbl84_unbound_uses
      with
      | Some (_, _, _, q) when cbl84_is_plumbing_seq q -> q
      | _ ->
          let q = next_cbl84_seq () in
          cbl84_mark_plumbing q;
          cbl84_unbound_uses :=
            !cbl84_unbound_uses @ [ (name, op_loc, stmt_loc, q) ];
          q)

let cbl84_record_write ?(occ = None) name op_loc stmt_loc =
  match occ with
  | Some q0 -> (
      match Hashtbl.find_opt cbl84_write_by_occ q0 with
      | Some q -> q
      | None ->
          let q = next_cbl84_seq () in
          Hashtbl.replace cbl84_write_by_occ q0 q;
          cbl84_unbound_writes :=
            !cbl84_unbound_writes @ [ (name, op_loc, stmt_loc, q) ];
          q)
  | None -> (
      (* Lane 69 r12 (review r11 missing-ID invariant): see
         [cbl84_record_install] — never borrow an unmarked user
         record. *)
      match
        List.find_opt
          (fun (n, o, _, _) -> n = name && o = op_loc)
          !cbl84_unbound_writes
      with
      | Some (_, _, _, q) when cbl84_is_plumbing_seq q -> q
      | _ ->
          let q = next_cbl84_seq () in
          cbl84_mark_plumbing q;
          cbl84_unbound_writes :=
            !cbl84_unbound_writes @ [ (name, op_loc, stmt_loc, q) ];
          q)

(** Lane 69 r9 FIX-1 (lane 69 r10: occurrence-keyed): exact
    occurrence lookup. A re-lowered shared body (parameter shadowing
    binds what stage 1 saw unbound) rebuilds its leaves; the rebuilt
    leaf of the same source occurrence carries the same identity —
    now the parser-assigned occurrence id, never a spelling or span
    comparison. [None] when the occurrence has no record. *)
(* Lane 69 r10 (R9-B3): recover a recorded unbound-write emission
   by occurrence id (see [cbl84_write_by_occ] above). The plain-write
   TLet carries its write record's sequence as an occurrence tag;
   the walk rederives the record from the tag — never by spelling or
   span. *)
let cbl84_find_write_occ occ = Hashtbl.find_opt cbl84_write_by_occ occ

let cbl84_find_use_exact ?(occ = None) name op_loc =
  match occ with
  | Some q0 -> Hashtbl.find_opt cbl84_use_by_occ q0
  | None -> (
      (* Lane 69 r12 (review r11 missing-ID invariant): an ID-less
         lookup never links to an unmarked user record. *)
      match
        List.find_opt
          (fun (n, o, _, _) -> n = name && o = op_loc)
          !cbl84_unbound_uses
      with
      | Some (_, _, _, q) when cbl84_is_plumbing_seq q -> Some q
      | _ -> None)

(** Lane 69 r9, rule 1: exact occurrence identity. Every CBL-84
    record above already carries a globally unique lowering sequence
    number ([cbl84_seq], one counter for all five tables); the
    post-splice walk links final-term nodes to records through these
    registries, never by spelling. Physical node identity ([==]):
    pasted bodies share stage-1 nodes, so every paste of one
    occurrence carries its identity with no copy step; rebuilt spine
    nodes carry their source's identity through [cbl84_carry_*], set
    where the copy is made. *)
let cbl84_binder_tags : (Cps_ast.term * (string * int) list) list ref =
  ref []

let cbl84_occ_tags : (Cps_ast.term * int list) list ref = ref []

let cbl84_tag_binder node pairs =
  cbl84_binder_tags := (node, pairs) :: !cbl84_binder_tags

let cbl84_tag_occ node seq =
  cbl84_occ_tags := (node, [ seq ]) :: !cbl84_occ_tags

(** Lane 69 r13 (review r12 B1): post-loop reaching installations.
    Two keys: loop-exit [TIf] nodes by physical identity (their
    exit arm runs after the loop; rebuilds carry the pairs like
    any other occurrence identity), and loop variables by name
    (fresh per loop, hence stable across the rebuilds and pastes
    that copy nodes). The (name, installation-seq) pairs are what
    the loop body establishes for its mutated accumulators — the
    reaching write per name on the paths the collector deems live
    (literal-decidable IF arms pruned, like the return-point
    collection; nested test-before loops included as an
    approximation). The post-splice walk pushes them past the
    loop, where the straight-line scope no longer sees the body's
    binders. Diagnostic-only side tables: never codegen. *)
let cbl84_loop_exit_installs : (Cps_ast.term * (string * int) list) list ref
    =
  ref []

let cbl84_loop_exit_installs_by_var : (string * (string * int) list) list ref
    =
  ref []

let cbl84_record_loop_exit node pairs =
  if pairs <> [] then
    cbl84_loop_exit_installs := (node, pairs) :: !cbl84_loop_exit_installs

let cbl84_record_loop_exit_var var pairs =
  if pairs <> [] then
    cbl84_loop_exit_installs_by_var :=
      (var, pairs) :: !cbl84_loop_exit_installs_by_var

let cbl84_loop_exit_of node =
  List.concat_map
    (fun (n, ps) -> if n == node then ps else [])
    !cbl84_loop_exit_installs

let cbl84_loop_exit_var_of var =
  List.concat_map
    (fun (n, ps) -> if n = var then ps else [])
    !cbl84_loop_exit_installs_by_var

let cbl84_all_loop_exit_installs () =
  let from pairs = List.map snd (List.concat_map snd pairs) in
  from !cbl84_loop_exit_installs @ from !cbl84_loop_exit_installs_by_var

(** Lane 69 r13 (review r12 B2): VARYING counter introductions.
    Per loop build, the (enclosing paragraph, counter spelling —
    both case-sensitive exact) → introduction installation sequence.
    A loop condition's reference binds to the loop's own counter
    introduction, never outward to the caller: when the deferred
    call-site check cannot settle an occurrence exactly against the
    captured caller scope, but a sibling copy settled exactly (the
    name is provided in its true scope), the occurrence is reported
    against its planter paragraph's counter introduction instead of
    the caller scope's outward binder. Diagnostic-only side table:
    never codegen. *)
let cbl84_loop_counter_intro : ((string * string) * int) list ref = ref []

let cbl84_record_loop_counter_intro para name q =
  cbl84_loop_counter_intro :=
    ((para, name), q) :: !cbl84_loop_counter_intro

let cbl84_loop_counter_intro_of para name =
  match
    List.find_opt (fun ((p, n), _) -> p = para && n = name)
      !cbl84_loop_counter_intro
  with
  | None -> None
  | Some (_, q) -> Some q

let cbl84_is_loop_counter_intro q =
  List.exists (fun (_, qq) -> qq = q) !cbl84_loop_counter_intro

(** Lane 69 r17 (review r15 B3): procedure-wide VARYING counter
    census. [cbl84_census_loops] holds every (counter, introducing
    paragraph); [cbl84_census_performs] every direct (paragraph,
    target) PERFORM edge; [cbl84_census_body_targets] every (counter,
    loop paragraph, direct target) performed inside that loop's body;
    [cbl84_census_para_order] the walk (source) paragraph order for
    THRU-range expansion. Populated by the census pass only; read by
    the checking pass. Cleared at the start of every pre-pass. *)
let cbl84_census_loops : (string * string) list ref = ref []

let cbl84_census_performs : (string * string) list ref = ref []

let cbl84_census_body_targets : (string * string * string) list ref = ref []

let cbl84_census_para_order : string list ref = ref []

(** Lane 69 r17 (review r15 B3): walk position. The paragraph (or
    entry point) whose sentences the pre-pass currently walks, the
    conditional depth inside it (IF/EVALUATE arms and loop bodies
    count; straight-line statements do not), the VARYING loop frames
    enclosing the current statement, and the PERFORM targets walked
    so far in this paragraph with their site conditionality. The
    checking pass reads these; both passes maintain them. Defined
    ahead of [cbl84_prepass_begin], which resets them. *)
let cbl84_walk_para : string option ref = ref None

let cbl84_walk_cond : int ref = ref 0

let cbl84_walk_loops : (string * string) list ref = ref []

let cbl84_walk_performed : (string * bool) list ref = ref []

(** Lane 69 r17 (review r15 B3): VARYING counter spellings seen so
    far by the CBL-77 reference pre-pass, in walk order within the
    checking pass (the census pass clears it before checking starts,
    so the checking walk rebuilds it in walk order; the lowering
    phase consults the rebuilt full set plus its own introduction
    table). Cleared at the start of every pre-pass. *)
let cbl84_prepass_varying : string list ref = ref []

let cbl84_record_prepass_varying name =
  cbl84_prepass_varying := name :: !cbl84_prepass_varying

let cbl84_prepass_varying_mem name = List.mem name !cbl84_prepass_varying

let cbl84_in_prepass : bool ref = ref false

let cbl84_prepass_begin () =
  cbl84_prepass_varying := [];
  cbl84_census_loops := [];
  cbl84_census_performs := [];
  cbl84_census_body_targets := [];
  cbl84_census_para_order := [];
  cbl84_walk_para := None;
  cbl84_walk_cond := 0;
  cbl84_walk_loops := [];
  cbl84_walk_performed := [];
  cbl84_in_prepass := true

let cbl84_prepass_end () = cbl84_in_prepass := false

let cbl84_in_prepass_phase () = !cbl84_in_prepass

(** Lane 69 r17 (review r15 B3): census gate for the CBL-77 reference
    pre-pass. The walk runs twice: a census pass that only records
    VARYING counter introductions (every reference check below is a
    no-op), then the checking pass. A use in a paragraph performed
    from a loop textually below it (or anywhere the flow carries the
    counter) must not refuse before the lowering's own post-splice
    scope check decides reachability against the term the lowering
    actually produced. Set only around the census walk inside
    [check_cbl77_program]; never during lowering. *)
let cbl84_census_only : bool ref = ref false

let cbl84_census_begin () = cbl84_census_only := true

let cbl84_census_end () = cbl84_census_only := false

let cbl84_in_census () = !cbl84_census_only

let cbl84_census_note_para_order names =
  if !cbl84_census_only then cbl84_census_para_order := names else ()

let cbl84_census_para_order_of from_para to_para =
  let order = !cbl84_census_para_order in
  let rec drop_until = function
    | [] -> []
    | p :: rest -> if p = from_para then p :: rest else drop_until rest
  in
  let rec take_until acc = function
    | [] -> List.rev acc
    | p :: rest ->
        if p = to_para then List.rev (p :: acc) else take_until (p :: acc) rest
  in
  match take_until [] (drop_until order) with
  | [] -> [ from_para; to_para ]
  | art -> art

let cbl84_prepass_clear_names () = cbl84_prepass_varying := []

let cbl84_walk_set_para name =
  cbl84_walk_para := Some name;
  cbl84_walk_performed := []

let cbl84_walk_cond_enter () = incr cbl84_walk_cond

let cbl84_walk_cond_exit () = decr cbl84_walk_cond

let cbl84_walk_push_loop counter =
  match !cbl84_walk_para with
  | None -> ()
  | Some para -> cbl84_walk_loops := (counter, para) :: !cbl84_walk_loops

let cbl84_walk_pop_loop () =
  match !cbl84_walk_loops with _ :: rest -> cbl84_walk_loops := rest | [] -> ()

let cbl84_census_note_loop counter =
  if !cbl84_census_only then (
    match !cbl84_walk_para with
    | None -> ()
    | Some para ->
        if not (List.mem (counter, para) !cbl84_census_loops) then
          cbl84_census_loops := (counter, para) :: !cbl84_census_loops)
  else ()

let cbl84_census_note_perform target =
  if !cbl84_census_only then (
    match !cbl84_walk_para with
    | None -> ()
    | Some para ->
        if not (List.mem (para, target) !cbl84_census_performs) then
          cbl84_census_performs := (para, target) :: !cbl84_census_performs;
        List.iter
          (fun (lc, lp) ->
            if not (List.mem (lc, lp, target) !cbl84_census_body_targets) then
              cbl84_census_body_targets :=
                (lc, lp, target) :: !cbl84_census_body_targets)
          !cbl84_walk_loops)
  else ()

let cbl84_walk_note_performed target =
  let cond = !cbl84_walk_cond > 0 in
  cbl84_walk_performed := (target, cond) :: !cbl84_walk_performed

(** Lane 69 r17 (review r15 B3): may the flow carry an exact-spelled
    VARYING counter [name] to the current use? True when the use sits
    after a straight-line PERFORM of the counter's paragraph in the
    same paragraph (the callee ran; the counter persists past its
    loop), or when the use's paragraph is performed from inside the
    counter's loop body (transitively — the use executes under the
    loop). Same-paragraph order stays with the walk-order set; this
    covers only the cross-paragraph flow. Anything else refuses in the
    pre-pass with today's diagnostic; the lowering and its post-splice
    check keep deciding the exempted uses. *)
let cbl84_census_may_carry name =
  match !cbl84_walk_para with
  | None -> false
  | Some q -> (
      let loop_paras =
        List.filter_map
          (fun (c, p) -> if c = name then Some p else None)
          !cbl84_census_loops
      in
      match loop_paras with
      | [] -> false
      | _ ->
          let straight =
            List.filter_map
              (fun (t, cond) -> if not cond then Some t else None)
              !cbl84_walk_performed
          in
          if List.exists (fun p -> List.mem p straight) loop_paras then true
          else
            let rec reach seen = function
              | [] -> seen
              | t :: rest ->
                  if List.mem t seen then reach seen rest
                  else
                    let next =
                      List.filter_map
                        (fun (p, u) -> if p = t then Some u else None)
                        !cbl84_census_performs
                    in
                    reach (t :: seen) (rest @ next)
            in
            let body_roots =
              List.filter_map
                (fun (c, lp, t) ->
                  if c = name && List.mem lp loop_paras then Some t else None)
                !cbl84_census_body_targets
            in
            let under = reach [] body_roots in
            List.mem q under && not (List.mem q loop_paras))

let cbl84_any_counter_intro_mem name =
  List.exists (fun ((_, n), _) -> n = name) !cbl84_loop_counter_intro

(** Lane 69 r20 (controller decision, rule 2): the r18 out-of-flow
    exact-counter lookup is gone with the refusal it fed — exact
    spellings never become candidates. Removed with its call site;
    the paragraph-keyed [cbl84_loop_counter_intro_of] (deferred
    call-site redirect) and [cbl84_any_counter_intro_mem] (the r18
    (a) case-only-WS exemption) stay. *)

(** Lane 69 r17 (review r15 B1): accumulator names per loop, for
    every loop kind. The UNTIL/VARYING builders record the body's exit
    installs at build time but cannot know the reaching pre-loop
    installation (pasted callees splice in later, and the pre-loop
    state belongs to the caller); the walks refresh the TIMES entries
    from the lowered term (see [cbl84_refresh_times_loop]). Recording
    the accumulator list lets the refresh carry the reaching pre-loop
    installation for every name a dead-only body never establishes
    live — a dead body changes nothing, so the pre-loop install is
    the reaching one on every path, for every trip count (a literal-0
    loop already behaves this way; a runtime/guaranteed loop with a
    dead-only body is no different for such names). *)
let cbl84_loop_accumulators : (string * string list) list ref = ref []

let cbl84_record_loop_accumulators loop_var accs =
  cbl84_loop_accumulators := (loop_var, accs) :: !cbl84_loop_accumulators

let cbl84_loop_accumulators_of loop_var =
  match
    List.find_opt
      (fun (v, _) -> v = loop_var)
      !cbl84_loop_accumulators
  with
  | None -> None
  | Some (_, accs) -> Some accs

let cbl84_dead_binder_installs : int list ref = ref []

let cbl84_record_dead_binder q =
  if not (List.mem q !cbl84_dead_binder_installs) then
    cbl84_dead_binder_installs := q :: !cbl84_dead_binder_installs

let cbl84_binder_is_dead q = List.mem q !cbl84_dead_binder_installs

let cbl84_dead_arm_nodes : (Cps_ast.term * bool) list ref = ref []

let cbl84_record_dead_arm node then_dead =
  cbl84_dead_arm_nodes := (node, then_dead) :: !cbl84_dead_arm_nodes

let cbl84_dead_arm_of node =
  List.find_opt (fun (n, _) -> n == node) !cbl84_dead_arm_nodes
  |> Option.map snd

let cbl84_binder_tagged node =
  List.concat_map
    (fun (n, ps) -> if n == node then ps else [])
    !cbl84_binder_tags

let cbl84_occ_tagged node =
  List.concat_map
    (fun (n, qs) -> if n == node then qs else [])
    !cbl84_occ_tags

(* Lane 69 r10 (R9-B3): a rebuild carries the whole occurrence
   identity — binder stamps and occurrence tags together. Rebuilt
   nodes denote the same source occurrence as their source; dropping
   either half hides installations (unlocated gaps) or write
   emissions (silent case-only writes). Lane 69 r11: SEARCH anchor
   tags ride along — an anchor is occurrence identity too, and the
   rebuilt node evaluates the same search record as its source. *)
let cbl84_carry_binder ~from ~to_ =
  if from == to_ then ()
  else (
    (match cbl84_binder_tagged from with
    | [] -> ()
    | ps -> cbl84_binder_tags := (to_, ps) :: !cbl84_binder_tags);
    (match cbl84_occ_tagged from with
    | [] -> ()
    | qs -> cbl84_occ_tags := (to_, qs) :: !cbl84_occ_tags);
    (match cbl84_search_anchor_tagged from with
    | [] -> ()
    | qs ->
        cbl84_search_anchor_tags := (to_, qs) :: !cbl84_search_anchor_tags);
    (* Lane 69 r13: post-loop reaching installations ride rebuilds
       like any other occurrence identity. *)
    match cbl84_loop_exit_of from with
    | [] -> ()
    | ps -> cbl84_loop_exit_installs := (to_, ps) :: !cbl84_loop_exit_installs)

let cbl84_carry_occ ~from ~to_ =
  if from == to_ then ()
  else
    match cbl84_occ_tagged from with
    | [] -> ()
    | qs -> cbl84_occ_tags := (to_, qs) :: !cbl84_occ_tags

(** Case-insensitive name equality (lane 69 exact-spelling rule). *)
let cbl84_same_ident a b = String.uppercase_ascii a = String.uppercase_ascii b

(** Lane 69 r20 (controller decision, rule 1): MAP-OF key/value
    binder introductions, by exact binder spelling — the most
    recently recorded wins (deterministic: lowering visits loops in
    order). The MAP loop builder drops its binders at END-PERFORM,
    so a post-loop read never denotes them in the walk scope; the
    flow check consults this table for the case-only refusal naming
    the binder token. Carries the binder definition span for the
    "did you mean" rendering. Diagnostic-only side table: never
    codegen. *)
let cbl84_map_binder_intros : (string * (int * Cabol_common.Ast.loc)) list
    ref =
  ref []

let cbl84_record_map_binder_intro name q def =
  cbl84_map_binder_intros := (name, (q, def)) :: !cbl84_map_binder_intros

let cbl84_map_binder_intro_seq name =
  match
    List.find_opt
      (fun (n, _) -> cbl84_same_ident n name)
      !cbl84_map_binder_intros
  with
  | None -> None
  | Some (b, (q, def)) -> Some (b, q, def)

(** Lane 69 r21 (review r20 B3): the lowering-order-first recorded
    operand span of a source-level read of [name] — the read's own
    span ([cbl84_unbound_spans]: the operand token when the parser
    recorded one, else the enclosing statement's span, else a dummy).
    Reads come first, then SEARCH VARYING references (their operand
    span is the VARYING operand), then writes. Names are matched
    exactly: the lowering emits unbound reads under the source
    spelling ([Transform_context.lookup_var] falls back to it), so a
    free variable spelled differently is a different name. Records
    whose sequence the lowering marked plumbing (a desugared or
    synthesized occurrence with no parser id) never count: an
    internal (compiler-generated) free variable has no source-level
    read. Empty-filename spans (dummies) are dropped. [None] when no
    such record exists — the validator and the backend keep the
    historical behavior for that name. *)
let cbl84_has_record_span name (l : Cabol_common.Ast.loc) =
  let non_plumbing q = not (cbl84_is_plumbing_seq q) in
  let in_uses tbl =
    List.exists (fun (n, l', _, q) -> n = name && non_plumbing q && l' = l) tbl
  in
  in_uses !cbl84_unbound_uses
  || List.exists
       (fun (n, l', _, q, _) -> n = name && non_plumbing q && l' = l)
       !cbl84_search_refs
  || in_uses !cbl84_unbound_writes

let cbl84_recorded_read_span name =
  let non_plumbing q = not (cbl84_is_plumbing_seq q) in
  let span_of (l : Cabol_common.Ast.loc) =
    if String.equal l.filename "" then None else Some l
  in
  let find_uses tbl =
    List.find_map
      (fun (n, l, _, q) -> if n = name && non_plumbing q then span_of l else None)
      tbl
  in
  match find_uses !cbl84_unbound_uses with
  | Some _ as s -> s
  | None -> (
      match
        List.find_map
          (fun (n, l, _, q, _) ->
            if n = name && non_plumbing q then span_of l else None)
          !cbl84_search_refs
      with
      | Some _ as s -> s
      | None -> find_uses !cbl84_unbound_writes)

(** Lane 69 r13 (review r12 B1): definite-path provenance.
    A lowered IF test that decides from literals names the taken arm
    on every path. The literal environment tracks let/continuation-
    bound integer and boolean literals down the straight-line spine
    ([TLet] extends, shadowing lambda and continuation parameters
    kill — call-by-value binds the argument, never the outer
    literal). Only [PEq]/[PLt]/[PLte] over integer literals (and
    boolean literals) decide; anything else keeps both arms live
    (today's union). Never codegen: only side-table recording. *)
type cbl84_lit = LInt of int | LBool of bool

let cbl84_kill_lits names lits =
  List.filter
    (fun (n, _) -> not (List.exists (fun u -> cbl84_same_ident u n) names))
    lits

let rec cbl84_eval_lit lits node =
  let rec strip node =
    match node with TLocated (_, t) -> strip t | _ -> node
  in
  match strip node with
  | TValue (VInt n) -> Some (LInt n)
  | TValue (VBool b) -> Some (LBool b)
  | TVar v -> (
      match List.find_opt (fun (n, _) -> cbl84_same_ident n v) lits with
      | Some (_, v) -> Some v
      | None -> None)
  | TLet (x, e, rest) -> (
      let lits' =
        match cbl84_eval_lit lits e with
        | Some v -> (x, v) :: cbl84_kill_lits [ x ] lits
        | None -> cbl84_kill_lits [ x ] lits
      in
      cbl84_eval_lit lits' rest)
  | TLetCont (_, [ p ], body, arg) -> (
      match cbl84_eval_lit lits arg with
      | Some v -> cbl84_eval_lit ((p, v) :: cbl84_kill_lits [ p ] lits) body
      | None -> None)
  | TLetCont _ -> None
  | TPrimApp (PEq, [ a; b ], _) -> (
      match (cbl84_eval_lit lits a, cbl84_eval_lit lits b) with
      | Some (LInt x), Some (LInt y) -> Some (LBool (x = y))
      | _ -> None)
  | TPrimApp ((PLt | PLte as op), [ a; b ], _) -> (
      match (cbl84_eval_lit lits a, cbl84_eval_lit lits b) with
      | Some (LInt x), Some (LInt y) ->
          Some (LBool (if op = PLt then x < y else x <= y))
      | _ -> None)
  | _ -> None

(** Lane 69 r13 (review r12 B1): the installations a loop body
    establishes for its mutated accumulators — the reaching write
    per name on the paths deemed live (literal-decidable IF arms
    pruned exactly like the return-point collection; nested
    test-before loops included as an approximation, documented).
    Reads plain-write [TLet] tags and sharing-rebinder lambda
    parameter tags for [names]. Diagnostic-only.
    Lane 69 r15 (review r14 B1b): [resolve_call], when given, also
    notes the shared-callee installations a live call in the body
    establishes (largest-wins per name, matching the verdict's
    textually-last tie-break) — a loop over a call establishes the
    callee's writes. Callers pass [None] unless they need the
    call-aware reading; [None] is exactly the r13 behaviour. *)

(** Lane 69 r18 (review r17 B1): the exit-continuation arm of a TIMES
    loop kernel, by shape. A TIMES loop application value is a
    fix-combinator application over lambdas for the self binder, the
    counter and the accumulators, wrapping the loop-exit [TIf]
    (possibly under cycle/exit join [TLetCont]s): [TIf (until_cond,
    until_exit, body)] with [until_exit] the post-loop continuation.
    On the pasted route the continuation holds later pastes and later
    statements; the walk-time kernel re-scan (see
    [cbl84_refresh_times_loop]) must not mistake a later write for a
    loop-established install (the recorded post-state would shadow
    the true reaching install and the later write would settle
    silently against itself). Build-time node identity cannot name
    the arm (the splice threads the paste-site continuation in after
    the build), so derive it here from the term as lowered: descend
    the fix spine and the join arguments to the first [TIf] and take
    its true arm. Anything else (builder-scanned pure bodies,
    degenerate kernels) yields [None] and the scan keeps today's
    behaviour. Textually-nested loops live in the outer false arm,
    so an outer scan descends through them normally (their bodies
    run in the outer body); each loop's own re-scan derives its own
    arm independently. Diagnostic-only. *)
let cbl84_times_exit_arm kernel =
  let rec strip node =
    match node with TLocated (_, t) -> strip t | _ -> node
  in
  let as_fix_app node =
    match strip node with
    | TApp (f, [ k ]) -> (
        match strip f with
        | TValue (VBuiltin "fix") -> Some k
        | _ -> None)
    | _ -> None
  in
  let as_lambda_body node =
    match strip node with
    | TApp (f, [ p; body ]) -> (
        match strip f with
        | TValue (VBuiltin "lambda") -> (
            match strip p with TVar _ -> Some body | _ -> None)
        | _ -> None)
    | _ -> None
  in
  let rec spine node =
    match as_lambda_body node with Some b -> spine b | None -> node
  in
  let rec joins node =
    match strip node with TLetCont (_, _, _, arg) -> joins arg | _ -> node
  in
  match as_fix_app kernel with
  | None -> None
  | Some k -> (
      match strip (joins (spine k)) with
      | TIf (_, exitarm, _) -> Some (strip exitarm)
      | _ -> None)

let cbl84_body_exit_installs ?resolve_call names body_term =
  let rec strip node =
    match node with TLocated (_, t) -> strip t | _ -> node
  in
  let found : (string * int) list ref = ref [] in
  let add_pairs pairs =
    List.iter
      (fun ((n, _) as p) ->
        if List.exists (fun u -> cbl84_same_ident u n) names then
          found :=
            p
            :: List.filter
                 (fun (n', _) -> not (cbl84_same_ident n n'))
                 !found
        else ())
      pairs
  in
  (* Lane 69 r18 (review r17 B1): the loop's exit-continuation
     arm contributes nothing — neither its direct writes nor its
     calls establish the loop. Derived once per scan from the kernel
     shape (see [cbl84_times_exit_arm]); [None] on any other shape
     keeps today's behaviour. *)
  let arm_root = cbl84_times_exit_arm body_term in
  let rec go lits live node =
    let s = strip node in
    let pruned =
      match arm_root with Some r -> r == s | None -> false
    in
    (match s with
    | _ when pruned -> ()
    | TLet _ ->
        if live then add_pairs (cbl84_binder_tagged s) else ()
    | TApp (TValue (VBuiltin "lambda"), args) -> (
        match List.rev args with
        | _ :: rev_params ->
            if live then
              List.iter
                (fun param -> add_pairs (cbl84_binder_tagged param))
                rev_params
            else ()
        | [] -> ())
    | _ -> ());
    (match resolve_call with
    | None -> ()
    | Some resolve ->
        if live && not pruned then (
          match strip s with
          | TApp (f, _) -> (
              match strip f with
              | TVar g -> (
                  match resolve g with
                  | None -> ()
                  | Some pairs -> add_pairs pairs)
              | _ -> ())
          | _ -> ())
        else ());
    match s with
    | _ when pruned -> ()
    | TLet (x, e, rest) ->
        go lits live e;
        let lits' =
          match cbl84_eval_lit lits e with
          | Some v -> (x, v) :: cbl84_kill_lits [ x ] lits
          | None -> cbl84_kill_lits [ x ] lits
        in
        go lits' live rest
    | TLetCont (_, params, cont_body, arg) ->
        let lits' =
          match params with
          | [ p ] -> (
              match cbl84_eval_lit lits arg with
              | Some v -> (p, v) :: cbl84_kill_lits [ p ] lits
              | None -> cbl84_kill_lits [ p ] lits)
          | _ -> cbl84_kill_lits params lits
        in
        go lits' live cont_body;
        go lits live arg
    | TApp (TValue (VBuiltin "lambda"), args) -> (
        match List.rev args with
        | b :: rev_params ->
            let lits' =
              cbl84_kill_lits
                (List.filter_map
                   (function TVar p -> Some p | _ -> None)
                   rev_params)
                lits
            in
            go lits' live b;
            List.iter
              (function TVar _ -> () | a -> go lits live a)
              rev_params
        | [] -> ())
    | TApp (f, args) ->
        go lits live f;
        List.iter (go lits live) args
    | TContApp (_, args) -> List.iter (go lits live) args
    | TPrimApp (_, args, _) -> List.iter (go lits live) args
    | TIf (c, t, e) ->
        go lits live c;
        (match cbl84_eval_lit lits c with
        | Some (LBool true) ->
            go lits live t;
            go lits false e
        | Some (LBool false) ->
            go lits false t;
            go lits live e
        | _ ->
            go lits live t;
            go lits live e)
    | TSelect (e, _) -> go lits live e
    | THalt t -> go lits live t
    | TVar _ | TValue _ | TError _ -> ()
    | TConstr (_, fields) -> List.iter (go lits live) fields
    | TCase (s, branches) ->
        go lits live s;
        List.iter (go lits live) branches
    | TLocated _ -> ()
  in
  go [] true body_term;
  (* Most recent binding first; the walk pushes them so the last
     recorded (textually last) write ends innermost. *)
  List.rev !found

(** Lane 69 r15 (review r14 B1b): what a live call in a loop body
    establishes — the callee's stored result installations,
    largest-wins per name. The callee is built before its callers on
    the shared route, and the post-splice walk runs after every
    lowering, so the stored sets are complete wherever the refresh
    below runs. Diagnostic-only. *)
let cbl84_shared_call_installs fname =
  match Hashtbl.find_opt cbl84_func_body_occs fname with
  | None -> None
  | Some occs ->
      let pairs =
        List.filter_map
          (fun (n, qs) ->
            match List.rev (List.sort compare qs) with
            | [] -> None
            | q :: _ -> Some (n, q))
          occs.result_installs
      in
      if pairs = [] then None else Some pairs

(** Lane 69 r15 (review r14 B1b): TIMES-loop reaching-installation
    classes. A literal count of at least 1 runs the body (like WITH
    TEST AFTER); a literal count below 1 never runs it, so the
    pre-loop state survives; a runtime count may or may not run it,
    so the body is the deterministic choice (like a test-before
    loop). Recorded by the TIMES builder for every loop, keyed by
    the loop variable (fresh per loop, stable across pastes). *)
type cbl84_times_class = TimesLitGe1 | TimesLitLt1 | TimesRuntime

let cbl84_times_loops : (string * (string list * cbl84_times_class)) list ref
    =
  ref []

let cbl84_record_times_loop loop_var accs cls =
  cbl84_times_loops := (loop_var, (accs, cls)) :: !cbl84_times_loops

let cbl84_times_loop_of loop_var =
  match List.find_opt (fun (v, _) -> v = loop_var) !cbl84_times_loops with
  | None -> None
  | Some (_, info) -> Some info

(** Lane 69 r15 (review r14 B1b) and r17 (review r15 B1): the
    reach-only post-state fallback. A loop's builder scans the body
    before pasted paragraphs are spliced in; names the loop never
    establishes live (a body writing them only in literal-dead arms,
    or never) keep the reaching pre-loop installation — a dead body
    changes nothing, so the pre-loop install reaches on every path,
    for every loop kind (TIMES, UNTIL, VARYING) and trip count. Only
    names missing from every recorded pair fall back to [reach] (the
    walk's current-state lookup ([last_write] in the collector, the
    lexical scope in the post-splice walk) at the loop), so live
    writes and literal-0 loops keep today's answers. Later visits
    overwrite, as in execution. *)
let cbl84_refresh_loop_reach reach loop_var =
  let accs =
    match cbl84_times_loop_of loop_var with
    | Some (accs, _) -> Some accs
    | None -> cbl84_loop_accumulators_of loop_var
  in
  match accs with
  | None -> ()
  | Some accs ->
      let recorded = cbl84_loop_exit_var_of loop_var in
      let missing =
        List.filter_map
          (fun n ->
            if
              List.exists
                (fun (n', _) -> cbl84_same_ident n' n)
                recorded
            then None
            else
              match reach n with Some q -> Some (n, q) | None -> None)
          accs
      in
      cbl84_record_loop_exit_var loop_var missing

(** Lane 69 r17 (review r15 B2): eager loop post-state for a
    continuation join entered before its loop. The walks visit a
    [TLetCont] join's body before its argument, so when the argument
    is a loop application the body's return point resolves before the
    loop's own refresh runs — and a builder that recorded nothing (a
    write dropped as unreachable after a live EXIT) leaves an
    untagged real binder dominating the scope. Refreshing the
    reach-only fallback here (a pure table update: the kernel rescan
    still runs lazily) establishes the post-state before the body is
    visited. Idempotent: names the lazy refresh settles are never
    missing, and the lazy records prepend after these. *)
let cbl84_eager_refresh_loop reach arg =
  let rec strip node =
    match node with TLocated (_, t) -> strip t | _ -> node
  in
  match strip arg with
  | TLet (lv, _, rest) -> (
      match strip rest with
      | TApp (f, _) -> (
          match strip f with
          | TVar lv' when lv' = lv -> cbl84_refresh_loop_reach reach lv
          | _ -> ())
      | _ -> ())
  | _ -> ()

(** Refresh a TIMES loop's recorded post-state from the term as
    lowered (lane 69 r15, review r14 B1b): the walks run after every
    lowering, so re-scan the loop kernel here — a guaranteed (or
    runtime) body contributes its direct writes and its live calls'
    installs; then the reach-only fallback above settles the names
    the body never establishes live.
    Lane 69 r18 (review r17 B1): the scan prunes the kernel's
    exit-continuation arm by shape (see [cbl84_times_exit_arm]) — the
    kernel embeds the post-loop continuation, whose writes and calls
    never establish the loop. *)
let cbl84_refresh_times_loop reach kernel loop_var =
  (match cbl84_times_loop_of loop_var with
  | None -> ()
  | Some (accs, cls) ->
      let pairs =
        match cls with
        | TimesLitLt1 ->
            List.filter_map
              (fun n ->
                match reach n with Some q -> Some (n, q) | None -> None)
              accs
        | TimesLitGe1 | TimesRuntime ->
            cbl84_body_exit_installs
              ~resolve_call:cbl84_shared_call_installs accs kernel
      in
      cbl84_record_loop_exit_var loop_var pairs);
  (* Lane 69 r17 (review r15 B1): the TIMES recompute above settles
     the established names first (a runtime/guaranteed body wins for
     names it writes live); the UNTIL/VARYING builders' pairs stand
     as recorded. *)
  cbl84_refresh_loop_reach reach loop_var

(** Lane 69 r13 (review r12 B1): post-loop reaching installations.
    The lowering records, per loop, the (name, installation-seq)
    pairs its body establishes for its mutated accumulators. The
    straight-line scope past the loop no longer sees the body's
    binders, so the scope for the code that runs after the loop
    pushes the recorded pairs (the deterministic reaching-installation
    rule). A pushed installation shadows what the loop overwrote: it
    goes innermost, and outer entries of the same case-insensitive
    name are dropped (on the definite path the loop's established
    value is what reaches — never a write the loop overwrote; on a
    zero-trip path the pushed value is still the deterministic
    textually-last choice). The value's own result binder ([keep],
    which executes after the value's loops) stays newest on top.
    Binders established later (in the rest itself) prepend later and
    win as usual. Diagnostic-only: never codegen. Shared by the
    post-splice walk and the body-occurrence collector so both
    evaluate every scope identically. *)
let cbl84_push_installs ?keep scope pairs =
  let pushed_names = List.map fst pairs in
  let sc =
    List.filter
      (fun (n, _, _) ->
        not
          (List.exists
             (fun pn -> cbl84_same_ident pn n)
             pushed_names))
      scope
  in
  let pushed = List.map (fun (n, q) -> (n, Some q, true)) pairs in
  match keep with None -> pushed @ sc | Some k -> k :: pushed @ sc

(** Tail-spine post-state: the loop exits dominating the code after
    [node]. A [TLet] whose rest invokes its own bound loop variable
    establishes the loop's body-established pairs; other [TLet]s
    contribute their rest's tail (the value runs first but its inner
    loops do not dominate the rest). [TLetCont] arguments run before
    their body. Anything else contributes nothing — conservative:
    today's scope. *)
let rec cbl84_tail_loop_exits node =
  let rec strip node =
    match node with TLocated (_, t) -> strip t | _ -> node
  in
  let s = strip node in
  let hit pairs = pairs in
  match s with
  | TLet (lv, _, rest) -> (
      match strip rest with
      | TApp (f, _) -> (
          match strip f with
          | TVar lv' when lv' = lv -> (
              match cbl84_loop_exit_var_of lv with
              | [] -> cbl84_tail_loop_exits rest
              | pairs -> hit pairs)
          | _ -> cbl84_tail_loop_exits rest)
      | _ -> cbl84_tail_loop_exits rest)
  | TLetCont (_, _, body, arg) ->
      cbl84_tail_loop_exits arg @ cbl84_tail_loop_exits body
  | TApp (f, _) -> (
      match strip f with
      | TVar lv -> (
          match cbl84_loop_exit_var_of lv with
          | [] -> []
          | pairs -> hit pairs)
      | _ -> [])
  | TIf _ -> (
      match cbl84_loop_exit_of s with
      | [] -> []
      | pairs -> hit pairs)
  | _ -> []

(** Lane 69 r9, rule 2: coverage gaps. An occurrence whose identity
    is missing (an untagged binder dominating a case-only use, an
    occurrence with no record, a rebuilt node no carry reached) never
    refuses; the walk records it here — (kind, occurrence span,
    detail) — for the report. Cleared per compilation with the other
    tables. *)
let cbl84_coverage_gaps : (string * Cabol_common.Ast.loc * string) list ref =
  ref []

let cbl84_record_gap kind at detail =
  if not (List.exists (fun (k, l, d) -> k = kind && l = at && d = detail)
            !cbl84_coverage_gaps)
  then cbl84_coverage_gaps := !cbl84_coverage_gaps @ [ (kind, at, detail) ]

let cbl84_tables_clear () =
  Hashtbl.reset cbl84_install_by_occ;
  Hashtbl.reset cbl84_use_by_occ;
  Hashtbl.reset cbl84_write_by_occ;
  Hashtbl.reset cbl84_search_by_occ;
  Hashtbl.reset cbl84_plumbing_seqs;
  Hashtbl.reset cbl84_func_body_occs;
  Hashtbl.reset cbl84_call_owned_search;
  cbl84_seq := 0;
  cbl84_flow_installs := [];
  cbl84_unbound_uses := [];
  cbl84_unbound_writes := [];
  cbl84_callarg_uses := [];
  cbl84_search_refs := [];
  cbl84_binder_tags := [];
  cbl84_occ_tags := [];
  cbl84_search_anchor_tags := [];
  cbl84_loop_exit_installs := [];
  cbl84_loop_exit_installs_by_var := [];
  cbl84_times_loops := [];
  cbl84_loop_accumulators := [];
  cbl84_loop_counter_intro := [];
  cbl84_map_binder_intros := [];
  (* Lane 69 r17 (review r15 B3): the VARYING counter census set
     survives this clear — the pre-pass (which always runs before
     lowering in the same compilation, repopulating the set from its
     own begin) owns it, and the lowering-time visibility check
     consults it. Only the per-compile reset above wipes it. *)
  cbl84_in_prepass := false;
  cbl84_census_only := false;
  cbl84_dead_binder_installs := [];
  cbl84_dead_arm_nodes := [];
  cbl84_coverage_gaps := []

(** Lane 69 r21 (review r20 B3): the backend entry reset keeps the
    lowering's CBL-84 records. The validator and the backend
    diagnostic gate read the recorded read spans after lowering, so
    the per-call name-supply reset must not wipe them — the lowering
    entry ([Transform.transform_procedure]) clears them per
    compilation instead. *)
let reset_var_counter_preserving_cbl84 () =
  var_counter := 0;
  Hashtbl.clear fresh_var_locs;
  Hashtbl.clear data_bound_names;
  Hashtbl.clear loop_machinery_names;
  current_stmt_loc := None;
  current_stmt_node := None;
  lane38_pending := []

let reset_var_counter () =
  reset_var_counter_preserving_cbl84 ();
  cbl84_tables_clear ()

(** Lane-42 R9 G2: snapshot/restore the CPS fresh-name counter only
    (not the side tables). The direct CLI routes ([run], [blueprint])
    share one CPS transform between the gate's two variants, so the
    second variant would otherwise start from the first variant's
    counter value and mint differently-numbered names. Restoring the
    entry value before each variant makes the kept variant's text
    equal a standalone compile of that variant. The side tables need
    no restore here: [fresh_var_locs] is write-only on this path
    (read at transform time, before the gate, and on the backend
    source-map path, which these routes do not emit), and
    [data_bound_names]/[current_stmt_loc]/[lane38_pending] are
    transform-time state the variants only read. *)
let var_counter_value () = !var_counter

let restore_var_counter v = var_counter := v

(** Spelling of the fresh temporaries the TxInfo legacy decode allocates
    ([unpack_constr_fields] / [extract_txinfo_field] in
    {!Transform_v3_helpers}). While true (the default) they keep the
    historical ["pair" / "txfields"] spellings, so every existing caller
    — including Karda — emits byte-identical output. CABOL's transform
    entry sets it to false for the compilation, minting instead the
    reserved underscore spelling no accepted source identifier can have
    (lexer identifiers start with a letter), so a generated binder can
    neither capture a source variable nor be captured by one. Scoped like
    [current_stmt_loc]: the entry sets it and restores it afterwards. *)
let decode_temporaries_legacy_names = ref true

(** Run [body ()] with [current_stmt_loc] temporarily set to [loc].
    Used by [transform_stmt] to mark the statement context for all
    fresh names produced inside its sub-transforms. *)
let with_stmt_loc loc body =
  let saved = !current_stmt_loc in
  current_stmt_loc := Some loc;
  let result =
    try body ()
    with e -> current_stmt_loc := saved; raise e
  in
  current_stmt_loc := saved;
  result

(** Run [body ()] with [current_stmt_loc] set to the statement's
    location and [current_stmt_node] set to the statement node itself.
    Used by [transform_stmt] and by the direct PERFORM lowering paths
    in [Transform.transform_stmts_with_tail], which bypass
    [transform_stmt] (they thread the rest of the statement list, so
    they cannot go through it) but lower checks — the CBL-57 VARYING
    counter refusal — that need the innermost statement's location
    (and node) exactly as [transform_stmt] would have set them. *)
let with_stmt_node stmt body =
  let saved_loc = !current_stmt_loc in
  let saved_node = !current_stmt_node in
  current_stmt_loc := Some stmt.Cabol_common.Ast.loc;
  current_stmt_node := Some stmt;
  let result =
    try body ()
    with e ->
      current_stmt_loc := saved_loc;
      current_stmt_node := saved_node;
      raise e
  in
  current_stmt_loc := saved_loc;
  current_stmt_node := saved_node;
  result

let fresh_cont prefix = fresh_var (prefix ^ "_k")

(** Create basic CPS terms *)
let mk_var v = TVar v
let mk_value v = TValue v

(** True iff [term] reaches a [TValue VUnit] leaf along some continuation
    path. Only walks continuation positions (TLet body, TLetCont cont_body,
    TIf branches) — never argument positions. *)
let rec has_terminal_unit term =
  match term with
  | TLocated (_, term) -> has_terminal_unit term
  | TValue VUnit -> true
  | TLet (_, _, body) -> has_terminal_unit body
  | TLetCont (_, _, cont_body, _) -> has_terminal_unit cont_body
  | TIf (_, then_br, else_br) ->
      has_terminal_unit then_br || has_terminal_unit else_br
  | _ -> false

(** Replace every [TValue VUnit] leaf reachable along continuation paths
    with [replacement]. Mirrors has_terminal_unit's traversal — leaves
    THalt/TError/TVar/TPrimApp/TApp untouched so error/halt short-circuits
    are preserved. *)
let rec replace_terminal_unit term replacement =
  match term with
  | TLocated (loc, term) ->
      TLocated (loc, replace_terminal_unit term replacement)
  | TValue VUnit -> replacement
  | TLet (x, e, body) ->
      let t = TLet (x, e, replace_terminal_unit body replacement) in
      cbl84_carry_binder ~from:term ~to_:t;
      t
  | TLetCont (k, params, cont_body, arg) ->
      let t =
        TLetCont
          (k, params, replace_terminal_unit cont_body replacement, arg)
      in
      cbl84_carry_binder ~from:term ~to_:t;
      t
  | TIf (cond, then_br, else_br) ->
      TIf (cond,
        replace_terminal_unit then_br replacement,
        replace_terminal_unit else_br replacement)
  | _ -> term

(** Field resolution utilities *)
module FieldResolver = struct
  type field_info = {
    record_name : string;
    field_name : string;
    param_name : string;
  }

  (** Find a field in linkage records *)
  let find_field_in_linkage linkage_fields linkage_param_names field_names =
    let rec check_records records params =
      match (records, params) with
      | (record_name, fields) :: rest_records, param_name :: rest_params -> (
          let rec check_fields fnames =
            match fnames with
            | [] -> None
            | fname :: rest -> (
                try
                  let _ = List.assoc fname fields in
                  Some { record_name; field_name = fname; param_name }
                with Not_found -> check_fields rest)
          in
          match check_fields field_names with
          | Some info -> Some info
          | None -> check_records rest_records rest_params)
      | _ -> None
    in
    check_records linkage_fields linkage_param_names

  (** Build nested field access *)
  let build_field_access param_name field_names =
    let rec build acc = function
      | [] -> acc
      | fname :: rest -> build (TSelect (acc, fname)) rest
    in
    build (mk_var param_name) field_names
end

(** List operation utilities *)
module ListOps = struct
  (** Map with index *)
  let mapi f list =
    let rec aux i = function
      | [] -> []
      | x :: xs -> f i x :: aux (i + 1) xs
    in
    aux 0 list

  (** Fold with early termination *)
  let fold_until f init list =
    let rec aux acc = function
      | [] -> (acc, None)
      | x :: xs -> (
          match f acc x with
          | `Continue acc' -> aux acc' xs
          | `Stop result -> (acc, Some result))
    in
    aux init list

  (** Find first matching element with mapping *)
  let find_map f list =
    let rec aux = function
      | [] -> None
      | x :: xs -> (
          match f x with
          | Some y -> Some y
          | None -> aux xs)
    in
    aux list
end

(** Condition name utilities *)
module ConditionNames = struct
  (** Collect condition names from data entries *)
  let rec collect_from_entries current_var acc entries =
    match entries with
    | [] -> acc
    | entry :: rest -> (
        match entry.node with
        | ConditionName { cn_name; cn_value; _ } ->
            let updated_acc =
              match List.assoc_opt current_var acc with
              | Some conditions -> 
                  (current_var, (cn_name, cn_value) :: conditions) :: 
                  List.remove_assoc current_var acc
              | None -> 
                  (current_var, [(cn_name, cn_value)]) :: acc
            in
            collect_from_entries current_var updated_acc rest
        | DataDescription { name; subordinates; _ } ->
            (* New variable context *)
            (* First process any subordinate condition names *)
            let acc_with_subordinates = collect_from_entries name acc subordinates in
            (* Then continue with the rest *)
            collect_from_entries name acc_with_subordinates rest)

  (** Lookup condition value *)
  let lookup_value condition_values var_name cond_name =
    match List.assoc_opt var_name condition_values with
    | Some conditions -> List.assoc_opt cond_name conditions
    | None -> None
end

(** Common CPS patterns *)
module CpsPatterns = struct
  (** Binary operation with continuation and assignment. [bind_tag]
      stamps the destination binder (lane 69 r10 R9-B3: the caller
      passes its plain-write tagger); the default leaves generated
      binders untagged. *)
  let binary_op_assign ?(bind_tag = fun _ _ -> ()) op left right dest
      cont_prefix =
    let k = fresh_cont cont_prefix in
    let result = fresh_var (cont_prefix ^ "_result") in
    let t = TLet (dest, TVar result, mk_value VUnit) in
    bind_tag dest t;
    TLetCont (k, [ result ], t, TPrimApp (op, [ left; right ], k))

  (** Unary operation with continuation *)
  let unary_op op arg cont_prefix =
    let k = fresh_cont cont_prefix in
    let result = fresh_var (cont_prefix ^ "_result") in
    TLetCont
      ( k,
        [ result ],
        TVar result,
        TPrimApp (op, [ arg ], k) )

  (** Sequential composition of CPS terms.

      Statements terminate with [TValue VUnit] at the bottom of their
      continuation chain (after any nested TLet / TLetCont / TIf
      bindings introduced by the transform). We replace that terminal
      leaf with the sequenced rest so any bindings introduced along the
      way — tally counters, mutation re-bindings, local fix functions —
      stay in scope. Errors short-circuit; tail terms with no VUnit
      leaf (loop calls, halts) get evaluated and discarded via a fresh
      ignore binding. *)
  let rec sequence terms =
    match terms with
    | [] -> mk_value VUnit
    | [ t ] -> t
    | t :: rest ->
        let rest_term = sequence rest in
        match t with
        | TError _ -> t
        | _ when has_terminal_unit t -> replace_terminal_unit t rest_term
        | _ -> TLet (fresh_var "ignore", t, rest_term)

  (** Build if-then-else chain from conditions *)
  let rec build_if_chain build_test build_body clauses default =
    match clauses with
    | [] -> default
    | (cond, body) :: rest ->
        TIf (
          build_test cond,
          build_body body,
          build_if_chain build_test build_body rest default
        )
end

(** List update utilities.

    Plutus Data lists are immutable; "updating" element at position n
    means constructing a fresh list

      [h_0; h_1; ...; h_{n-1}; new_value; h_{n+1}; ...]

    via a chain of [PHeadList] / [PTailList] / [PMkCons] primops. *)
module ListUpdate = struct
  (** L11: Generic [bind_primop] inlined to avoid a dependency cycle with
      Transform_validate, which is the canonical home of bind_primop.
      Deliberate copy (cycle-avoidance), bodies verified identical. *)
  let bind_primop op args result_var body =
    let k = fresh_cont "lu" in
    TLetCont (k, [result_var], body, TPrimApp (op, args, k))

  (** Update at a static COBOL 1-based index. Returns a CPS term that
      wraps [body] so [dest_name] is bound to the updated list before
      [body] runs. The flat-array READ path was switched to COBOL
      1-based indexing in the same pass; both ends now agree that
      [arr(N)] refers to UPLC list index [N-1].

      [wrap_data] is the [PIData]/[PBData] constructor that lifts the
      native [new_value] scalar into a list element
      (DEBT-CBL-DATA-ARRAY-REMAINDER G3): [PBData] when the
      destination array holds bytestrings (PIC X/A), [PIData]
      otherwise. Defaults to [PIData] so integer-producing callers
      (ADD/SUBTRACT) are unchanged. [~raw:true] stores [new_value]
      unchanged (lane 76 ITEM B: the value is already Data — a
      USAGE DATA value written into a USAGE DATA table element copies
      raw, like the scalar DATA-item write). [bind_tag] stamps the
      destination binder (lane 69 r10 R9-B3). *)
  let build_update ?(wrap_data = PIData) ?(bind_tag = fun _ _ -> ())
      ?(raw = false) list_term cobol_idx new_value dest_name body =
    let static_idx = max 0 (cobol_idx - 1) in
    if cobol_idx < 1 then
      TError (Printf.sprintf "Array index %d is not 1-based" cobol_idx)
    else
      (* Bind the source list to a fresh name so we can take heads of
         increasingly-tailed copies without re-evaluating list_term. *)
      let list_var = fresh_var "lst" in
      let bind_list inner = TLet (list_var, list_term, inner) in
      (* Walk forwards collecting [h_0, h_1, ..., h_{n-1}] and the
         suffix [drop (n+1) list]. We carry [current_list_var] = name
         of the variable currently bound to the tail being examined. *)
      let rec collect current_list_var i heads_acc k_suffix =
        if i = static_idx then
          (* Drop one more — suffix = tail of current. *)
          let suffix_var = fresh_var "lu_suffix" in
          bind_primop PTailList [TVar current_list_var] suffix_var
            (k_suffix suffix_var heads_acc)
        else
          let head_var = fresh_var "lu_head" in
          let tail_var = fresh_var "lu_tail" in
          bind_primop PHeadList [TVar current_list_var] head_var
            (bind_primop PTailList [TVar current_list_var] tail_var
              (collect tail_var (i + 1) (head_var :: heads_acc) k_suffix))
      in
      let build_result_with_new_at_position suffix_var heads_acc =
        (* heads_acc holds h_{n-1}, h_{n-2}, ..., h_0 (reverse order).
           Build cons chain from right to left:
             acc_0 = mkCons (iData new_value) suffix
             acc_{k+1} = mkCons h_k acc_k     for k = n-1, n-2, ..., 0
           Final = acc_n is bound to [dest_name].

           The list elements are Plutus [Data] values (list reads use
           [PHeadList] / [PTailList] which require [List Data]). The
           caller passes [new_value] as a raw scalar (e.g. integer 42
           from a MOVE, or the result of a PAdd), so we wrap it via
           [wrap_data] before cons-ing — unless [raw], when the value
           is already Data and cons-es unchanged. [new_data] is
           allocated before [cons_new] in both modes (unused in [raw]
           mode) so the global fresh-variable numbering of existing
           programs is unchanged. *)
        let new_data = fresh_var "lu_newd" in
        let cons_new = fresh_var "lu_acc" in
        let store data_term =
          bind_primop PMkCons [data_term; TVar suffix_var] cons_new
            (let rec prepend_heads heads carry_var =
               match heads with
               | [] ->
                   (* carry_var holds the fully-rebuilt list; rebind to
                      dest_name for the caller. *)
                   let t = TLet (dest_name, TVar carry_var, body) in
                   bind_tag dest_name t;
                   t
               | h :: rest ->
                   let next = fresh_var "lu_acc" in
                   bind_primop PMkCons [TVar h; TVar carry_var] next
                     (prepend_heads rest next)
             in
             prepend_heads heads_acc cons_new)
        in
        if raw then store new_value
        else
          bind_primop wrap_data [new_value] new_data
            (store (TVar new_data))
      in
      bind_list
        (collect list_var 0 [] build_result_with_new_at_position)

  (** Continuation-style array update: produces a CPS term that binds
      [dest_name] to the updated list, then runs [body]. [wrap_data]
      selects the element constructor (G3; defaults to [PIData]).
      [~raw:true] conses [new_value] unchanged (already Data).
      [bind_tag] stamps the destination binder (lane 69 r10 R9-B3). *)
  let update_at_index ?wrap_data ?(bind_tag = fun _ _ -> ())
      ?(raw = false) list_term static_idx new_value dest_name body =
    build_update ?wrap_data ~bind_tag ~raw list_term static_idx new_value
      dest_name body

  (** Update at a runtime (non-literal) COBOL 1-based index.

      Emits a fix-combinator that walks the list, decrementing a counter
      copy of the (already 0-based) index. When the counter reaches 0 it
      conses [wrap_data new_value] onto the current tail; otherwise it
      conses the current head and recurses on the tail with counter-1.

      The 1-based-to-0-based conversion is done once outside the loop
      (via [PSub] on [idx_term]) so the recursive body only deals with
      0-based indexing.

      If the index runs off the end of the list the [PHeadList] /
      [PTailList] calls on an empty list will fault at runtime — same
      contract as the existing array READ path.

      [wrap_data] selects the element constructor (G3; defaults to
      [PIData]). [~raw:true] conses [new_value] unchanged (already
      Data). [bind_tag] stamps the destination binder (lane 69 r10
      R9-B3). *)
  let update_at_dynamic_index ?(wrap_data = PIData)
      ?(bind_tag = fun _ _ -> ()) ?(raw = false) list_term idx_term
      new_value dest_name body =
    (* This operand is consumed by the destination's one-based index
       conversion, even though that conversion follows internal continuations.
       Pin it when this update is built, before later statements are appended.
       Do not locate the supplied continuation or generated accumulator uses. *)
    let index_use =
      match !current_stmt_loc with
      | Some loc when loc.filename <> "" -> TLocated (loc, idx_term)
      | _ -> idx_term
    in
    let update_fn = fresh_var "upd_at" in
    (* DEF-B-09: freshen the fix-combinator self binder. *)
    let self = fresh_var "self" in
    let lst_param = fresh_var "upd_lst" in
    let idx_param = fresh_var "upd_idx" in
    (* Lift new_value to Data once, outside the loop — unless [raw],
       when the value is already Data and cons-es unchanged. *)
    let with_new_data body =
      if raw then body new_value
      else
        let new_data = fresh_var "upd_newd" in
        bind_primop wrap_data [new_value] new_data (body (TVar new_data))
    in
    with_new_data (fun new_data_term ->
      (let zero_check = fresh_var "upd_iz" in
       let head_var = fresh_var "upd_h" in
       let tail_var = fresh_var "upd_t" in
       let zero_branch =
         (* Index hit: result = mkCons new_data (tailList lst). *)
         let r = fresh_var "upd_r0" in
         bind_primop PTailList [TVar lst_param] tail_var
           (bind_primop PMkCons [new_data_term; TVar tail_var] r (TVar r))
       in
       let recurse_branch =
         (* Skip current head, recurse with idx-1, cons head onto result. *)
         let dec = fresh_var "upd_dec" in
         let sub_one = fresh_var "upd_one" in
         let recursed = fresh_var "upd_rec" in
         let r = fresh_var "upd_re" in
         bind_primop PHeadList [TVar lst_param] head_var
           (bind_primop PTailList [TVar lst_param] tail_var
             (TLet (sub_one, mk_value (VInt 1),
               bind_primop PSub [TVar idx_param; TVar sub_one] dec
                 (TLet (recursed,
                    TApp (TApp (TVar self, [TVar tail_var]), [TVar dec]),
                    bind_primop PMkCons [TVar head_var; TVar recursed] r
                      (TVar r))))))
       in
       let zero_v = fresh_var "zero" in
       let body_term =
         TLet (zero_v, mk_value (VInt 0),
           let k_eq = fresh_cont "upd_iz" in
           TLetCont (k_eq, [zero_check],
             TIf (TVar zero_check, zero_branch, recurse_branch),
             TPrimApp (PEq, [TVar idx_param; TVar zero_v], k_eq)))
       in
       (* Build the fix-combinator: λself. λlst. λidx. body *)
       let zero_based_idx = fresh_var "upd_zi" in
       let cobol_one = fresh_var "upd_cobol_one" in
       TLet (update_fn,
         TApp (mk_value (VBuiltin "fix"), [
           TApp (mk_value (VBuiltin "lambda"), [
             TVar self;
             TApp (mk_value (VBuiltin "lambda"), [
               TVar lst_param;
               TApp (mk_value (VBuiltin "lambda"), [
                 TVar idx_param;
                 body_term])])])]),
         (* Caller passes the COBOL 1-based idx_term; we subtract 1
            before invoking the fix-combinator. *)
         TLet (cobol_one, mk_value (VInt 1),
           let k_sub = fresh_cont "upd_zi" in
           TLetCont (k_sub, [zero_based_idx],
             (let t =
                TLet (dest_name,
                  TApp (TApp (TVar update_fn, [list_term]), [TVar zero_based_idx]),
                  body)
              in
              bind_tag dest_name t;
              t),
             TPrimApp (PSub, [index_use; TVar cobol_one], k_sub))))))
end
