(* Karda locked surface: CPS lowering of views and policy bodies
   (M2 split). *)
open Locked_ast

(** Plutus V3 shapes come from the primitive table only (M4). *)
module Schema = Locked_prim.Schema

(** A constructor cell already unwrapped on this lowering. The original
    Data variable stays the cell for equality and the ABI. [o_tag] and
    [o_fields] are the pair from that unwrap. [o_slots] are fields headed
    while the arity walk, or a later projection, still had the list.
    Aliases share the cell variable, so they share this record.
    Reset at each policy: the name supply restarts between compiles.
    A record is reused only where its tag, field and slot variables
    dominate the use. Sibling continuations do not share one copy. *)
type opening = {
  o_tag : C.var;
  o_tag_const : int option;
  o_fields : C.var;
  o_arity : int option;
  o_slots : (int * C.var) list;
  o_shaped : bool;
}

let openings : (C.var, opening) Hashtbl.t = Hashtbl.create 32

let reset_openings () = Hashtbl.clear openings

let lookup_opening (cell : C.var) : opening option =
  Hashtbl.find_opt openings cell

let opening_slot (cell : C.var) (idx : int) : C.var option =
  match lookup_opening cell with
  | None -> None
  | Some o -> List.assoc_opt idx o.o_slots

let store_opening (cell : C.var) (opening : opening) : unit =
  Hashtbl.replace openings cell opening

let merge_slots (base : (int * C.var) list) (extra : (int * C.var) list) :
    (int * C.var) list =
  List.fold_left
    (fun acc (idx, var) ->
      if List.mem_assoc idx acc then acc else (idx, var) :: acc)
    base extra

let snapshot_openings () : (C.var * opening) list =
  Hashtbl.fold (fun key value acc -> (key, value) :: acc) openings []

let restore_openings (snap : (C.var * opening) list) : unit =
  Hashtbl.clear openings;
  List.iter (fun (key, value) -> Hashtbl.add openings key value) snap

(** Materialized per-row view lists (lane 90 r7 ITEM 2, third wave).
    The checker resolves a vector binding at every use to the same fused
    walk ([locked_check.ml]: a stored name would otherwise meet an unbound
    variable at lowering), so a view read twice — e.g. FC04's mint-policy
    list, once for the asset count and once for the where mask — walks
    twice. The two walks are the same pure computation over the same
    TxInfo variable, so the second use can reuse the first list variable:
    keyed by (txinfo var, view kind), recorded when the first
    materialization binds its result, consulted by the four view
    materializers. A nested ScriptContext cast rebinds the transaction
    under a fresh var and correctly misses. Entries are scoped exactly
    like [openings]: [emit_isolated] snapshots and restores the table, so
    a sibling arm never reuses a variable bound inside another arm's
    branch, while straight-line continuation nests (the only places where
    the recorded binder dominates the reuse site) hit. Cleared per
    compilation next to [shared_frags]. *)
type view_kind = VTxid | VIndex | VPolicy | VQuantity

let shared_views : ((C.var * view_kind), C.var) Hashtbl.t = Hashtbl.create 8

let snapshot_shared_views () : ((C.var * view_kind) * C.var) list =
  Hashtbl.fold (fun key value acc -> (key, value) :: acc) shared_views []

let restore_shared_views (snap : ((C.var * view_kind) * C.var) list) : unit =
  Hashtbl.clear shared_views;
  List.iter (fun (key, value) -> Hashtbl.add shared_views key value) snap

let lookup_shared_view (txinfo : C.var) (kind : view_kind) : C.var option =
  Hashtbl.find_opt shared_views (txinfo, kind)

(** Fusing (lane 90 r9 ITEM 3, FC04 P2): per-policy (count, sum) memo
    table and lifecycle. One fused walk binds BOTH results for its
    policy; a later leg over the same resolved denotation reuses the
    bound pair instead of walking again. Keyed by (txinfo, resolved
    policy denotation) —
    never colliding with the pure-walk memo — and following the
    [emit_isolated] discipline: a pair bound inside one continuation
    copy is invisible to siblings (a sibling hit would reference binders
    bound only in the first copy). *)
let fused_counts : ((string * string), C.var * C.var) Hashtbl.t =
  Hashtbl.create 8

let reset_fused_counts () = Hashtbl.clear fused_counts

let snapshot_fused_counts () : ((string * string) * (C.var * C.var)) list =
  Hashtbl.fold (fun key value acc -> (key, value) :: acc) fused_counts []

let restore_fused_counts
    (snap : ((string * string) * (C.var * C.var)) list) : unit =
  Hashtbl.clear fused_counts;
  List.iter (fun (key, value) -> Hashtbl.add fused_counts key value) snap

let store_shared_view (txinfo : C.var) (kind : view_kind) (v : C.var) : unit =
  Hashtbl.replace shared_views (txinfo, kind) v

(** Emit one copy of a duplicated continuation. Openings it records stay
    inside that copy: the table is restored so a sibling does not reuse
    variables bound only in this copy. The materialized-view memo
    ([shared_views]) follows the same discipline: a view list bound inside
    one copy must not be reused by a sibling. *)
let emit_isolated (build : unit -> C.term) : C.term =
  let saved = snapshot_openings () in
  let saved_views = snapshot_shared_views () in
  let saved_fused = snapshot_fused_counts () in
  let term = build () in
  restore_openings saved;
  restore_shared_views saved_views;
  restore_fused_counts saved_fused;
  term

(* ------------------------------------------------------------------ *)
(* Per-program shared closed walker skeletons (lane 90 r7 ITEM 2).    *)
(* ------------------------------------------------------------------ *)

(** The locked lowering re-emits its whole walker scaffolding (the fix
    skeleton, the null/head/tail plumbing, the opening [rev] pass) at
    every materializer and combinator instance. Same-stem copies are
    body-identical modulo binder ids; only small leaves vary per use (a
    kind-validation primop, the compared scalar, the reduced flag). A
    shared skeleton floats once per compiled program and takes the
    varying parts as lambda arguments; each use applies it. The floats
    are closed (lambda calculus over builtins only — no primop effects),
    so hoisting them above every use preserves verdicts: every use still
    evaluates its own extracts, untags and per-row validations in the
    same order. Fragments are keyed by compile-time shape (the [is_eq] /
    [sum] / element-contract selectors live in the key); value-varying
    leaves ride as arguments. Bound by [wrap_shared] around the whole
    policy body, in key order (Hashtbl.fold order is process-random, so
    the wrap sorts: identical sources stay byte-identical across runs).
    Reset per compilation next to [reset_openings]. *)
let shared_frags : (string, C.var * C.term * C.var list) Hashtbl.t =
  Hashtbl.create 16

(** Program-scope TxInfo field floats (lane 90 r7 ITEM 2, second wave).
    [with_tx_field] memoizes a field extraction only inside one
    [emit_isolated] copy (the openings table is restored at every copy
    boundary so siblings never reuse a copy-local binder). A field the
    policy reads N times is therefore extracted N times — e.g. the
    mint field once per mint view. These floats bind each
    repeatedly-read field ONCE, right after the arity check that
    validated the TxInfo shape, and every later read reuses the bound
    variable. The floated primops are exactly the bare unwrap the
    inline path emits ([unpack_constr_fields] is a bare
    [PUnConstrData] + [PSndPair]; the kind probes wrap use sites, not
    the extraction), so the check set is unchanged — only evaluation
    timing can move earlier, which the verdict battery covers. Keyed
    by (txinfo var, idx): a nested ScriptContext cast rebinds the
    transaction under a fresh var and correctly misses. Cleared per
    compilation next to [shared_frags]. *)
let shared_txflds : ((C.var * int), C.var) Hashtbl.t = Hashtbl.create 8

let reset_shared () =
  Hashtbl.clear shared_frags;
  Hashtbl.clear shared_txflds;
  Hashtbl.clear shared_views;
  reset_fused_counts ()

(** [deps] names the other shared fragments this one references (a nested
    shared use inside the skeleton, e.g. the vector fold's inner scalar
    walk). Dependencies bind outermost so every use sees its binder. *)
let shared_fix ?(deps : C.var list = []) (key : string)
    (build : unit -> C.term) : C.var =
  match Hashtbl.find_opt shared_frags key with
  | Some (v, _, _) -> v
  | None ->
      let v = H.fresh_var "lk_shared" in
      Hashtbl.add shared_frags key (v, build (), deps);
      v

let wrap_shared (body : C.term) : C.term =
  let frags =
    Hashtbl.fold (fun key frag acc -> (key, frag) :: acc) shared_frags []
  in
  (* Topological wrap: a fragment sorts before (binds inside) the
     fragments it depends on, so every nested use sees its binder.
     Keys break ties (Hashtbl.fold order is process-random; identical
     sources stay byte-identical across runs). Later list elements bind
     outermost. *)
  let by_var = Hashtbl.create 8 in
  List.iter (fun (key, (v, _, _)) -> Hashtbl.add by_var v key) frags;
  (* Dependents sort before their dependencies ([dfs] prepends the key
     after its deps, so the dependent heads the accumulator); the fold
     below binds later elements outermost, leaving dependencies
     outermost where every nested use sees them. *)
  let ordered_keys =
    let keys = List.sort String.compare (List.map fst frags) in
    let sorted = ref [] in
    let visiting = ref [] in
    let rec dfs key =
      if List.mem key !sorted then ()
      else if List.mem key !visiting then
        invalid_arg "locked_surface: shared fragment dependency cycle"
      else (
        visiting := key :: !visiting;
        let (_, _, deps) = List.assoc key frags in
        List.iter
          (fun dep ->
            match Hashtbl.find_opt by_var dep with
            | Some dkey -> dfs dkey
            | None -> ())
          (List.sort compare deps);
        visiting := List.filter (( <> ) key) !visiting;
        sorted := key :: !sorted)
    in
    List.iter dfs keys;
    !sorted
  in
  let ordered = List.map (fun k -> (k, List.assoc k frags)) ordered_keys in
  List.fold_left
    (fun acc (_, (v, fix, _)) -> C.TLet (v, fix, acc))
    body ordered

(** The per-use return: [fun r -> k r] as a term, so a shared skeleton
    discharges its result through a lambda argument instead of a
    baked-in continuation. The lambda body jumps to the use-site [TLetCont]
    exactly as the unshared walker's [TContApp] did. *)
let ret_lambda (k : C.cont) : C.term =
  let rp = H.fresh_var "lk_ret" in
  C.TApp
    (C.TValue (C.VBuiltin "lambda"), [ C.TVar rp; C.TContApp (k, [ C.TVar rp ]) ])

(** Shared closed VALUES (not walkers): the empty Data list every walker
    application threads as its accumulator seed, and the reduce starts.
    Rebuilding them per use costs a primop application each; floating
    them once per program is pure (no effects) and every use already
    evaluates the same construction at the same point. Each fragment is
    a closed term evaluating to the value; uses reference its variable. *)
let shared_nil () : C.var =
  shared_fix "const:nil" (fun () ->
      let v = H.fresh_var "lk_nil" in
      H.bind_primop C.PMkNilData [ C.TValue C.VUnit ] v (C.TVar v))

(** A curried lambda nest over [params] with [body]. *)
let rec lam_nest (params : C.var list) (body : C.term) : C.term =
  match params with
  | [] -> body
  | p :: rest ->
      C.TApp (C.TValue (C.VBuiltin "lambda"), [ C.TVar p; lam_nest rest body ])

(** Active check policy for this lowering. Default is every class on, and
    every branch below takes the pre-existing term in that case. *)
let active_policy = ref Cabol_common.Check_policy.all_on

(** Lane 90 r10 ITEM 2: [exact_small_count] fires only inside a user
    [require] condition — never in adapter-generated checks (the narrow
    ruling-18 requires) or dispatch arity tests. The ON artifacts'
    Aiken parity pin (FC00) and the adapter bytes stay untouched;
    fusing is size work for user-written checks. Set by the [CRequire]
    arm of [emit_stmts]; every other emission path leaves it false. *)
let in_user_require = ref false

let with_policy policy f =
  let saved = !active_policy in
  active_policy := policy;
  Fun.protect ~finally:(fun () -> active_policy := saved) f

let class_on klass =
  Cabol_common.Check_policy.class_on !active_policy klass

let ledger_on () = class_on Cabol_common.Check_policy.Ledger_context
let fault_on () = class_on Cabol_common.Check_policy.Fault_guards
let purpose_on () = class_on Cabol_common.Check_policy.Purpose

(** Lane 57 (gate-cost attribution): the fine check families. Every
    gate below keeps its coarse condition and additionally consults
    its fine family, so all-on output is unchanged. *)
let purpose_tag_on () = class_on Cabol_common.Check_policy.Purpose_tag
let si_payload_on () = class_on Cabol_common.Check_policy.Scriptinfo_payload
let txinfo_arity_on () = class_on Cabol_common.Check_policy.Txinfo_arity
let kinds_on () = class_on Cabol_common.Check_policy.Field_kinds

(** D2 (user decision 2026-11-05): [keep_kind] is the probe-keep signal
    for the sites below. B1 structural rule: a drop never trusts the
    caller to unwrap — [expect_data_kind] and [expect_tag_strict] bind
    the matching strict unwrap themselves, to a caller-supplied
    variable, on every path, and the continuation uses that variable
    instead of unwrapping the cell again. At default/O3 the probe drops
    and the builtin fault rejects on exactly the dropped probe's inputs;
    -O0/-O1 (and explicit [--unchecked] semantics) keep every named
    check. [expect_tag_keep] is the always-probed variant for the forced
    shapes, where no drop is possible. There is exactly one faulting
    unwrap per site on every path. *)
let keep_kind () =
  fault_on () && kinds_on () && not (Cabol_common.Check_policy.d2_on !active_policy)

(** A ledger-decoder cast to a purpose-script target: the only cast whose
    tag check may drop under purpose off. [cledger] already restricts the
    target to resolved PlutusV3 ledger spellings over ledger-built values;
    this selects the purpose-script subset. *)
let purpose_decoder (cledger : bool) (cspelling : string) =
  cledger && is_plutus_script_spelling cspelling

let purpose_require (message : string) =
  match message with
  | "Not a spending script" | "Not a rewarding script" | "Not a minting script"
  | "Not a certifying script" | "Not a voting script"
  | "Not a proposing script" ->
      true
  | _ -> false

(** B3 (lane 90 r4): the unread-payload-node validations the purpose
    narrows desugar to (the Maybe node and the outref shape under
    Spending, the currency bytes under Minting, the credential under
    Rewarding, the index and certificate/voter/procedure shapes under
    the governance narrows). They are ruling-18 ledger-context checks,
    so they drop under ledger-context off exactly like the adapter's own
    decode steps — datum, redeemer, parameter and program checks stay. *)
let ledger_payload_require (message : string) =
  match message with
  | "karda locked surface: spending datum is not a Maybe node"
  | "karda locked surface: spending datum arity is not the Maybe arity"
  | "karda locked surface: spending datum is not a constructor"
  | "karda locked surface: spending script arity is not 2"
  | "karda locked surface: spending outref is not a constructor"
  | "karda locked surface: spending outref arity is not 2"
  | "karda locked surface: spending outref index is not an integer"
  | "karda locked surface: minting script arity is not 1"
  | "karda locked surface: rewarding script arity is not 1"
  | "karda locked surface: certifying script arity is not 2"
  | "karda locked surface: voting script arity is not 1"
  | "karda locked surface: proposing script arity is not 2"
  | "karda locked surface: minting currency is not bytes"
  | "karda locked surface: rewarding credential is not a constructor"
  | "karda locked surface: rewarding credential has an unexpected tag"
  | "karda locked surface: rewarding credential arity is not 1"
  | "karda locked surface: rewarding credential key is not bytes"
  | "karda locked surface: certifying index is not an integer"
  | "karda locked surface: certifying certificate is not a constructor"
  | "karda locked surface: certifying certificate has an unexpected tag"
  | "karda locked surface: voting voter is not a constructor"
  | "karda locked surface: voting voter has an unexpected tag"
  | "karda locked surface: proposing index is not an integer"
  | "karda locked surface: proposing procedure is not a constructor"
  | "karda locked surface: proposing procedure has an unexpected tag"
  | "karda locked surface: proposing procedure arity is not 3"
  | "karda locked surface: proposing deposit is not an integer"
  | "karda locked surface: proposing credential is not a constructor"
  | "karda locked surface: proposing credential has an unexpected tag"
  | "karda locked surface: proposing credential arity is not 1"
  | "karda locked surface: proposing credential key is not bytes"
  | "karda locked surface: proposing action is not a constructor"
  | "karda locked surface: proposing action has an unexpected tag" ->
      true
  | _ -> false

(** The emitter's require gates as a predicate for the liveness analysis:
    a require dropped here never evaluates, so it contributes no live
    names. This must mirror the [CRequire] arms of [emit_stmts] exactly:
    a gate added there without updating this predicate keeps dead binds
    alive (safe, never unsound). *)
let drop_requirement (origin : require_origin) (message : string) =
  ((not (purpose_on () && purpose_tag_on ()))
   && origin = Adapter_require
   && purpose_require message)
  ||
  ((not (ledger_on ()))
   && origin = Adapter_require
   && ledger_payload_require message)

(** A TxInfo field already headed by the arity walk, or a fresh extract. *)
let lookup_shared_txfield (txinfo : C.var) (idx : int) : C.var option =
  Hashtbl.find_opt shared_txflds (txinfo, idx)

let store_shared_txfield (txinfo : C.var) (idx : int) (v : C.var) : unit =
  Hashtbl.replace shared_txflds (txinfo, idx) v

let with_tx_field ~(txinfo : C.var) ~(idx : int) (k : C.var -> C.term) : C.term
    =
  match lookup_shared_txfield txinfo idx with
  | Some var -> k var
  | None -> (
      match opening_slot txinfo idx with
      | Some var -> k var
      | None ->
          let dest = H.fresh_var "lk_tx_fld" in
          H.extract_txinfo_field txinfo idx dest (k dest))

let add_tx_idx (idx : int) (acc : int list) : int list =
  if List.mem idx acc then acc else acc @ [ idx ]

(** TxInfo indexes the rest of this ambient transaction actually reads.
    A later ScriptContext cast rebinds the transaction, so the scan stops
    there. A mint asset or per-policy census also reads inputs: the
    spending own-policy branch resolves the reference in that list. *)
let rec expr_tx_fields (e : lexpr) (acc : int list) : int list =
  match e with
  | LTxSignatories -> add_tx_idx Schema.TxInfo.signatories acc
  | LValidityFrom | LValidityTo -> add_tx_idx Schema.TxInfo.valid_range acc
  | LInputsTxid | LInputsIndex -> add_tx_idx Schema.TxInfo.inputs acc
  | LMintPolicy | LMintQuantity -> add_tx_idx Schema.TxInfo.mint acc
  | LMintAsset _ | LMintCountAt ->
      add_tx_idx Schema.TxInfo.inputs (add_tx_idx Schema.TxInfo.mint acc)
  | LMintCount -> add_tx_idx Schema.TxInfo.mint acc
  | LPaidTo key ->
      add_tx_idx Schema.TxInfo.outputs (expr_tx_fields key acc)
  | LBool _ | LInt _ | LBytes _ | LName _ -> acc
  | LIn (a, b, _)
  | LInVec (a, b, _)
  | LEqVec (a, b, _, _)
  | LAndVec (a, b)
  | LWhere (a, b)
  | LCmpInt (_, a, b)
  | LEqBytes (a, b)
  | LNeBytes (a, b)
  | LEqBool (a, b)
  | LNeBool (a, b)
  | LAnd (a, b)
  | LOr (a, b)
  | LAdd (a, b)
  | LByteAt (a, b)
  | LByteConcat (a, b) ->
      expr_tx_fields b (expr_tx_fields a acc)
  | LSumVec a
  | LAllVec a
  | LNot a
  | LConstrTag a
  | LConstrFields a
  | LCount a
  | LFirst a
  | LField (a, _)
  | LByteLen a
  | LByteInt a
  | LSha256 a
  | LSha3_256 a ->
      expr_tx_fields a acc
  | LCast { csubject = a; _ } | LNominalField (a, _) | LDataKind a ->
      expr_tx_fields a acc
  | LMul (a, b) -> expr_tx_fields b (expr_tx_fields a acc)
  | LBytesList (elems, _) ->
      List.fold_left (fun a e -> expr_tx_fields e a) acc elems
  | LByteSlice (a, b, c) ->
      expr_tx_fields c (expr_tx_fields b (expr_tx_fields a acc))

let rec expr_tx_fields_counted (e : lexpr) (acc : (int * int) list) :
    (int * int) list =
  (* Dup-keeping mirror of [expr_tx_fields] for float-candidate
     counting: same clause coverage, but every occurrence counts (the
     deduping [add_tx_idx] would hide repeats). Coverage must stay in
     lockstep with [expr_tx_fields]; a missed form only loses sharing
     (safe fallback: inline extraction), never correctness. *)
  let bump idx acc =
    match List.assoc_opt idx acc with
    | Some _ ->
        List.map (fun (i, m) -> if i = idx then (i, m + 1) else (i, m)) acc
    | None -> (idx, 1) :: acc
  in
  match e with
  | LTxSignatories -> bump Schema.TxInfo.signatories acc
  | LValidityFrom | LValidityTo -> bump Schema.TxInfo.valid_range acc
  | LInputsTxid | LInputsIndex -> bump Schema.TxInfo.inputs acc
  | LMintPolicy | LMintQuantity -> bump Schema.TxInfo.mint acc
  | LMintAsset _ | LMintCountAt ->
      bump Schema.TxInfo.inputs (bump Schema.TxInfo.mint acc)
  | LMintCount -> bump Schema.TxInfo.mint acc
  | LPaidTo key ->
      bump Schema.TxInfo.outputs (expr_tx_fields_counted key acc)
  | LBool _ | LInt _ | LBytes _ | LName _ -> acc
  | LIn (a, b, _)
  | LInVec (a, b, _)
  | LEqVec (a, b, _, _)
  | LAndVec (a, b)
  | LWhere (a, b)
  | LCmpInt (_, a, b)
  | LEqBytes (a, b)
  | LNeBytes (a, b)
  | LEqBool (a, b)
  | LNeBool (a, b)
  | LAnd (a, b)
  | LOr (a, b)
  | LAdd (a, b)
  | LByteAt (a, b)
  | LByteConcat (a, b) ->
      expr_tx_fields_counted b (expr_tx_fields_counted a acc)
  | LSumVec a
  | LAllVec a
  | LNot a
  | LConstrTag a
  | LConstrFields a
  | LCount a
  | LFirst a
  | LField (a, _)
  | LByteLen a
  | LByteInt a
  | LSha256 a
  | LSha3_256 a ->
      expr_tx_fields_counted a acc
  | LCast { csubject = a; _ } | LNominalField (a, _) | LDataKind a ->
      expr_tx_fields_counted a acc
  | LMul (a, b) -> expr_tx_fields_counted b (expr_tx_fields_counted a acc)
  | LBytesList (elems, _) ->
      List.fold_left (fun a e -> expr_tx_fields_counted e a) acc elems
  | LByteSlice (a, b, c) ->
      expr_tx_fields_counted c
        (expr_tx_fields_counted b (expr_tx_fields_counted a acc))

let tx_field_use_counts (stmts : checked_stmt list) (final : lexpr option) :
    (int * int) list =
  (* Static emitted-use counts per TxInfo field, mirroring the
     emitter's statement walk (same nested-cast stop: a nested
     ScriptContext cast rebinds the transaction, and its own CBind arm
     counts its own scope) AND the emitter's flag skips (a trusted
     purpose/ledger require the emitter drops under the active policy
     contributes no emitted use — floating its fields would bind dead
     weight that still faults). A floated field is therefore always
     referenced: no dead bindings, no added faults beyond timing. *)
  let rec walk acc = function
    | [] -> (
        match final with
        | None -> acc
        | Some fe -> expr_tx_fields_counted fe acc)
    | CBind (_, LCast { cctx = Some _; _ }, _) :: _ -> acc
    | CBind (_, value, _) :: rest -> walk (expr_tx_fields_counted value acc) rest
    | CRequire (message, cond, _, origin) :: rest ->
        if
          (not (purpose_on () && purpose_tag_on ()))
          && origin = Adapter_require
          && purpose_require message
        then walk acc rest
        else if
          (not (ledger_on ()))
          && origin = Adapter_require
          && ledger_payload_require message
        then walk acc rest
        else walk (expr_tx_fields_counted cond acc) rest
    | CExpr (value, _) :: rest -> walk (expr_tx_fields_counted value acc) rest
    | CConstrDecl _ :: rest -> walk acc rest
    | COn { con_scrut; con_arms; _ } :: rest ->
        let acc = expr_tx_fields_counted con_scrut acc in
        let acc =
          List.fold_left (fun a (_, _, _, stmts) -> walk a stmts) acc con_arms
        in
        walk acc rest
  in
  walk [] stmts

let tx_fields_needed (stmts : checked_stmt list) (final : lexpr option) :
    int list =
  let rec walk acc = function
    | [] -> (
        match final with None -> acc | Some fe -> expr_tx_fields fe acc)
    | CBind (_, LCast { cctx = Some _; _ }, _) :: _ -> acc
    | CBind (_, value, _) :: rest -> walk (expr_tx_fields value acc) rest
    | CRequire (_, cond, _, _) :: rest -> walk (expr_tx_fields cond acc) rest
    | CExpr (value, _) :: rest -> walk (expr_tx_fields value acc) rest
    | CConstrDecl _ :: rest -> walk acc rest
    | COn { con_scrut; con_arms; _ } :: rest ->
        let acc = expr_tx_fields con_scrut acc in
        let acc =
          List.fold_left
            (fun a (_, _, _, stmts) -> walk a stmts)
            acc con_arms
        in
        walk acc rest
  in
  walk [] stmts

(* ------------------------------------------------------------------ *)
(* CPS lowering: the validity endpoints and the membership walks       *)
(* ------------------------------------------------------------------ *)

(** The strict unwrap matching a [chooseData] [want] code. Emitted with
    a discarded result when a kind probe drops: every CPS [TPrimApp] may
    fail, so dead-binding elimination (CPS and UPLC, via
    [Builtin_domain.may_fail]) keeps it. *)
let unwrap_of_want = function
  | 0 -> C.PUnConstrData
  | 1 -> C.PUnMapData
  | 2 -> C.PUnListData
  | 3 -> C.PUnIData
  | _ -> C.PUnBData

(** [chooseData] reports 0 constructor, 1 map, 2 list, 3 integer, 4 bytes.
    The sixth branch is the backend's unreachable string case. A miss is
    the script error, never a builtin fault.
    B1 structural rule (2026-11-05): a drop must not trust the caller
    to unwrap. The helper binds the matching strict unwrap itself, to
    the caller-supplied [unwrapped] variable, on every path — the named
    check wraps that same binding, and the drop path emits it bare. The
    continuation uses [unwrapped] instead of unwrapping the cell again,
    so there is exactly one faulting operation: a wrong-kind cell
    faults on exactly the inputs the probe rejected, whether or not the
    continuation reads the value, and the named path keeps its shape.
    Every site below passes its already-allocated unwrap target, so no
    extra binder is introduced on any path. *)

let expect_data_kind ~(cell : C.var) ~(want : int) ~(reject : string)
    ~(unwrapped : C.var) (body : C.term) : C.term =
  (* Lane 57: with field-kinds off every kind probe is omitted; the
     unwrap still faults on the wrong kind. *)
  let emit () =
    H.bind_primop (unwrap_of_want want) [ C.TVar cell ] unwrapped body
  in
  if keep_kind () then
    let got = H.fresh_var "lk_dk" in
    let ok = H.fresh_var "lk_dk_ok" in
    H.bind_primop
      C.PChooseData
      [ C.TVar cell;
        C.TValue (C.VInt 0); C.TValue (C.VInt 1); C.TValue (C.VInt 2);
        C.TValue (C.VInt 3); C.TValue (C.VInt 4); C.TValue (C.VInt 5) ]
      got
      (H.bind_primop C.PEq [ C.TVar got; C.TValue (C.VInt want) ] ok
         (C.TIf (C.TVar ok, emit (), C.TError reject)))
  else emit ()

(** One walk of a list that must have exactly [arity] cells. Null is
    tested before every tail, so a short list is the script error. Cells
    whose indexes are in [needed] are headed during that walk and passed
    to [k] in [needed] order. *)
let project_exact ~(fields : C.var) ~(arity : int) ~(reject : string)
    ~(needed : int list) (k : C.var list -> C.term) : C.term =
  let slots = List.map (fun i -> (i, H.fresh_var "lk_slot")) needed in
  let rec walk current index =
    let is_null = H.fresh_var "lk_ex_null" in
    if index = arity then
      H.bind_primop C.PNullList [ C.TVar current ] is_null
        (C.TIf (C.TVar is_null, k (List.map snd slots), C.TError reject))
    else
      let tail = H.fresh_var "lk_ex_tail" in
      let rest =
        H.bind_primop C.PTailList [ C.TVar current ] tail (walk tail (index + 1))
      in
      let step =
        match List.assoc_opt index slots with
        | None -> rest
        | Some var -> H.bind_primop C.PHeadList [ C.TVar current ] var rest
      in
      H.bind_primop C.PNullList [ C.TVar current ] is_null
        (C.TIf (C.TVar is_null, C.TError reject, step))
  in
  walk fields 0

(** Constructor of [tag] with exactly [arity] fields.

    The first successful proof is [chooseData], one [unConstrData], and the
    arity walk. That walk heads [needed]. The tag, the field list and those
    fields stay with the cell. A later proof compares the tag and fills
    only the fields it does not already hold. It does not unwrap again. *)
let expect_constr ~(cell : C.var) ~(tag : int) ~(arity : int) ~(reject : string)
    ~(needed : int list) (k : C.var list -> C.term) : C.term =
  let deliver ~(tag_var : C.var) ~(tag_const : int option) ~(fields : C.var)
      ~(slots : (int * C.var) list) ~(shaped : bool) ~(arity_known : int option)
      : C.term =
    let remember slots =
      store_opening cell
        { o_tag = tag_var;
          o_tag_const = Some tag;
          o_fields = fields;
          o_arity = Some arity;
          o_slots = slots;
          o_shaped = shaped };
      k (List.map (fun idx -> List.assoc idx slots) needed)
    in
    let after_tag () =
      match arity_known with
      | Some known when known <> arity -> C.TError reject
      | Some _ ->
          let missing =
            List.filter (fun idx -> not (List.mem_assoc idx slots)) needed
          in
          let rec fill slots = function
            | [] -> remember slots
            | idx :: rest ->
                let var = H.fresh_var "lk_kept" in
                H.access_field_at fields idx var
                  (fill (merge_slots slots [ (idx, var) ]) rest)
          in
          fill slots missing
      | None ->
          project_exact ~fields ~arity ~reject ~needed (fun vars ->
              remember (merge_slots slots (List.combine needed vars)))
    in
    match tag_const with
    | Some known when known = tag -> after_tag ()
    | Some _ -> C.TError reject
    | None ->
        let ok = H.fresh_var "lk_ec_ok" in
        H.bind_primop C.PEq [ C.TVar tag_var; C.TValue (C.VInt tag) ] ok
          (C.TIf (C.TVar ok, after_tag (), C.TError reject))
  in
  match lookup_opening cell with
  | Some o ->
      deliver ~tag_var:o.o_tag ~tag_const:o.o_tag_const ~fields:o.o_fields
        ~slots:o.o_slots ~shaped:o.o_shaped ~arity_known:o.o_arity
  | None ->
      let pair = H.fresh_var "lk_ec_pair" in
      let got = H.fresh_var "lk_ec_tag" in
      let flds = H.fresh_var "lk_ec_flds" in
      expect_data_kind ~cell ~want:0 ~reject ~unwrapped:pair
        (H.bind_primop C.PFstPair [ C.TVar pair ] got
           (H.bind_primop C.PSndPair [ C.TVar pair ] flds
              (deliver ~tag_var:got ~tag_const:None ~fields:flds ~slots:[]
                 ~shaped:false ~arity_known:None)))

(** Integer Data, after [chooseData]. *)
let expect_int ~(cell : C.var) ~(reject : string) (k : C.var -> C.term) : C.term =
  let n = H.fresh_var "lk_iv" in
  expect_data_kind ~cell ~want:3 ~reject ~unwrapped:n (k n)

(** Closure of a finite bound. Constr 0 [] is open: the lower bound adds
    one and the upper bound subtracts one. Constr 1 [] is closed and keeps
    [raw]. The constructor has no fields. Any other tag is [reject]. *)
let with_closure ~(upper : bool) ~(clos : C.var) ~(raw : C.var)
    ~(reject : string) ~(k_eff : C.cont) : C.term =
  let pair = H.fresh_var "lk_cl_pair" in
  let tag = H.fresh_var "lk_cl_tag" in
  let flds = H.fresh_var "lk_cl_flds" in
  let closed = H.fresh_var "lk_closed" in
  let is_open = H.fresh_var "lk_open" in
  let adjusted = H.fresh_var "lk_adjusted" in
  let open_adjust =
    H.bind_primop
      (if upper then C.PSub else C.PAdd)
      [ C.TVar raw; C.TValue (C.VInt 1) ]
      adjusted
      (C.TContApp (k_eff, [ C.TVar adjusted ]))
  in
  expect_data_kind ~cell:clos ~want:0 ~reject ~unwrapped:pair
    (H.bind_primop C.PFstPair [ C.TVar pair ] tag
       (H.bind_primop C.PSndPair [ C.TVar pair ] flds
          (project_exact ~fields:flds ~arity:0 ~reject ~needed:[] (fun _ ->
                H.bind_primop
                  C.PEq
                  [ C.TVar tag; C.TValue (C.VInt Locked_prim.data_true_tag) ]
                  closed
                  (C.TIf
                     ( C.TVar closed,
                       C.TContApp (k_eff, [ C.TVar raw ]),
                       H.bind_primop
                         C.PEq
                         [ C.TVar tag; C.TValue (C.VInt 0) ]
                         is_open
                         (C.TIf (C.TVar is_open, open_adjust, C.TError reject))))))))

(** The effective validity endpoint (KRD-06/KRD-09/T-K).

    The view reads one bound. The interval is a constructor of tag 0 with
    exactly two fields; the other bound is counted and not decoded.
    That bound is a constructor of tag 0 with exactly two fields. Both
    extended points are tested with [chooseData] before [unConstrData].
    A lower point must be Finite with one integer; any other tag rejects.
    An upper point that is Finite has one integer. Constructor 0 and
    constructor 2 are infinite: the fence is false, and a bare read
    rejects. Their fields and closure are not checked. Any other tag
    rejects. A non-constructor is the script error. The closure of a
    finite point is Constr 0 [] (open) or Constr 1 [] (closed), with no
    fields. Open adds one on a lower bound and subtracts one on an upper
    bound. Closed keeps the time. Any other tag is the script error.

    The interval and the bound are opened inside the walk. Those
    variables do not dominate the continuation body, so the walk's
    openings are not exported into it. The finite arm and the infinite
    arm each build their own downstream continuation; neither arm's
    openings fill the other arm's table. *)
let validity_checked ~(upper : bool) ~(txinfo : C.var)
    ~(finite : C.var -> C.term) ~(infinite : unit -> C.term) : C.term =
  let malformed_msg =
    "karda locked surface: the tx validity interval is not a readable \
     Plutus V3 Interval"
  in
  let infinite_msg =
    if upper then
      "karda locked surface: the validity upper bound is infinite"
    else
      "karda locked surface: the validity lower bound is infinite"
  in
  let endpoint = H.fresh_var "lk_endpoint" in
  let k_eff = H.fresh_cont "lk_k_eff" in
  (* [flds] is the field list of an extended point already known to be Finite. *)
  let finite_fields ~(flds : C.var) ~(clos : C.var) : C.term =
    project_exact ~fields:flds ~arity:1 ~reject:malformed_msg
      ~needed:[ Schema.Interval.Extended.finite_value_idx ]
      (function
        | [ raw_d ] ->
            expect_int ~cell:raw_d ~reject:malformed_msg (fun raw ->
                with_closure ~upper ~clos ~raw ~reject:malformed_msg ~k_eff)
        | _ -> assert false)
  in
  let upper_extended ~(ext : C.var) ~(clos : C.var) : C.term =
    let pair = H.fresh_var "lk_ext_pair" in
    let tag = H.fresh_var "lk_ext_tag" in
    let flds = H.fresh_var "lk_ext_flds" in
    let is_finite = H.fresh_var "lk_is_finite" in
    let is_posinf = H.fresh_var "lk_is_posinf" in
    let is_neginf = H.fresh_var "lk_is_neginf" in
    (* One downstream continuation, shared by both infinite tags. Built
       inside this arm so its openings do not fill the finite arm. *)
    let infinite_arm () =
      let inf = infinite () in
      H.bind_primop
        C.PEq
        [ C.TVar tag; C.TValue (C.VInt Schema.Interval.Extended.pos_inf_tag) ]
        is_posinf
        (C.TIf
           ( C.TVar is_posinf,
             inf,
             H.bind_primop
               C.PEq
               [ C.TVar tag;
                 C.TValue (C.VInt Schema.Interval.Extended.neg_inf_tag) ]
               is_neginf
               (C.TIf (C.TVar is_neginf, inf, C.TError infinite_msg))))
    in
    let finite_arm () =
      H.bind_primop C.PSndPair [ C.TVar pair ] flds (finite_fields ~flds ~clos)
    in
    expect_data_kind ~cell:ext ~want:0 ~reject:malformed_msg ~unwrapped:pair
      (H.bind_primop C.PFstPair [ C.TVar pair ] tag
         (H.bind_primop
            C.PEq
            [ C.TVar tag;
              C.TValue (C.VInt Schema.Interval.Extended.finite_tag) ]
            is_finite
            (C.TIf
               ( C.TVar is_finite,
                 emit_isolated finite_arm,
                 emit_isolated infinite_arm ))))
  in
  let decode_bound (bound_d : C.var) : C.term =
    expect_constr ~cell:bound_d ~tag:Schema.Interval.Bound.constr_tag ~arity:2
      ~reject:malformed_msg
      ~needed:
        [ Schema.Interval.Bound.extended_idx; Schema.Interval.Bound.closure_idx ]
      (function
        | [ ext; clos ] ->
            if upper then upper_extended ~ext ~clos
            else
              (* A lower point that is not Finite rejects. *)
              let pair = H.fresh_var "lk_lo_pair" in
              let tag = H.fresh_var "lk_lo_tag" in
              let flds = H.fresh_var "lk_lo_flds" in
              let ok = H.fresh_var "lk_lo_ok" in
              expect_data_kind ~cell:ext ~want:0 ~reject:malformed_msg
                ~unwrapped:pair
                (H.bind_primop C.PFstPair [ C.TVar pair ] tag
                   (H.bind_primop
                      C.PEq
                      [ C.TVar tag;
                        C.TValue (C.VInt Schema.Interval.Extended.finite_tag) ]
                      ok
                      (C.TIf
                         ( C.TVar ok,
                           H.bind_primop C.PSndPair [ C.TVar pair ] flds
                             (finite_fields ~flds ~clos),
                           C.TError infinite_msg ))))
        | _ -> assert false)
  in
  let bound_idx =
    if upper then Schema.Interval.upper_bound_idx
    else Schema.Interval.lower_bound_idx
  in
  (* Openings recorded while the walk is built are bound in the walk.
     Restore before the continuation body so a later read does not reuse
     them. The body is its own copy: its openings stay in that copy. *)
  let saved = snapshot_openings () in
  let interval_walk =
    with_tx_field ~txinfo ~idx:Schema.TxInfo.valid_range (fun range_d ->
        expect_constr ~cell:range_d ~tag:Schema.Interval.constr_tag ~arity:2
          ~reject:malformed_msg ~needed:[ bound_idx ] (function
          | [ bound_d ] -> decode_bound bound_d
          | _ -> assert false))
  in
  restore_openings saved;
  C.TLetCont
    ( k_eff,
      [ endpoint ],
      emit_isolated (fun () -> finite endpoint),
      interval_walk )

(** Ledger-context off: project a finite bound's integer and read the
    closure. Tag 0 is open (lower adds one, upper subtracts one). Every
    other closure tag, including Constr 2, reads as closed and is not
    rejected. Interval and bound tags are not checked. A non-finite
    extended point takes [infinite]. *)
let validity_unchecked_shared ~upper : C.var =
  shared_fix
    (if upper then "val:u:upper" else "val:u:lower")
    (fun () ->
      let o_tx = H.fresh_var "lk_uval_tx" in
      let o_fin = H.fresh_var "lk_uval_fin" in
      let o_inf = H.fresh_var "lk_uval_inf" in
      let bound_idx =
        if upper then Schema.Interval.upper_bound_idx
        else Schema.Interval.lower_bound_idx
      in
      let open_pair (cell : C.var) (k : C.var -> C.var -> C.term) : C.term =
        let pair = H.fresh_var "lk_u_pair" in
        let tag = H.fresh_var "lk_u_tag" in
        let flds = H.fresh_var "lk_u_flds" in
        H.bind_primop C.PUnConstrData [ C.TVar cell ] pair
          (H.bind_primop C.PFstPair [ C.TVar pair ] tag
             (H.bind_primop C.PSndPair [ C.TVar pair ] flds (k tag flds)))
      in
      (* The per-use arms ride as lambda arguments, applied at exactly
         the points the unshared walk evaluated them: [o_fin] takes the
         adjusted endpoint where the walk jumped to [k_eff]; [o_inf] is
         a thunk applied to unit where the walk took [infinite]. Both
         applications beta to the same bodies with the same effect
         order (the lambda and the unit argument are values). *)
      let adjust ~(raw : C.var) ~(ctag : C.var) : C.term =
        let is_open = H.fresh_var "lk_u_open" in
        let adjusted = H.fresh_var "lk_u_adj" in
        let opened =
          H.bind_primop
            (if upper then C.PSub else C.PAdd)
            [ C.TVar raw; C.TValue (C.VInt 1) ]
            adjusted
            (C.TApp (C.TVar o_fin, [ C.TVar adjusted ]))
        in
        H.bind_primop C.PEq [ C.TVar ctag; C.TValue (C.VInt 0) ] is_open
          (C.TIf
             ( C.TVar is_open,
               opened,
               C.TApp (C.TVar o_fin, [ C.TVar raw ]) ))
      in
      let walk =
        with_tx_field ~txinfo:o_tx ~idx:Schema.TxInfo.valid_range
          (fun range_d ->
            let range_flds = H.fresh_var "lk_u_range" in
            H.unpack_constr_fields range_d range_flds
              (let bound_d = H.fresh_var "lk_u_bound" in
               H.access_field_at range_flds bound_idx bound_d
                 (let bound_flds = H.fresh_var "lk_u_bflds" in
                  H.unpack_constr_fields bound_d bound_flds
                    (let ext = H.fresh_var "lk_u_ext" in
                     H.access_field_at bound_flds
                       Schema.Interval.Bound.extended_idx ext
                       (let clos = H.fresh_var "lk_u_clos" in
                        H.access_field_at bound_flds
                          Schema.Interval.Bound.closure_idx clos
                          (open_pair ext (fun etag eflds ->
                               open_pair clos (fun ctag _cflds ->
                                   let is_finite = H.fresh_var "lk_u_fin" in
                                   let raw_d = H.fresh_var "lk_u_rawd" in
                                   let raw = H.fresh_var "lk_u_raw" in
                                   let read =
                                     H.access_field_at eflds
                                       Schema.Interval.Extended
                                         .finite_value_idx raw_d
                                       (H.bind_primop C.PUnIData
                                          [ C.TVar raw_d ] raw
                                          (adjust ~raw ~ctag))
                                   in
                                   H.bind_primop C.PEq
                                     [ C.TVar etag;
                                       C.TValue
                                         (C.VInt
                                            Schema.Interval.Extended.finite_tag)
                                     ]
                                     is_finite
                                     (C.TIf
                                        ( C.TVar is_finite,
                                          read,
                                          C.TApp
                                            ( C.TVar o_inf,
                                              [ C.TValue C.VUnit ] )))))))))))
      in
      lam_nest [ o_tx; o_fin; o_inf ] walk)

let validity_unchecked ~(upper : bool) ~(txinfo : C.var)
    ~(finite : C.var -> C.term) ~(infinite : unit -> C.term) : C.term =
  (* Lane 90 r9 F3: each continuation copy builds isolated (as
     validity_checked does). The two copies are sibling lambdas, so an
     opening or view entry recorded while building one copy must not
     leak into the other: the sibling would reference a binder bound
     only inside the first lambda ([BE-CPS-WF] Free variable in CPS on
     an upper fence followed by a raw datum read). *)
  let shared = validity_unchecked_shared ~upper in
  let ep = H.fresh_var "lk_uval_ep" in
  let u = H.fresh_var "lk_uval_u" in
  C.TApp
    ( C.TVar shared,
      [ C.TVar txinfo;
        lam_nest [ ep ] (emit_isolated (fun () -> finite ep));
        lam_nest [ u ] (emit_isolated (fun () -> infinite ())) ] )

let validity_endpoint ~(upper : bool) ~(txinfo : C.var)
    ~(finite : C.var -> C.term) ~(infinite : unit -> C.term) : C.term =
  (* Lane 57: txinfo-arity off takes the unchecked variant the same
     way ledger-context off does. *)
  if ledger_on () && txinfo_arity_on () then
    validity_checked ~upper ~txinfo ~finite ~infinite
  else validity_unchecked ~upper ~txinfo ~finite ~infinite

(** One complete pass over a byte list, oring the needle match into
    the accumulator. The recursion always continues to the tail (no
    early exit).

    Strictness follows the walk shape. A scalar key walk ([BEHash28]:
    the signatories view, or a list declared [PubKeyHash]) enforces the
    key-list shape element-wise (KRD-10): [chooseData] must say bytes,
    the width must be 28, and a miss is the script error — a malformed
    later element fails the walk even when an earlier element matched.
    A vector walk ([LInVec], any element contract) compares bytewise
    with only the kind check, so teaching short labels survive: a short
    signatory matches a short needle and a non-matching short element
    compares false. [BEPlain] ([Bytes], [ScriptHash], string, or a raw
    Data list) keeps the kind-checked bytewise walk in both shapes.
    The comparison stays [equalsData] on the Data cells. Shape:
    value_view.ml's fold_list fix chain — the null check lives INSIDE
    the walker body (the outermost lambda parameter is consumed by
    `fix`, so the walker applies with [list; accumulator]). *)
let signatory_match_shared ~(elem : byte_elem) ~(strict : bool) () : C.var =
  let key =
    (match elem with
     | BEHash28 -> "h28"
     | BEPlain -> "plain"
     | BERow -> "row")
    ^ if strict then ":strict" else ":loose"
  in
  shared_fix ("sig:" ^ key) (fun () ->
      let self = H.fresh_var "lk_in_self" in
      let walk_lst = H.fresh_var "lk_in_lst" in
      let acc = H.fresh_var "lk_in_acc" in
      let o_needle = H.fresh_var "lk_in_needle" in
      let o_ret = H.fresh_var "lk_in_ret" in
      let is_empty = H.fresh_var "lk_in_empty" in
      let k_empty = H.fresh_cont "lk_in_k_empty" in
      let head = H.fresh_var "lk_in_head" in
      let raw = H.fresh_var "lk_in_raw" in
      let len = H.fresh_var "lk_in_len" in
      let len_ok = H.fresh_var "lk_in_len_ok" in
      let matched = H.fresh_var "lk_in_match" in
      let k_match = H.fresh_cont "lk_in_k_match" in
      let tail = H.fresh_var "lk_in_tail" in
      let yes = H.fresh_var "lk_in_yes" in
      let hash_msg =
        "karda locked surface: a PubKeyHash element is not 28 bytes"
      in
      let body =
        let equals =
          C.TPrimApp (C.PEqualsData, [ C.TVar o_needle; C.TVar head ], k_match)
        in
        let validate =
          match elem with
          | BEHash28 when strict ->
              (* KRD-10: a scalar walk over a payment-key list validates
                 every element. B1: both walk terms are thunks — OCaml let
                 is eager, so a hoisted term would allocate (and shift
                 numbering) on arms that discard it. Each arm below runs at
                 most one thunk. *)
              let walk_core () =
                H.bind_primop C.PLengthOfByteString [ C.TVar raw ] len
                  (H.bind_primop
                     C.PEq
                     [ C.TVar len;
                       C.TValue (C.VInt Locked_prim.pub_key_hash_bytes) ]
                     len_ok
                     (C.TIf (C.TVar len_ok, equals, C.TError hash_msg)))
              in
              let compare () =
                H.bind_primop C.PUnBData [ C.TVar head ] raw (walk_core ())
              in
              (* Both on: the kind test wraps the same unB and length-28 walk.
                 The helper binds that unwrap itself and hands it to the walk,
                 so there is exactly one faulting operation. Fault-guards off
                 keeps that walk and drops only the kind test.
                 Ledger off compares the cells and does not build the walk. *)
              if ledger_on () && keep_kind () then
                expect_data_kind ~cell:head ~want:4 ~reject:hash_msg
                  ~unwrapped:raw (walk_core ())
              else if ledger_on () then compare ()
              else equals
          | BEHash28 ->
              (* A vector walk over a payment-key list compares bytewise, so
                 teaching short labels survive (D2/item-4: the pluc value
                 battery and dispatch fixtures pin short-label accepts). A
                 short element can never equal a 28-byte key, so verdicts
                 agree with the strict walk wherever the ledger is
                 well-formed; only malformed-ledgers differ, and there the
                 vector walk tolerates. The compile-time FAM-2 refusal
                 (scalar quoted strings never test a key list) is unchanged. *)
              equals
          | BEPlain ->
              let _validated = H.fresh_var "lk_in_bytes" in
              H.bind_primop C.PUnBData [ C.TVar head ] _validated equals
          | BERow ->
              (* Extension F: per-row lists never flow into membership — the
                 checker refuses them located. This arm is unreachable. *)
              invalid_arg "locked_surface: membership over a per-row list"
        in
        let inspect =
          H.bind_primop C.PHeadList [ C.TVar walk_lst ] head validate
        in
        let on_match =
          C.TIf (C.TVar matched,
            H.bind_primop C.PTailList [ C.TVar walk_lst ] tail
              (C.TLet (yes, C.TValue (C.VBool true),
                 C.TApp
                   ( C.TVar self,
                     [ C.TVar tail;
                       C.TVar yes;
                       C.TVar o_needle;
                       C.TVar o_ret ] ))),
            H.bind_primop C.PTailList [ C.TVar walk_lst ] tail
              (C.TApp
                 ( C.TVar self,
                   [ C.TVar tail;
                     C.TVar acc;
                     C.TVar o_needle;
                     C.TVar o_ret ])))
        in
        C.TLetCont (k_match, [ matched ], on_match, inspect)
      in
      let walker_body =
        C.TLetCont (k_empty, [ is_empty ],
          C.TIf
            ( C.TVar is_empty,
              C.TApp (C.TVar o_ret, [ C.TVar acc ]),
              body ),
          C.TPrimApp (C.PNullList, [ C.TVar walk_lst ], k_empty))
      in
      C.TApp
        ( C.TValue (C.VBuiltin "fix"),
          [ lam_nest [ self; walk_lst; acc; o_needle; o_ret ] walker_body ] ))

(** Scalar membership: the complete validated walk's result continues.
    The needle rides as a shared-walker argument; a non-variable needle
    binds once so the walk still evaluates it exactly once (every caller
    passes a variable today). Scalar key walks are strict (KRD-10 element
    shape); the vector fold below passes [strict:false] for its
    per-needle inner walks. *)
let scalar_membership ~(elem : byte_elem) ~(needle : C.term) ~(lst : C.var)
    ~(k_found : C.var -> C.term) ~(strict : bool) : C.term =
  let shared = signatory_match_shared ~elem ~strict () in
  let k_out = H.fresh_cont "lk_in_k_out" in
  let found = H.fresh_var "lk_in_found" in
  let apply needle_var =
    C.TLetCont (k_out, [ found ], k_found found,
      C.TApp
        ( C.TVar shared,
          [ C.TVar lst;
            C.TValue (C.VBool false);
            C.TVar needle_var;
            ret_lambda k_out ] ))
  in
  match needle with
  | C.TVar v -> apply v
  | _ ->
      let nv = H.fresh_var "lk_in_needle" in
      C.TLet (nv, needle, apply nv)

(** The complete signatories extraction: TxInfo.signatories (field 8).
    [chooseData] must say the field is a list before [unListData]. *)
let signatories_list ~(txinfo : C.var) ~(k : C.var -> C.term) : C.term =
  let lst = H.fresh_var "lk_sign_lst" in
  with_tx_field ~txinfo ~idx:Schema.TxInfo.signatories (fun fld_d ->
      (* B1: each arm builds only the term it uses, so the continuation
         [k] runs exactly once — OCaml let is eager, and hoisting either
         arm's term would compile the whole downstream twice (once
         discarded), shifting fresh numbering. The keep arm wraps the
         shared body with the list-kind test (the helper binds the same
         unlist target); the drop arm is the bare unlist. Ledger off or
         fault-guards off leave the unlist: a non-list faults in the
         builtin. *)
      if ledger_on () && keep_kind () then
        expect_data_kind ~cell:fld_d ~want:2
          ~reject:
            "karda locked surface: tx signatories are not a list of key hashes"
          ~unwrapped:lst (k lst)
      else
        H.bind_primop C.PUnListData [ C.TVar fld_d ] lst (k lst))

(** The membership VECTOR fold (list-left membership, KRD-08/KRD-10): for
    every element of [needle_list] — which ARRIVES as the untagged list,
    the LInVec arm having normalized the needle through emit_as_list's
    repr consult — whether it is among the signatories. The inner walk
    is bytewise (strict:false): kind-checked, no width enforcement, so
    teaching short labels match. [sum] folds +/ (an integer count; empty
    vector counts 0);
    otherwise &/ (all-hold; the empty vector vacuously holds, matching the
    corpus's recorded list.all reading). *)
let vector_membership_shared ~(sum : bool) ~(elem : byte_elem) () : C.var =
  let key =
    (if sum then "vec:sum:" else "vec:all:")
    ^ (match elem with
       | BEHash28 -> "h28"
       | BEPlain -> "plain"
       | BERow -> "row")
  in
  (* The inner per-needle walk rides the shared scalar skeleton; declare
     the edge so the scalar fragment binds outermost. The inner
     [scalar_membership] below reuses this same fragment. *)
  let sigv = signatory_match_shared ~elem ~strict:false () in
  shared_fix ~deps:[ sigv ] key (fun () ->
      let o_self = H.fresh_var "lk_vec_self" in
      let o_lst = H.fresh_var "lk_vec_lst" in
      let o_acc = H.fresh_var "lk_vec_acc" in
      let o_sigs = H.fresh_var "lk_vec_sigs" in
      let o_ret = H.fresh_var "lk_vec_ret" in
      let o_empty = H.fresh_var "lk_vec_empty" in
      let k_o_empty = H.fresh_cont "lk_vec_k_empty" in
      let o_head = H.fresh_var "lk_vec_head" in
      let o_tail = H.fresh_var "lk_vec_tail" in
      let flag = H.fresh_var "lk_vec_flag" in
      let k_flag = H.fresh_cont "lk_vec_k_flag" in
      let new_acc = H.fresh_var "lk_vec_acc1" in
      let k_add = H.fresh_cont "lk_vec_k_add" in
      let one = H.fresh_var "lk_vec_one" in
      let zero = H.fresh_var "lk_vec_zero" in
      let false_v = H.fresh_var "lk_vec_false" in
      let body =
        let inspect =
          H.bind_primop C.PHeadList [ C.TVar o_lst ] o_head
            (scalar_membership ~elem ~needle:(C.TVar o_head) ~lst:o_sigs
               ~strict:false
               ~k_found:(fun b -> C.TContApp (k_flag, [ C.TVar b ])))
        in
        let update =
          if sum then
            C.TLetCont (k_add, [ new_acc ],
              H.bind_primop C.PTailList [ C.TVar o_lst ] o_tail
                (C.TApp
                   ( C.TVar o_self,
                     [ C.TVar o_tail;
                       C.TVar new_acc;
                       C.TVar o_sigs;
                       C.TVar o_ret ] )),
              C.TIf (C.TVar flag,
                C.TLet (one, C.TValue (C.VInt 1),
                  C.TPrimApp (C.PAdd, [ C.TVar o_acc; C.TVar one ], k_add)),
                C.TLet (zero, C.TValue (C.VInt 0),
                  C.TPrimApp (C.PAdd, [ C.TVar o_acc; C.TVar zero ], k_add))))
          else
            H.bind_primop C.PTailList [ C.TVar o_lst ] o_tail
              (C.TIf (C.TVar flag,
                 C.TApp
                   ( C.TVar o_self,
                     [ C.TVar o_tail;
                       C.TVar o_acc;
                       C.TVar o_sigs;
                       C.TVar o_ret ] ),
                 C.TLet (false_v, C.TValue (C.VBool false),
                   C.TApp
                     ( C.TVar o_self,
                       [ C.TVar o_tail;
                         C.TVar false_v;
                         C.TVar o_sigs;
                         C.TVar o_ret ] ))))
        in
        C.TLetCont (k_flag, [ flag ], update, inspect)
      in
      let walker_body =
        C.TLetCont (k_o_empty, [ o_empty ],
          C.TIf
            ( C.TVar o_empty,
              C.TApp (C.TVar o_ret, [ C.TVar o_acc ]),
              body ),
          C.TPrimApp (C.PNullList, [ C.TVar o_lst ], k_o_empty))
      in
      C.TApp
        ( C.TValue (C.VBuiltin "fix"),
          [ lam_nest [ o_self; o_lst; o_acc; o_sigs; o_ret ] walker_body ] ))

let vector_membership_fold ~(sum : bool) ~(elem : byte_elem)
    ~(needle_list : C.var) ~(signatories : C.var) ~(k_out : C.var -> C.term)
    : C.term =
  let shared = vector_membership_shared ~sum ~elem () in
  let k_result = H.fresh_cont "lk_vec_k_out" in
  let result = H.fresh_var "lk_vec_result" in
  let start = if sum then C.TValue (C.VInt 0) else C.TValue (C.VBool true) in
  (* the needle list arrives ALREADY the untagged list (the LInVec arm
     normalizes every needle shape through emit_as_list's repr consult,
     round-2 ITEM11): the walk starts on it directly — a non-list needle
     still fails the CEK at the first head/tail, fail-closed.  Keeping an
     unconditional UnListData here re-untagged RList needles (a bound
     tx`signatories view) into a CEK error on every context. *)
  C.TLetCont (k_result, [ result ], k_out result,
    C.TApp
      ( C.TVar shared,
        [ C.TVar needle_list;
          start;
          C.TVar signatories;
          ret_lambda k_result ]))

(** Lane 90 r10 ITEM 2 (single-needle count), fixed lane 90 r11 B1:
    one walk over a byte haystack computing MEMBERSHIP (0/1) for a
    scalar needle — the fused lowering of [+/] over a one-element
    needle list ([owner] in signatories, then int[]), which sums a
    one-flag vector and is 1 iff the needle is present. No
    needle-list materialization, no outer needle walk; the needle
    rides inline. On a match the accumulator becomes the constant 1
    (later matches keep it 1); on a miss it keeps the incoming
    accumulator — never acc+1, which counted haystack occurrences
    instead of needle presence. The walk still traverses the whole
    haystack, so every fault the nested fold raises fires at the same
    element. The per-element contract is the vector walk's loose
    compare (strict:false): bytewise on the Data cells, with the
    plain-bytes strictness unwrap kept. *)
let count_match_shared ~(elem : byte_elem) () : C.var =
  let key =
    "count1:"
    ^ (match elem with
       | BEHash28 -> "h28"
       | BEPlain -> "plain"
       | BERow -> "row")
  in
  shared_fix key (fun () ->
      let o_self = H.fresh_var "lk_count_self" in
      let o_lst = H.fresh_var "lk_count_lst" in
      let o_acc = H.fresh_var "lk_count_acc" in
      let o_needle = H.fresh_var "lk_count_needle" in
      let o_ret = H.fresh_var "lk_count_ret" in
      let o_empty = H.fresh_var "lk_count_empty" in
      let k_o_empty = H.fresh_cont "lk_count_k_empty" in
      let o_head = H.fresh_var "lk_count_head" in
      let o_tail = H.fresh_var "lk_count_tail" in
      let matched = H.fresh_var "lk_count_match" in
      let k_match = H.fresh_cont "lk_count_k_match" in
      let new_acc = H.fresh_var "lk_count_acc1" in
      let k_add = H.fresh_cont "lk_count_k_add" in
      let one = H.fresh_var "lk_count_one" in
      let zero = H.fresh_var "lk_count_zero" in
      let body =
        let compare =
          match elem with
          | BEHash28 ->
              C.TPrimApp
                (C.PEqualsData, [ C.TVar o_needle; C.TVar o_head ], k_match)
          | BEPlain ->
              let _validated = H.fresh_var "lk_count_bytes" in
              H.bind_primop C.PUnBData [ C.TVar o_head ] _validated
                (C.TPrimApp
                   (C.PEqualsData, [ C.TVar o_needle; C.TVar o_head ], k_match))
          | BERow ->
              invalid_arg
                "locked_surface: single-needle count over a per-row list"
        in
        let inspect =
          H.bind_primop C.PHeadList [ C.TVar o_lst ] o_head compare
        in
        (* Lane 90 r11 B1: membership, not a count — a match sets
           the accumulator to the constant 1 (later matches keep it
           1); only a miss keeps the incoming accumulator. *)
        let on_match =
          C.TIf (C.TVar matched,
            H.bind_primop C.PTailList [ C.TVar o_lst ] o_tail
              (C.TLet (one, C.TValue (C.VInt 1),
                 C.TApp
                   (C.TVar o_self,
                     [ C.TVar o_tail;
                       C.TVar one;
                       C.TVar o_needle;
                       C.TVar o_ret ]))),
            H.bind_primop C.PTailList [ C.TVar o_lst ] o_tail
              (C.TLetCont (k_add, [ new_acc ],
                 C.TApp
                   (C.TVar o_self,
                     [ C.TVar o_tail;
                       C.TVar new_acc;
                       C.TVar o_needle;
                       C.TVar o_ret ]),
                 C.TLet (zero, C.TValue (C.VInt 0),
                   C.TPrimApp
                     (C.PAdd, [ C.TVar o_acc; C.TVar zero ], k_add)))))
        in
        C.TLetCont (k_match, [ matched ], on_match, inspect)
      in
      let walker_body =
        C.TLetCont (k_o_empty, [ o_empty ],
          C.TIf
            ( C.TVar o_empty,
              C.TApp (C.TVar o_ret, [ C.TVar o_acc ]),
              body ),
          C.TPrimApp (C.PNullList, [ C.TVar o_lst ], k_o_empty))
      in
      C.TApp
        (C.TValue (C.VBuiltin "fix"),
          [ lam_nest [ o_self; o_lst; o_acc; o_needle; o_ret ] walker_body ]))

let count_matches_apply ~(elem : byte_elem) ~(needle : C.term)
    ~(lst : C.var) ~(k_out : C.var -> C.term) : C.term =
  let shared = count_match_shared ~elem () in
  let k_result = H.fresh_cont "lk_count_k_out" in
  let result = H.fresh_var "lk_count_result" in
  C.TLetCont (k_result, [ result ], k_out result,
    C.TApp
      ( C.TVar shared,
        [ C.TVar lst;
          C.TValue (C.VInt 0);
          needle;
          ret_lambda k_result ]))

(** Extension F: order normalization. Per-row walks prepend, so a
    materialized walk list runs in reverse walk order; view walks emit
    that order directly (no closing reversal: it only cancelled the
    combinator's opening pass). Every combinator below still opens with a
    reversal pass (reverse-walk-order back to walk order) and folds with
    prepend, so every materialized list runs in reverse walk order
    uniformly and lockstep pairs stay aligned on multi-row inputs (the
    FC04 unrelated-policy leg). No consumer observes absolute order:
    sums, counts and membership fold it away, element-wise and lockstep
    combines are relative, and first[/field[ read datum cells, never
    walk outputs (audit: no corpus program heads or indexes a
    materialized row list). Ledger lists are tiny; the remaining passes
    are linear. *)
let rev_walker_shared () : C.var =
  shared_fix "rev" (fun () ->
      let o_self = H.fresh_var "lk_rev_self" in
      let o_lst = H.fresh_var "lk_rev_lst" in
      let o_acc = H.fresh_var "lk_rev_acc" in
      let o_ret = H.fresh_var "lk_rev_ret" in
      let o_empty = H.fresh_var "lk_rev_empty" in
      let k_o_empty = H.fresh_cont "lk_rev_k_empty" in
      let o_head = H.fresh_var "lk_rev_head" in
      let o_tail = H.fresh_var "lk_rev_tail" in
      let acc1 = H.fresh_var "lk_rev_acc1" in
      let body =
        H.bind_primop C.PHeadList [ C.TVar o_lst ] o_head
          (H.bind_primop C.PMkCons [ C.TVar o_head; C.TVar o_acc ] acc1
             (H.bind_primop C.PTailList [ C.TVar o_lst ] o_tail
                (C.TApp
                   ( C.TVar o_self,
                     [ C.TVar o_tail; C.TVar acc1; C.TVar o_ret ] ))))
      in
      let walker_body =
        C.TLetCont (k_o_empty, [ o_empty ],
          C.TIf
            ( C.TVar o_empty,
              C.TApp (C.TVar o_ret, [ C.TVar o_acc ]),
              body ),
          C.TPrimApp (C.PNullList, [ C.TVar o_lst ], k_o_empty))
      in
      C.TApp
        ( C.TValue (C.VBuiltin "fix"),
          [ lam_nest [ o_self; o_lst; o_acc; o_ret ] walker_body ] ))

let rev_rows ~lst ~k_out =
  let shared = rev_walker_shared () in
  let k_result = H.fresh_cont "lk_rev_k_out" in
  let result = H.fresh_var "lk_rev_result" in
  C.TLetCont (k_result, [ result ], k_out result,
    C.TApp
      ( C.TVar shared,
        [ C.TVar lst; C.TVar (shared_nil ()); ret_lambda k_result ] ))

(** Extension F (r2 lane 90): per-row ledger walks. TxInfo.inputs (field
    0) lists TxIn cells — Constr [TxOutRef; ...] whose TxOutRef (field 0)
    is Constr [txid bytes; index int]. TxInfo.mint (field 4) maps policy
    bytes to (token-name, quantity) maps; rows flatten in map order, the
    outer policy repeated per inner entry. Every projected element
    decodes at its width (unBData/unIData) — a malformed element faults
    the CEK, fail-closed — and each walk validates every row (no early
    exit). Only the projected widths decode: an unread width is ignored
    (the older route's envelope-only strictness). Lists build reversed
    (prepend); sums, counts and lockstep masks do not observe order. *)
let walk_inputs_shared () : C.var =
  shared_fix "walk_inputs" (fun () ->
      let o_self = H.fresh_var "lk_row_self" in
      let o_lst = H.fresh_var "lk_row_lst" in
      let o_acc = H.fresh_var "lk_row_acc" in
      let o_proj = H.fresh_var "lk_row_proj" in
      let o_ret = H.fresh_var "lk_row_ret" in
      let o_empty = H.fresh_var "lk_row_empty" in
      let k_o_empty = H.fresh_cont "lk_row_k_empty" in
      let o_head = H.fresh_var "lk_row_head" in
      let o_tail = H.fresh_var "lk_row_tail" in
      let in_flds = H.fresh_var "lk_row_in_flds" in
      let in_ref = H.fresh_var "lk_row_in_ref" in
      let ref_flds = H.fresh_var "lk_row_ref_flds" in
      let txid_d = H.fresh_var "lk_row_txid" in
      let index_d = H.fresh_var "lk_row_index" in
      let step_elem = H.fresh_var "lk_row_elem" in
      let acc1 = H.fresh_var "lk_row_acc1" in
      (* The per-row continue, as a term: cons the projected cell, tail
         the list, recurse with every walker argument threaded. *)
      let continue_lam =
        lam_nest [ step_elem ]
          (H.bind_primop C.PMkCons [ C.TVar step_elem; C.TVar o_acc ] acc1
             (H.bind_primop C.PTailList [ C.TVar o_lst ] o_tail
                (C.TApp
                   ( C.TVar o_self,
                     [ C.TVar o_tail;
                       C.TVar acc1;
                       C.TVar o_proj;
                       C.TVar o_ret ] ))))
      in
      let body =
        H.bind_primop C.PHeadList [ C.TVar o_lst ] o_head
          (H.unpack_constr_fields o_head in_flds
             (H.access_field_at in_flds 0 in_ref
                (H.unpack_constr_fields in_ref ref_flds
                   (H.access_field_at ref_flds 0 txid_d
                      (H.access_field_at ref_flds 1 index_d
                         (C.TApp
                            ( C.TVar o_proj,
                              [ C.TVar txid_d;
                                C.TVar index_d;
                                continue_lam ] )))))))
      in
      let walker_body =
        C.TLetCont (k_o_empty, [ o_empty ],
          C.TIf
            ( C.TVar o_empty,
              C.TApp (C.TVar o_ret, [ C.TVar o_acc ]),
              body ),
          C.TPrimApp (C.PNullList, [ C.TVar o_lst ], k_o_empty))
      in
      C.TApp
        ( C.TValue (C.VBuiltin "fix"),
          [ lam_nest [ o_self; o_lst; o_acc; o_proj; o_ret ] walker_body ] ))

(** The per-use projection leaf: [validate] decodes the one cell this
    view projects (the fault the unshared walk raised), then jumps to the
    walker's continue with the original cell. [second] selects the second
    row cell (input index, mint quantity); otherwise the first (input
    txid, mint policy). *)
let proj_leaf ~(prefix : string) ~(second : bool)
    ~(validate : C.var -> C.var -> C.term) : C.term =
  let pt = H.fresh_var (prefix ^ "_pt") in
  let pi = H.fresh_var (prefix ^ "_pi") in
  let pk = H.fresh_var (prefix ^ "_pk") in
  lam_nest [ pt; pi; pk ] (validate (if second then pi else pt) pk)

let walk_inputs ~txinfo ~proj ~k_out =
  (* [proj] is the per-use projection leaf ([proj_leaf]): it validates
     the one cell this view projects, then jumps to the walker's
     continue with the original cell — the same primop on the same cell
     the unshared walk ran. The walker's prepend-order list flows to the
     continuation directly: every combinator opens with its own reversal
     pass, so a closing reversal here would only cancel it. *)
  let shared = walk_inputs_shared () in
  let k_result = H.fresh_cont "lk_row_k_out" in
  let result = H.fresh_var "lk_row_result" in
  C.TLetCont (k_result, [ result ],
    k_out result,
    with_tx_field ~txinfo ~idx:Schema.TxInfo.inputs (fun fld_d ->
        let o_lst = H.fresh_var "lk_row_lst" in
        H.bind_primop C.PUnListData [ C.TVar fld_d ] o_lst
          (C.TApp
             ( C.TVar shared,
               [ C.TVar o_lst;
                 C.TVar (shared_nil ());
                 proj;
                 ret_lambda k_result ]))))

let walk_mint_rows_shared () : C.var =
  shared_fix "walk_mint" (fun () ->
      let o_self = H.fresh_var "lk_mrow_self" in
      let o_pairs = H.fresh_var "lk_mrow_pairs" in
      let o_acc = H.fresh_var "lk_mrow_acc" in
      let o_proj = H.fresh_var "lk_mrow_proj" in
      let o_ret = H.fresh_var "lk_mrow_ret" in
      let o_empty = H.fresh_var "lk_mrow_empty" in
      let k_o_empty = H.fresh_cont "lk_mrow_k_empty" in
      let o_head = H.fresh_var "lk_mrow_head" in
      let o_tail = H.fresh_var "lk_mrow_tail" in
      let policy_d = H.fresh_var "lk_mrow_policy" in
      let inner_d = H.fresh_var "lk_mrow_inner" in
      let inner_pairs = H.fresh_var "lk_mrow_inner_pairs" in
      let i_self = H.fresh_var "lk_mrow_i_self" in
      let i_lst = H.fresh_var "lk_mrow_i_lst" in
      let i_acc = H.fresh_var "lk_mrow_i_acc" in
      let i_empty = H.fresh_var "lk_mrow_i_empty" in
      let k_i_empty = H.fresh_cont "lk_mrow_i_k_empty" in
      let i_head = H.fresh_var "lk_mrow_i_head" in
      let i_tail = H.fresh_var "lk_mrow_i_tail" in
      let qty_d = H.fresh_var "lk_mrow_qty" in
      let step_elem = H.fresh_var "lk_mrow_elem" in
      let acc1 = H.fresh_var "lk_mrow_acc1" in
      (* The inner per-row continue, as a term: cons the projected cell,
         tail the inner list, recurse the inner walk. *)
      let inner_continue_lam =
        lam_nest [ step_elem ]
          (H.bind_primop C.PMkCons [ C.TVar step_elem; C.TVar i_acc ] acc1
             (H.bind_primop C.PTailList [ C.TVar i_lst ] i_tail
                (C.TApp (C.TVar i_self, [ C.TVar i_tail; C.TVar acc1 ]))))
      in
      let inner_body =
        H.bind_primop C.PHeadList [ C.TVar i_lst ] i_head
          (H.bind_primop C.PSndPair [ C.TVar i_head ] qty_d
             (C.TApp
                ( C.TVar o_proj,
                  [ C.TVar policy_d; C.TVar qty_d; inner_continue_lam ])))
      in
      let inner_walker_body =
        C.TLetCont (k_i_empty, [ i_empty ],
          C.TIf (C.TVar i_empty,
            (* inner list exhausted: resume the outer walk with the
               accumulated rows, threading every outer argument. *)
            C.TApp
              ( C.TVar o_self,
                [ C.TVar o_tail;
                  C.TVar i_acc;
                  C.TVar o_proj;
                  C.TVar o_ret ] ),
            inner_body),
          C.TPrimApp (C.PNullList, [ C.TVar i_lst ], k_i_empty))
      in
      let inner_fix =
        C.TApp (C.TValue (C.VBuiltin "fix"), [ lam_nest [ i_self; i_lst; i_acc ] inner_walker_body ])
      in
      let outer_body =
        H.bind_primop C.PHeadList [ C.TVar o_pairs ] o_head
          (H.bind_primop C.PTailList [ C.TVar o_pairs ] o_tail
             (H.bind_primop C.PFstPair [ C.TVar o_head ] policy_d
                (H.bind_primop C.PSndPair [ C.TVar o_head ] inner_d
                   (H.bind_primop C.PUnMapData [ C.TVar inner_d ] inner_pairs
                      (C.TApp
                         ( inner_fix,
                           [ C.TVar inner_pairs; C.TVar o_acc ]))))))
      in
      let outer_walker_body =
        C.TLetCont (k_o_empty, [ o_empty ],
          C.TIf
            ( C.TVar o_empty,
              C.TApp (C.TVar o_ret, [ C.TVar o_acc ]),
              outer_body ),
          C.TPrimApp (C.PNullList, [ C.TVar o_pairs ], k_o_empty))
      in
      C.TApp
        ( C.TValue (C.VBuiltin "fix"),
          [ lam_nest [ o_self; o_pairs; o_acc; o_proj; o_ret ] outer_walker_body ] ))

let walk_mint_rows ~txinfo ~proj ~k_out =
  (* [proj] is the per-use projection leaf ([proj_leaf]): it validates
     the one cell this view projects, then jumps to the walker's
     continue with the original cell — the same primop on the same cell
     the unshared walk ran. The walker's prepend-order list flows to the
     continuation directly: every combinator opens with its own reversal
     pass, so a closing reversal here would only cancel it. *)
  let shared = walk_mint_rows_shared () in
  let k_result = H.fresh_cont "lk_mrow_k_out" in
  let result = H.fresh_var "lk_mrow_result" in
  C.TLetCont (k_result, [ result ],
    k_out result,
    with_tx_field ~txinfo ~idx:Schema.TxInfo.mint (fun fld_d ->
        let o_pairs = H.fresh_var "lk_mrow_pairs" in
        H.bind_primop C.PUnMapData [ C.TVar fld_d ] o_pairs
          (C.TApp
             ( C.TVar shared,
               [ C.TVar o_pairs;
                 C.TVar (shared_nil ());
                 proj;
                 ret_lambda k_result ]))))

(** Fusing (lane 90 r9 ITEM 3, FC04 P2): the row-wise mint-asset
    counter. One traversal of the mint map computes BOTH the
    matching-policy row count and the matching quantity sum for one
    policy scalar. Same row opens as [walk_mint_rows] (head, pairs,
    policy/inner reads) and same leaf validates (policy unBData,
    quantity unIData — both fault bare, fail-closed); the policy
    comparison and both accumulations are total, so every row still
    faults exactly on its own malformed cells. *)
let fused_mint_counts_shared () : C.var =
  shared_fix "fused:mint-counts" (fun () ->
      let o_self = H.fresh_var "lk_fmc_self" in
      let o_pairs = H.fresh_var "lk_fmc_pairs" in
      let o_acc_c = H.fresh_var "lk_fmc_acc_c" in
      let o_acc_s = H.fresh_var "lk_fmc_acc_s" in
      let o_pols = H.fresh_var "lk_fmc_pols" in
      let o_ret = H.fresh_var "lk_fmc_ret" in
      let o_empty = H.fresh_var "lk_fmc_empty" in
      let k_o_empty = H.fresh_cont "lk_fmc_k_empty" in
      let o_head = H.fresh_var "lk_fmc_head" in
      let o_tail = H.fresh_var "lk_fmc_tail" in
      let policy_d = H.fresh_var "lk_fmc_policy" in
      let inner_d = H.fresh_var "lk_fmc_inner" in
      let inner_pairs = H.fresh_var "lk_fmc_inner_pairs" in
      let raw_pol = H.fresh_var "lk_fmc_raw_pol" in
      let i_self = H.fresh_var "lk_fmc_i_self" in
      let i_lst = H.fresh_var "lk_fmc_i_lst" in
      let i_acc_c = H.fresh_var "lk_fmc_i_acc_c" in
      let i_acc_s = H.fresh_var "lk_fmc_i_acc_s" in
      let i_empty = H.fresh_var "lk_fmc_i_empty" in
      let k_i_empty = H.fresh_cont "lk_fmc_k_empty" in
      let i_head = H.fresh_var "lk_fmc_i_head" in
      let i_tail = H.fresh_var "lk_fmc_i_tail" in
      let qty_d = H.fresh_var "lk_fmc_qty" in
      let raw_qty = H.fresh_var "lk_fmc_raw_qty" in
      let m = H.fresh_var "lk_fmc_m" in
      let k_m = H.fresh_cont "lk_fmc_k_m" in
      let c1 = H.fresh_var "lk_fmc_c1" in
      let k_c = H.fresh_cont "lk_fmc_k_c" in
      let s1 = H.fresh_var "lk_fmc_s1" in
      let k_s = H.fresh_cont "lk_fmc_k_s" in
      (* One inner (token, quantity) row: validate the quantity, compare
         the outer policy, count and sum on a match. *)
      let inner_next ~acc_c ~acc_s =
        H.bind_primop C.PTailList [ C.TVar i_lst ] i_tail
          (C.TApp
             ( C.TVar i_self,
               [ C.TVar i_tail; C.TVar acc_c; C.TVar acc_s ] ))
      in
      let inner_step =
        H.bind_primop C.PHeadList [ C.TVar i_lst ] i_head
          (H.bind_primop C.PSndPair [ C.TVar i_head ] qty_d
             (H.bind_primop C.PUnIData [ C.TVar qty_d ] raw_qty
                (C.TLetCont (k_m, [ m ],
                   C.TIf
                     ( C.TVar m,
                       C.TLetCont (k_c, [ c1 ],
                         C.TLetCont (k_s, [ s1 ],
                           inner_next ~acc_c:c1 ~acc_s:s1,
                           C.TPrimApp
                             ( C.PAdd,
                               [ C.TVar i_acc_s; C.TVar raw_qty ],
                               k_s )),
                         C.TPrimApp
                           ( C.PAdd,
                             [ C.TVar i_acc_c; C.TValue (C.VInt 1) ],
                             k_c )),
                       inner_next ~acc_c:i_acc_c ~acc_s:i_acc_s),
                   C.TPrimApp
                     ( C.PEqualsData,
                       [ C.TVar policy_d; C.TVar o_pols ],
                       k_m )))))
      in
      let inner_walker_body =
        C.TLetCont (k_i_empty, [ i_empty ],
          C.TIf
            ( C.TVar i_empty,
              C.TApp
                ( C.TVar o_self,
                  [ C.TVar o_tail;
                    C.TVar i_acc_c;
                    C.TVar i_acc_s;
                    C.TVar o_pols;
                    C.TVar o_ret ] ),
              inner_step),
          C.TPrimApp (C.PNullList, [ C.TVar i_lst ], k_i_empty))
      in
      let inner_fix =
        C.TApp
          ( C.TValue (C.VBuiltin "fix"),
            [ lam_nest [ i_self; i_lst; i_acc_c; i_acc_s ] inner_walker_body ] )
      in
      (* One outer (policy, token-map) row: validate the policy, then
         run the inner walk over its tokens. *)
      let outer_step =
        H.bind_primop C.PHeadList [ C.TVar o_pairs ] o_head
          (H.bind_primop C.PTailList [ C.TVar o_pairs ] o_tail
             (H.bind_primop C.PFstPair [ C.TVar o_head ] policy_d
                (H.bind_primop C.PSndPair [ C.TVar o_head ] inner_d
                   (H.bind_primop C.PUnMapData [ C.TVar inner_d ] inner_pairs
                      (* The policy bytes are never read (the row
                         compares the Data cells), but the unwrap must
                         stay bare: the fault is the check (builtin
                         unBData fault, evaluator class). A probe would
                         reclass the reject and grow the bytes. The
                         dead lk_fmc_raw_pol binder is a known r12
                         remainder (see report). *)
                      (H.bind_primop C.PUnBData [ C.TVar policy_d ] raw_pol
                         (C.TApp
                            ( inner_fix,
                              [ C.TVar inner_pairs;
                                C.TVar o_acc_c;
                                C.TVar o_acc_s ] )))))))
      in
      let outer_walker_body =
        C.TLetCont (k_o_empty, [ o_empty ],
          C.TIf
            ( C.TVar o_empty,
              C.TApp (C.TVar o_ret, [ C.TVar o_acc_c; C.TVar o_acc_s ]),
              outer_step),
          C.TPrimApp (C.PNullList, [ C.TVar o_pairs ], k_o_empty))
      in
      C.TApp
        ( C.TValue (C.VBuiltin "fix"),
          [ lam_nest [ o_self; o_pairs; o_acc_c; o_acc_s; o_pols; o_ret ]
              outer_walker_body ] ))


(** Fusing (lane 90 r9 ITEM 3, FC04 P2): per-policy (count, sum)
    lookup/store. Keyed by (txinfo, resolved policy denotation) —
    never colliding with the pure-walk memo — and following the
    [emit_isolated] discipline: a pair bound inside one continuation
    copy is invisible to siblings (a sibling hit would reference
    binders bound only in the first copy). The key itself is
    [fused_policy_key] next to its users (it resolves names through
    the emitter environment, defined below). *)

let lookup_fused_counts (txinfo : C.var) (policy : string) :
    (C.var * C.var) option =
  Hashtbl.find_opt fused_counts (txinfo, policy)

let store_fused_counts (txinfo : C.var) (policy : string)
    (pair : C.var * C.var) : unit =
  Hashtbl.replace fused_counts (txinfo, policy) pair

(** Fusing (lane 90 r9 ITEM 3, FC04 P2): apply the fused mint counter.
    The policy scalar lowers exactly as the [LEqVec] arm lowers it
    (bytes via [emit_as_data]); the continuation receives the bound
    (count, sum) pair. *)
let fused_mint_counts_apply ~(txinfo : C.var) ~(pols : C.term)
    ~(k : C.var -> C.var -> C.term) : C.term =
  let shared = fused_mint_counts_shared () in
  let c = H.fresh_var "lk_fmc_count" in
  let s = H.fresh_var "lk_fmc_sum" in
  with_tx_field ~txinfo ~idx:Schema.TxInfo.mint (fun fld_d ->
      let o_pairs = H.fresh_var "lk_fmc_pairs" in
      H.bind_primop C.PUnMapData [ C.TVar fld_d ] o_pairs
        (C.TApp
           ( C.TVar shared,
             [ C.TVar o_pairs;
               C.TValue (C.VInt 0);
               C.TValue (C.VInt 0);
               pols;
               lam_nest [ c; s ] (k c s) ])))

(** Fusing (lane 90 r9 ITEM 3, FC04 P2): recognize the two fused shapes.
    P2a is [+/] over a single mint-policy [=] leg (the count of matching
    rows); P2b is [+/] over a mint-quantity [where] masked by a
    mint-policy [=] leg (the matching quantity sum). Both take is_eq
    legs only; anything else keeps the materializing path. *)
let fused_mint_policy_of = function
  | LEqVec (LMintPolicy, pols, true, WBytes)
  | LEqVec (pols, LMintPolicy, true, WBytes) ->
      Some pols
  | _ -> None

let fused_mint_counts_args (operand : lexpr) :
    [ `Count of lexpr | `Sum of lexpr ] option =
  match operand with
  | LEqVec (LMintPolicy, pols, true, WBytes)
  | LEqVec (pols, LMintPolicy, true, WBytes) ->
      Some (`Count pols)
  | LWhere (LMintQuantity, mask) -> (
      match fused_mint_policy_of mask with
      | Some pols -> Some (`Sum pols)
      | None -> None)
  | _ -> None


(** Extension F: the element-wise comparison fold. Over the materialized
    row list — reverse-walk-ordered, reversed to walk order first, so the
    output list also runs in reverse walk order like every materialized
    list — each element meets the scalar as Data
    (equalsData): rows and quoted-string, key-hash or declared-field
    scalars all arrive as Data cells. The consed bit is IData 1/0
    (flipped for `<>`). *)
let eq_rows_shared ~(is_eq : bool) () : C.var =
  shared_fix (if is_eq then "eq:eq" else "eq:ne") (fun () ->
      let o_self = H.fresh_var "lk_eq_self" in
      let o_lst = H.fresh_var "lk_eq_lst" in
      let o_acc = H.fresh_var "lk_eq_acc" in
      let o_scalar = H.fresh_var "lk_eq_scalar" in
      let o_ret = H.fresh_var "lk_eq_ret" in
      let o_empty = H.fresh_var "lk_eq_empty" in
      let k_o_empty = H.fresh_cont "lk_eq_k_empty" in
      let o_head = H.fresh_var "lk_eq_head" in
      let o_tail = H.fresh_var "lk_eq_tail" in
      let matched = H.fresh_var "lk_eq_matched" in
      let k_match = H.fresh_cont "lk_eq_k_match" in
      let bit = H.fresh_var "lk_eq_bit" in
      let acc1 = H.fresh_var "lk_eq_acc1" in
      let on_bit n =
        H.bind_primop C.PIData [ C.TValue (C.VInt n) ] bit
          (H.bind_primop C.PMkCons [ C.TVar bit; C.TVar o_acc ] acc1
             (H.bind_primop C.PTailList [ C.TVar o_lst ] o_tail
                (C.TApp
                   ( C.TVar o_self,
                     [ C.TVar o_tail;
                       C.TVar acc1;
                       C.TVar o_scalar;
                       C.TVar o_ret ] ))))
      in
      let body =
        H.bind_primop C.PHeadList [ C.TVar o_lst ] o_head
          (C.TLetCont (k_match, [ matched ],
             C.TIf (C.TVar matched, on_bit (if is_eq then 1 else 0),
               on_bit (if is_eq then 0 else 1)),
             C.TPrimApp
               (C.PEqualsData, [ C.TVar o_head; C.TVar o_scalar ], k_match)))
      in
      let walker_body =
        C.TLetCont (k_o_empty, [ o_empty ],
          C.TIf
            ( C.TVar o_empty,
              C.TApp (C.TVar o_ret, [ C.TVar o_acc ]),
              body ),
          C.TPrimApp (C.PNullList, [ C.TVar o_lst ], k_o_empty))
      in
      C.TApp
        ( C.TValue (C.VBuiltin "fix"),
          [ lam_nest [ o_self; o_lst; o_acc; o_scalar; o_ret ] walker_body ] ))

let eq_rows ~lst ~scalar ~is_eq ~k_out =
  let shared = eq_rows_shared ~is_eq () in
  let k_result = H.fresh_cont "lk_eq_k_out" in
  let result = H.fresh_var "lk_eq_result" in
  C.TLetCont (k_result, [ result ], k_out result,
    rev_rows ~lst ~k_out:(fun rl ->
        C.TApp
          ( C.TVar shared,
            [ C.TVar rl;
              C.TVar (shared_nil ());
              scalar;
              ret_lambda k_result ] )))

(** Extension F: the element-wise conjunction fold. Both sides are
    materialized IData 0/1 lists of the same row domain (the checker only
    fuses element-wise equalities); the walk stops at the shorter side. *)
let and_rows_shared () : C.var =
  shared_fix "and" (fun () ->
      let o_self = H.fresh_var "lk_and_self" in
      let o_a = H.fresh_var "lk_and_a" in
      let o_b = H.fresh_var "lk_and_b" in
      let o_acc = H.fresh_var "lk_and_acc" in
      let o_ret = H.fresh_var "lk_and_ret" in
      let o_empty = H.fresh_var "lk_and_empty" in
      let k_o_empty = H.fresh_cont "lk_and_k_empty" in
      let o_p_empty = H.fresh_var "lk_and_p_empty" in
      let k_p_empty = H.fresh_cont "lk_and_p_k_empty" in
      let ha = H.fresh_var "lk_and_ha" in
      let hb = H.fresh_var "lk_and_hb" in
      let ta = H.fresh_var "lk_and_ta" in
      let tb = H.fresh_var "lk_and_tb" in
      let na = H.fresh_var "lk_and_na" in
      let nb = H.fresh_var "lk_and_nb" in
      let prod = H.fresh_var "lk_and_prod" in
      let bit = H.fresh_var "lk_and_bit" in
      let acc1 = H.fresh_var "lk_and_acc1" in
      let body =
        H.bind_primop C.PHeadList [ C.TVar o_a ] ha
          (H.bind_primop C.PHeadList [ C.TVar o_b ] hb
             (H.bind_primop C.PUnIData [ C.TVar ha ] na
                (H.bind_primop C.PUnIData [ C.TVar hb ] nb
                   (H.bind_primop C.PMul [ C.TVar na; C.TVar nb ] prod
                      (H.bind_primop C.PIData [ C.TVar prod ] bit
                         (H.bind_primop C.PMkCons [ C.TVar bit; C.TVar o_acc ]
                            acc1
                            (H.bind_primop C.PTailList [ C.TVar o_a ] ta
                               (H.bind_primop C.PTailList [ C.TVar o_b ] tb
                                  (C.TApp
                                     ( C.TVar o_self,
                                       [ C.TVar ta;
                                         C.TVar tb;
                                         C.TVar acc1;
                                         C.TVar o_ret ] ))))))))))
      in
      let walker_body =
        C.TLetCont (k_o_empty, [ o_empty ],
          C.TIf
            ( C.TVar o_empty,
              C.TApp (C.TVar o_ret, [ C.TVar o_acc ]),
              C.TLetCont (k_p_empty, [ o_p_empty ],
                C.TIf
                  ( C.TVar o_p_empty,
                    C.TApp (C.TVar o_ret, [ C.TVar o_acc ]),
                    body ),
                C.TPrimApp (C.PNullList, [ C.TVar o_b ], k_p_empty)) ),
          C.TPrimApp (C.PNullList, [ C.TVar o_a ], k_o_empty))
      in
      C.TApp
        ( C.TValue (C.VBuiltin "fix"),
          [ lam_nest [ o_self; o_a; o_b; o_acc; o_ret ] walker_body ] ))

let and_rows ~a ~b ~k_out =
  let shared = and_rows_shared () in
  let k_result = H.fresh_cont "lk_and_k_out" in
  let result = H.fresh_var "lk_and_result" in
  C.TLetCont (k_result, [ result ], k_out result,
    rev_rows ~lst:a ~k_out:(fun ra ->
        rev_rows ~lst:b ~k_out:(fun rb ->
            C.TApp
              ( C.TVar shared,
                [ C.TVar ra;
                  C.TVar rb;
                  C.TVar (shared_nil ());
                  ret_lambda k_result ] ))))

(** Extension F: the masked-selection fold. The quantity list and the
    IData 0/1 mask walk in lockstep; a nonzero mask conses the row's
    quantity cell, a zero mask skips it. The walk stops at the shorter
    side (both sides derive from per-row walks over the same domain). *)
let masked_rows_shared () : C.var =
  shared_fix "msk" (fun () ->
      let o_self = H.fresh_var "lk_msk_self" in
      let o_q = H.fresh_var "lk_msk_q" in
      let o_m = H.fresh_var "lk_msk_m" in
      let o_acc = H.fresh_var "lk_msk_acc" in
      let o_ret = H.fresh_var "lk_msk_ret" in
      let o_empty = H.fresh_var "lk_msk_empty" in
      let k_o_empty = H.fresh_cont "lk_msk_k_empty" in
      let o_p_empty = H.fresh_var "lk_msk_p_empty" in
      let k_p_empty = H.fresh_cont "lk_msk_p_k_empty" in
      let hq = H.fresh_var "lk_msk_hq" in
      let hm = H.fresh_var "lk_msk_hm" in
      let tq = H.fresh_var "lk_msk_tq" in
      let tm = H.fresh_var "lk_msk_tm" in
      let nm = H.fresh_var "lk_msk_nm" in
      let is_zero = H.fresh_var "lk_msk_is_zero" in
      let k_zero = H.fresh_cont "lk_msk_k_zero" in
      let acc1 = H.fresh_var "lk_msk_acc1" in
      let advance next_acc =
        H.bind_primop C.PTailList [ C.TVar o_q ] tq
          (H.bind_primop C.PTailList [ C.TVar o_m ] tm
             (C.TApp
                ( C.TVar o_self,
                  [ C.TVar tq; C.TVar tm; next_acc; C.TVar o_ret ] )))
      in
      let body =
        H.bind_primop C.PHeadList [ C.TVar o_q ] hq
          (H.bind_primop C.PHeadList [ C.TVar o_m ] hm
             (H.bind_primop C.PUnIData [ C.TVar hm ] nm
                (C.TLetCont (k_zero, [ is_zero ],
                   C.TIf (C.TVar is_zero, advance (C.TVar o_acc),
                     H.bind_primop C.PMkCons [ C.TVar hq; C.TVar o_acc ] acc1
                       (advance (C.TVar acc1))),
                   C.TPrimApp
                     (C.PEq, [ C.TVar nm; C.TValue (C.VInt 0) ], k_zero)))))
      in
      let walker_body =
        C.TLetCont (k_o_empty, [ o_empty ],
          C.TIf
            ( C.TVar o_empty,
              C.TApp (C.TVar o_ret, [ C.TVar o_acc ]),
              C.TLetCont (k_p_empty, [ o_p_empty ],
                C.TIf
                  ( C.TVar o_p_empty,
                    C.TApp (C.TVar o_ret, [ C.TVar o_acc ]),
                    body ),
                C.TPrimApp (C.PNullList, [ C.TVar o_m ], k_p_empty)) ),
          C.TPrimApp (C.PNullList, [ C.TVar o_q ], k_o_empty))
      in
      C.TApp
        ( C.TValue (C.VBuiltin "fix"),
          [ lam_nest [ o_self; o_q; o_m; o_acc; o_ret ] walker_body ] ))

let masked_rows ~q ~mask ~k_out =
  let shared = masked_rows_shared () in
  let k_result = H.fresh_cont "lk_msk_k_out" in
  let result = H.fresh_var "lk_msk_result" in
  C.TLetCont (k_result, [ result ], k_out result,
    rev_rows ~lst:q ~k_out:(fun rq ->
        rev_rows ~lst:mask ~k_out:(fun rm ->
            C.TApp
              ( C.TVar shared,
                [ C.TVar rq;
                  C.TVar rm;
                  C.TVar (shared_nil ());
                  ret_lambda k_result ] ))))

(** Fusing (lane 90 r8 ITEM 3): row-wise multi-accumulator walks. Each
    fused skeleton replaces a materializing walk PLUS its combinator folds
    with a single traversal carrying per-leg accumulators: no intermediate
    lists, no rev passes, no eq/and/mask/reduce folds. Per-row opens and
    cell validations are the same primops on the same cells as the
    walks they replace (fail-closed row opens stay); PEqualsData/TIf/PAdd
    are total, so the step adds no new faults. The skeletons are closed
    (lambda calculus over builtins) and float once per program via
    [shared_fix] like every other fragment. Scalar leaves ride as lambda
    arguments, exactly like [o_proj]/[o_ret]. *)
let fused_inputs_match_shared () : C.var =
  shared_fix "fused:in_match" (fun () ->
      let o_self = H.fresh_var "lk_fim_self" in
      let o_lst = H.fresh_var "lk_fim_lst" in
      let o_acc = H.fresh_var "lk_fim_acc" in
      let o_txs = H.fresh_var "lk_fim_txs" in
      let o_ixs = H.fresh_var "lk_fim_ixs" in
      let o_ret = H.fresh_var "lk_fim_ret" in
      let o_empty = H.fresh_var "lk_fim_empty" in
      let k_o_empty = H.fresh_cont "lk_fim_k_empty" in
      let o_head = H.fresh_var "lk_fim_head" in
      let o_tail = H.fresh_var "lk_fim_tail" in
      let in_flds = H.fresh_var "lk_fim_in_flds" in
      let in_ref = H.fresh_var "lk_fim_in_ref" in
      let ref_flds = H.fresh_var "lk_fim_ref_flds" in
      let txid_d = H.fresh_var "lk_fim_txid" in
      let index_d = H.fresh_var "lk_fim_index" in
      let raw_tx = H.fresh_var "lk_fim_raw_tx" in
      let raw_ix = H.fresh_var "lk_fim_raw_ix" in
      let m1 = H.fresh_var "lk_fim_m1" in
      let k_m1 = H.fresh_cont "lk_fim_k_m1" in
      let m2 = H.fresh_var "lk_fim_m2" in
      let k_m2 = H.fresh_cont "lk_fim_k_m2" in
      let acc1 = H.fresh_var "lk_fim_acc1" in
      let k_add = H.fresh_cont "lk_fim_k_add" in
      (* Same row opens as [walk_inputs]: head, unpack TxIn, read the
         outref, unpack it, read txid + index. Same validates as the tx
         and ix leaves (unBData/unIData fault bare, fail-closed). The
         tail is bound once per row: every comparison below is total
         (PEqualsData, TIf, PAdd), so evaluation order against the tail
         is unobservable and every row still faults exactly on its own
         malformed cells. *)
      let next ~acc =
        C.TApp
          ( C.TVar o_self,
            [ C.TVar o_tail;
              C.TVar acc;
              C.TVar o_txs;
              C.TVar o_ixs;
              C.TVar o_ret ] )
      in
      (* Txid matched: check the index; count the row or skip it. *)
      let count_row =
        let count =
          C.TLetCont (k_add, [ acc1 ],
            next ~acc:acc1,
            C.TPrimApp
              (C.PAdd, [ C.TVar o_acc; C.TValue (C.VInt 1) ], k_add ))
        in
        C.TLetCont (k_m2, [ m2 ],
          C.TIf (C.TVar m2, count, next ~acc:o_acc),
          C.TPrimApp
            (C.PEqualsData, [ C.TVar index_d; C.TVar o_ixs ], k_m2 ))
      in
      let step =
        H.bind_primop C.PHeadList [ C.TVar o_lst ] o_head
          (H.unpack_constr_fields o_head in_flds
             (H.access_field_at in_flds 0 in_ref
                (H.unpack_constr_fields in_ref ref_flds
                   (H.access_field_at ref_flds 0 txid_d
                      (H.access_field_at ref_flds 1 index_d
                         (* The txid/index values are never read, but the
                            validates stay bare unwraps: the faults are
                            the checks (builtin unBData/unIData faults,
                            evaluator class). Probes would reclass the
                            rejects and grow the bytes. The dead
                            lk_fim_raw_* binders are a known r12
                            remainder (see report). *)
                         (H.bind_primop C.PUnBData [ C.TVar txid_d ] raw_tx
                            (H.bind_primop C.PUnIData [ C.TVar index_d ]
                               raw_ix
                               (H.bind_primop C.PTailList [ C.TVar o_lst ]
                                  o_tail
                                  (C.TLetCont (k_m1, [ m1 ],
                                     C.TIf
                                       ( C.TVar m1,
                                         count_row,
                                         next ~acc:o_acc ),
                                     C.TPrimApp
                                       ( C.PEqualsData,
                                         [ C.TVar txid_d; C.TVar o_txs ],
                                         k_m1 )))))))))))
      in
      let walker_body =
        C.TLetCont (k_o_empty, [ o_empty ],
          C.TIf
            ( C.TVar o_empty,
              C.TApp (C.TVar o_ret, [ C.TVar o_acc ]),
              step ),
          C.TPrimApp (C.PNullList, [ C.TVar o_lst ], k_o_empty))
      in
      C.TApp
        ( C.TValue (C.VBuiltin "fix"),
          [ lam_nest [ o_self; o_lst; o_acc; o_txs; o_ixs; o_ret ]
              walker_body ] ))

(** Fusing (lane 90 r9 ITEM 3, FC04 P1): recognize [+/] over an
    element-wise [&] of an inputs-txid [=] leg and an inputs-index [=]
    leg (either order), both [=] ([is_eq] true). Anything else —
    [<>] legs, other widths, names around the walks, a third leg —
    keeps the materializing path byte-identical. *)
let fused_inputs_match_args (a : lexpr) (b : lexpr) : (lexpr * lexpr) option
    =
  let leg = function
    | LEqVec (LInputsTxid, s, true, WBytes)
    | LEqVec (s, LInputsTxid, true, WBytes) ->
        Some (`Txid, s)
    | LEqVec (LInputsIndex, s, true, WInt)
    | LEqVec (s, LInputsIndex, true, WInt) ->
        Some (`Index, s)
    | _ -> None
  in
  match (leg a, leg b) with
  | Some (`Txid, txs), Some (`Index, ixs)
  | Some (`Index, ixs), Some (`Txid, txs) ->
      Some (txs, ixs)
  | _ -> None

(** Fusing (lane 90 r9 ITEM 3, FC04 P1): apply the fused inputs-match
    walk to TxInfo.inputs. The scalar leaves lower exactly as the
    [LEqVec] arms lower them (bytes via [emit_as_data], integers via
    [emit_as_int] wrapped to Data); the result is the integer match
    count for the reduce continuation. *)
let fused_inputs_match_apply ~(txinfo : C.var) ~(txs : C.term)
    ~(ixs : C.term) ~(k : C.var -> C.term) : C.term =
  let shared = fused_inputs_match_shared () in
  let k_result = H.fresh_cont "lk_fim_k_out" in
  let result = H.fresh_var "lk_fim_result" in
  C.TLetCont (k_result, [ result ], k result,
    with_tx_field ~txinfo ~idx:Schema.TxInfo.inputs (fun fld_d ->
        let o_lst = H.fresh_var "lk_fim_lst" in
        H.bind_primop C.PUnListData [ C.TVar fld_d ] o_lst
          (C.TApp
             ( C.TVar shared,
               [ C.TVar o_lst;
                 C.TValue (C.VInt 0);
                 txs;
                 ixs;
                 ret_lambda k_result ] ))))

(** Extension F: the four per-row view materializers. A view read twice
    in one straight-line nest (FC04's mint-policy list: the asset count
    leg and the where mask leg) reuses the first materialized list
    instead of walking again: [shared_views] is keyed by (txinfo, kind)
    and scoped by [emit_isolated], so a hit always dominates its use. *)
let memo_view ~(txinfo : C.var) ~(kind : view_kind)
    ~(build : (C.var -> C.term) -> C.term) ~(k_out : C.var -> C.term) :
    C.term =
  match lookup_shared_view txinfo kind with
  | Some v -> k_out v
  | None ->
      build (fun v ->
          store_shared_view txinfo kind v;
          k_out v)

let inputs_txid_list ~txinfo ~k_out =
  memo_view ~txinfo ~kind:VTxid
    ~build:(fun k ->
      let raw = H.fresh_var "lk_row_tx_raw" in
      let leaf =
        proj_leaf ~prefix:"lk_row_tx" ~second:false
          ~validate:(fun cell k ->
            H.bind_primop C.PUnBData [ C.TVar cell ] raw
              (C.TApp (C.TVar k, [ C.TVar cell ])))
      in
      walk_inputs ~txinfo ~proj:leaf ~k_out:k)
    ~k_out

let inputs_index_list ~txinfo ~k_out =
  memo_view ~txinfo ~kind:VIndex
    ~build:(fun k ->
      let raw = H.fresh_var "lk_row_ix_raw" in
      let leaf =
        proj_leaf ~prefix:"lk_row_ix" ~second:true
          ~validate:(fun cell k ->
            H.bind_primop C.PUnIData [ C.TVar cell ] raw
              (C.TApp (C.TVar k, [ C.TVar cell ])))
      in
      walk_inputs ~txinfo ~proj:leaf ~k_out:k)
    ~k_out

let mint_policy_list ~txinfo ~k_out =
  memo_view ~txinfo ~kind:VPolicy
    ~build:(fun k ->
      let raw = H.fresh_var "lk_mrow_pol_raw" in
      let leaf =
        proj_leaf ~prefix:"lk_mrow_pol" ~second:false
          ~validate:(fun cell k ->
            H.bind_primop C.PUnBData [ C.TVar cell ] raw
              (C.TApp (C.TVar k, [ C.TVar cell ])))
      in
      walk_mint_rows ~txinfo ~proj:leaf ~k_out:k)
    ~k_out

let mint_quantity_list ~txinfo ~k_out =
  memo_view ~txinfo ~kind:VQuantity
    ~build:(fun k ->
      let raw = H.fresh_var "lk_mrow_qty_raw" in
      let leaf =
        proj_leaf ~prefix:"lk_mrow_qty" ~second:true
          ~validate:(fun cell k ->
            H.bind_primop C.PUnIData [ C.TVar cell ] raw
              (C.TApp (C.TVar k, [ C.TVar cell ])))
      in
      walk_mint_rows ~txinfo ~proj:leaf ~k_out:k)
    ~k_out

(** Extension A (r2 lane 90; r3 B6 per-output fix under user decision
    2026-11-14 "Every output counts"): the outputs paid-to sum. The
    outputs form a list, not a set: identical outputs are distinct UTxOs
    and both pay, so every matching output contributes (the lane-97
    paid-sum fix to the shared walks; the locked fold is Karda-local and
    is fixed the same way — the old seen-list + PEqualsData dedup is
    gone). A fix over the outputs Data list threads an integer
    accumulator only. Per output: TxOut must be Constr 0 (else a
    located-shaped error); its Address must be Constr 0; credential tag
    0 yields the hash bytes, tag 1 (script) yields empty bytes, anything
    else errors — so a script output never matches (the canonical
    None-semantics, bytewise). The lovelace walk sums the ("","")
    entries and skips native assets; absent reads 0 (the KRD-20 value
    law). No arity is checked on TxOut/Address — the older walk heads
    fields 0/1 without one, and the same contexts must read the same
    way. *)
let paid_to_shared () : C.var =
  shared_fix "paid" (fun () ->
      let r_out =
        "karda locked surface: paid-to output is not a TxOut (Constr 0)"
      in
      let r_addr =
        "karda locked surface: paid-to address is not Constr 0"
      in
      let r_cred =
        "karda locked surface: paid-to credential tag is not 0 (pubkey) or 1 (script)"
      in
      let self = H.fresh_var "lk_paid_self" in
      let xs = H.fresh_var "lk_paid_xs" in
      let acc = H.fresh_var "lk_paid_acc" in
      let o_key = H.fresh_var "lk_paid_key" in
      let o_ed = H.fresh_var "lk_paid_ed" in
      let o_ret = H.fresh_var "lk_paid_ret" in
      let hd = H.fresh_var "lk_paid_hd" in
      let tl = H.fresh_var "lk_paid_tl" in
      let k_null = H.fresh_cont "lk_paid_k_null" in
      let is_empty = H.fresh_var "lk_paid_empty" in
      let cred_b = H.fresh_var "lk_paid_cred" in
      let lov = H.fresh_var "lk_paid_lov" in
      let acc2 = H.fresh_var "lk_paid_acc2" in
      (* The lovelace of one output value: the ("","") entry, native assets
         skipped, absent reading 0. *)
      let lovelace_of val_var k_lov_term =
        let pairs_v = H.fresh_var "lk_paid_pairs" in
        C.TLet (lov,
          H.value_of_asset_lookup ~policy_data_term:(C.TVar o_ed)
            ~name_data_term:(C.TVar o_ed)
            (H.bind_primop C.PUnMapData [ C.TVar val_var ] pairs_v
               (C.TVar pairs_v)),
          k_lov_term)
      in
      (* Per-output projection: head output Data validates with (cred_b,
         val_d) in scope, or fails closed on a wrong tag. The credential
         match runs BEFORE the lovelace lookup (lane 90 r10 ITEM 2): the
         older route filters on the credential and sums only matches, so
         a malformed value under a non-matching credential is skipped,
         not a fault. k_hit receives the lovelace var; k_miss advances
         unchanged. *)
      let project o_var ~(k_hit : C.var -> C.term) ~(k_miss : C.term) =
        let matched = H.fresh_var "lk_paid_match" in
        let o_pair = H.fresh_var "lk_paid_opair" in
        let o_tag = H.fresh_var "lk_paid_otag" in
        let o_flds = H.fresh_var "lk_paid_oflds" in
        let o_ok = H.fresh_var "lk_paid_ook" in
        let addr_d = H.fresh_var "lk_paid_addrd" in
        let rest_o = H.fresh_var "lk_paid_resto" in
        let val_d = H.fresh_var "lk_paid_vald" in
        let a_pair = H.fresh_var "lk_paid_apair" in
        let a_tag = H.fresh_var "lk_paid_atag" in
        let a_flds = H.fresh_var "lk_paid_aflds" in
        let a_ok = H.fresh_var "lk_paid_aok" in
        let cred_d = H.fresh_var "lk_paid_credd" in
        let c_pair = H.fresh_var "lk_paid_cpair" in
        let c_tag = H.fresh_var "lk_paid_ctag" in
        let c_flds = H.fresh_var "lk_paid_cflds" in
        let is_pub = H.fresh_var "lk_paid_ispub" in
        let is_script = H.fresh_var "lk_paid_isscript" in
        H.bind_primop C.PUnConstrData [ C.TVar o_var ] o_pair
          (H.bind_primop C.PFstPair [ C.TVar o_pair ] o_tag
            (H.bind_primop C.PEq [ C.TVar o_tag; C.TValue (C.VInt 0) ] o_ok
              (C.TIf (C.TVar o_ok,
                 H.bind_primop C.PSndPair [ C.TVar o_pair ] o_flds
                   (H.bind_primop C.PHeadList [ C.TVar o_flds ] addr_d
                     (H.bind_primop C.PTailList [ C.TVar o_flds ] rest_o
                       (H.bind_primop C.PHeadList [ C.TVar rest_o ] val_d
                         (H.bind_primop C.PUnConstrData [ C.TVar addr_d ] a_pair
                           (H.bind_primop C.PFstPair [ C.TVar a_pair ] a_tag
                             (H.bind_primop C.PEq [ C.TVar a_tag; C.TValue (C.VInt 0) ] a_ok
                               (C.TIf (C.TVar a_ok,
                                  H.bind_primop C.PSndPair [ C.TVar a_pair ] a_flds
                                    (H.bind_primop C.PHeadList [ C.TVar a_flds ] cred_d
                                      (H.bind_primop C.PUnConstrData [ C.TVar cred_d ] c_pair
                                        (H.bind_primop C.PFstPair [ C.TVar c_pair ] c_tag
                                          (H.bind_primop C.PSndPair [ C.TVar c_pair ] c_flds
                                            (H.bind_primop C.PEq [ C.TVar c_tag; C.TValue (C.VInt 0) ] is_pub
                                              (C.TIf (C.TVar is_pub,
                                                 H.bind_primop C.PHeadList [ C.TVar c_flds ] cred_d
                                                   (H.bind_primop C.PUnBData [ C.TVar cred_d ] cred_b
                                                     (H.bind_primop C.PEqualsByteString
                                                        [ C.TVar cred_b; C.TVar o_key ]
                                                        matched
                                                        (C.TIf (C.TVar matched,
                                                           lovelace_of val_d
                                                             (k_hit lov),
                                                           k_miss)))),
                                                 H.bind_primop C.PEq [ C.TVar c_tag; C.TValue (C.VInt 1) ] is_script
                                                   (C.TIf (C.TVar is_script,
                                                      k_miss,
                                                      C.TError r_cred))))))))),
                                  C.TError r_addr)))))))),
                 C.TError r_out))))
      in
      (* Every output counts (user decision 2026-11-14): no dedup — each
         head output is projected and, on credential match, added. Skip
         paths (non-matching credential) advance with acc unchanged. *)
      let step =
        project hd
          ~k_hit:(fun lov ->
            H.bind_primop C.PAdd [ C.TVar acc; C.TVar lov ] acc2
              (C.TApp
                 ( C.TVar self,
                   [ C.TVar tl;
                     C.TVar acc2;
                     C.TVar o_key;
                     C.TVar o_ed;
                     C.TVar o_ret ] )))
          ~k_miss:
            (C.TApp
               ( C.TVar self,
                 [ C.TVar tl;
                   C.TVar acc;
                   C.TVar o_key;
                   C.TVar o_ed;
                   C.TVar o_ret ] ))
      in
      let walker_body =
        C.TLetCont (k_null, [ is_empty ],
          C.TIf
            ( C.TVar is_empty,
              C.TApp (C.TVar o_ret, [ C.TVar acc ]),
              H.bind_primop C.PHeadList [ C.TVar xs ] hd
                (H.bind_primop C.PTailList [ C.TVar xs ] tl step) ),
          C.TPrimApp (C.PNullList, [ C.TVar xs ], k_null))
      in
      C.TApp
        ( C.TValue (C.VBuiltin "fix"),
          [ lam_nest [ self; xs; acc; o_key; o_ed; o_ret ] walker_body ] ))

let paid_to_fold ~(txinfo : C.var) ~(key_b : C.var)
    ~(k_out : C.var -> C.term) : C.term =
  let r_list = "karda locked surface: tx outputs are not a list" in
  let shared = paid_to_shared () in
  let k_result = H.fresh_cont "lk_paid_k_result" in
  let result = H.fresh_var "lk_paid_result" in
  let outs = H.fresh_var "lk_paid_outs" in
  let empty_bs = H.fresh_var "lk_paid_empty_bs" in
  let ed = H.fresh_var "lk_paid_ed" in
  C.TLetCont (k_result, [ result ], k_out result,
    H.bind_primop C.PBData
      [ C.TValue (C.VByteString (Bytes.of_string "")) ] empty_bs
      (C.TLet (ed, C.TVar empty_bs,
         with_tx_field ~txinfo ~idx:Schema.TxInfo.outputs (fun fld_d ->
             (if ledger_on () && keep_kind () then
                expect_data_kind ~cell:fld_d ~want:2 ~reject:r_list
                  ~unwrapped:outs
              else fun body ->
                H.bind_primop C.PUnListData [ C.TVar fld_d ] outs body)
               (C.TApp
                  ( C.TVar shared,
                    [ C.TVar outs;
                      C.TValue (C.VInt 0);
                      C.TVar key_b;
                      C.TVar ed;
                      ret_lambda k_result ]))))))

(* ------------------------------------------------------------------ *)
(* CPS lowering: expressions                                           *)
(* ------------------------------------------------------------------ *)

(** The lowering environment: names bound to (variable, representation). *)
type lenv = (string * C.var * repr) list

let env_var (env : lenv) (name : string) : C.var =
  match List.find_opt (fun (n, _, _) -> n = name) env with
  | Some (_, v, _) -> v
  | None -> invalid_arg ("locked_surface: unbound name " ^ name)

let env_repr (env : lenv) (name : string) : repr =
  match List.find_opt (fun (n, _, _) -> n = name) env with
  | Some (_, _, r) -> r
  | None -> invalid_arg ("locked_surface: unbound name " ^ name)

(** Fusing (lane 90 r9 ITEM 3, FC04 P2): the memo key is the policy's
    resolved DENOTATION (lane 90 r14 B1: the r12b key marshalled the
    raw lexpr, so a policy expression containing a name rebound one
    level down — or a helper lambda parameter at a second call site —
    hit the first leg's memo and the second leg read the first leg's
    walk). Every [LName] resolves through the current environment to
    the [C.var] it denotes: rebinding shadows the env entry with a
    fresh var, so two legs share a walk only when they provably read
    the same bound value (CPS bindings are immutable: the same var is
    the same value). A name with no env entry yields [None] and the
    leg walks per use — never a wrong share. Payloads are
    length-prefixed atoms, so distinct denotations key distinctly. *)
let rec fused_policy_key (env : lenv) : lexpr -> string option =
  let atom (t : string) (payload : string) : string =
    t ^ string_of_int (String.length payload) ^ ":" ^ payload
  in
  let children (t : string) (flags : string) (subs : lexpr list) :
      string option =
    let rec go (acc : string) = function
      | [] -> Some (atom t (atom "flags" flags ^ acc))
      | sub :: rest -> (
          match fused_policy_key env sub with
          | None -> None
          | Some s -> go (acc ^ s) rest)
    in
    go "" subs
  in
  let byte_elem_tag = function
    | BEHash28 -> "H"
    | BEPlain -> "P"
    | BERow -> "R"
  in
  let int_cmp_tag = function
    | IGe -> "ge"
    | IGt -> "gt"
    | ILt -> "lt"
    | ILe -> "le"
    | IEq -> "eq"
  in
  function
  | LBool b -> Some (atom "bool" (if b then "1" else "0"))
  | LInt z -> Some (atom "int" (Z.to_string z))
  | LBytes b -> Some (atom "bytes" (Bytes.to_string b))
  | LName n -> (
      match List.find_opt (fun (m, _, _) -> String.equal m n) env with
      | Some (_, v, _) -> Some (atom "var" v)
      | None -> None)
  | LTxSignatories -> Some (atom "sig" "")
  | LValidityFrom -> Some (atom "from" "")
  | LValidityTo -> Some (atom "to" "")
  | LMintAsset b -> Some (atom "mintasset" (Bytes.to_string b))
  | LMintCountAt -> Some (atom "mintcountat" "")
  | LMintCount -> Some (atom "mintcount" "")
  | LPaidTo key -> children "paidto" "" [ key ]
  | LIn (a, b, elem) -> children "in" (byte_elem_tag elem) [ a; b ]
  | LInVec (a, b, elem) -> children "invec" (byte_elem_tag elem) [ a; b ]
  | LInputsTxid -> Some (atom "itxid" "")
  | LInputsIndex -> Some (atom "iindex" "")
  | LMintPolicy -> Some (atom "mpolicy" "")
  | LMintQuantity -> Some (atom "mquantity" "")
  | LEqVec (a, b, is_eq, w) ->
      let wtag = match w with WBytes -> "b" | WInt -> "i" in
      children "eqvec" ((if is_eq then "1" else "0") ^ wtag) [ a; b ]
  | LAndVec (a, b) -> children "andvec" "" [ a; b ]
  | LWhere (a, b) -> children "where" "" [ a; b ]
  | LBytesList (elems, elem) ->
      children "byteslist" (byte_elem_tag elem) elems
  | LCmpInt (cmp, a, b) -> children "cmp" (int_cmp_tag cmp) [ a; b ]
  | LEqBytes (a, b) -> children "eqbytes" "" [ a; b ]
  | LNeBytes (a, b) -> children "nebytes" "" [ a; b ]
  | LEqBool (a, b) -> children "eqbool" "" [ a; b ]
  | LNeBool (a, b) -> children "nebool" "" [ a; b ]
  | LAnd (a, b) -> children "and" "" [ a; b ]
  | LOr (a, b) -> children "or" "" [ a; b ]
  | LAdd (a, b) -> children "add" "" [ a; b ]
  | LMul (a, b) -> children "mul" "" [ a; b ]
  | LSumVec a -> children "sumvec" "" [ a ]
  | LAllVec a -> children "allvec" "" [ a ]
  | LNot a -> children "not" "" [ a ]
  | LConstrTag a -> children "ctag" "" [ a ]
  | LConstrFields a -> children "cfields" "" [ a ]
  | LCount a -> children "count" "" [ a ]
  | LDataKind a -> children "datakind" "" [ a ]
  | LFirst a -> children "first" "" [ a ]
  | LField (a, i) -> children "field" (string_of_int i) [ a ]
  | LCast r -> (
      match fused_policy_key env r.csubject with
      | None -> None
      | Some s ->
          Some
            (atom "cast"
               (atom "flags"
                  (Marshal.to_string
                     ( r.ctag,
                       r.carity,
                       r.cspelling,
                       r.cctx,
                       r.cshapes,
                       r.cledger,
                       r.cnarrow )
                     [])
               ^ s)))
  | LNominalField (a, i) -> children "nfield" (string_of_int i) [ a ]
  | LByteLen a -> children "bytelen" "" [ a ]
  | LByteAt (a, b) -> children "byteat" "" [ a; b ]
  | LByteSlice (a, b, c) -> children "byteslice" "" [ a; b; c ]
  | LByteConcat (a, b) -> children "byteconcat" "" [ a; b ]
  | LSha256 a -> children "sha256" "" [ a ]
  | LSha3_256 a -> children "sha3_256" "" [ a ]
  | LByteInt a -> children "byteint" "" [ a ]

(** Primitive application whose result continues through [k]. *)
let prim_k (prim : C.primop) (args : C.term list) ~(k : C.var -> C.term) :
    C.term =
  let kr = H.fresh_cont "lk_prim" in
  let result = H.fresh_var "lk_prim" in
  C.TLetCont (kr, [ result ], k result, C.TPrimApp (prim, args, kr))

let bool_const_term (b : bool) ~(k : C.var -> C.term) : C.term =
  let v = H.fresh_var "lk_bool" in
  C.TLet (v, C.TValue (C.VBool b), k v)

(** [a OP b] over integer values, in PLt/PLte/PEq operand order. *)
let int_cmp_k (op : int_cmp) (a : C.var) (b : C.var)
    ~(k : C.var -> C.term) : C.term =
  let prim, operands =
    match op with
    | IGe -> (C.PLte, [ C.TVar b; C.TVar a ])
    | IGt -> (C.PLt, [ C.TVar b; C.TVar a ])
    | ILe -> (C.PLte, [ C.TVar a; C.TVar b ])
    | ILt -> (C.PLt, [ C.TVar a; C.TVar b ])
    | IEq -> (C.PEq, [ C.TVar a; C.TVar b ])
  in
  prim_k prim operands ~k

(** The infinite-bound arms of a validity fence: the UPPER endpoint makes
    every fence FALSE (the T-K fail-closed law — the comparison result,
    never an error and never a wall-clock read); the LOWER endpoint rejects
    on access (KRD-06/KRD-09). *)
let fence_infinite ~(upper : bool) ~(k : C.var -> C.term) : C.term =
  if upper then bool_const_term false ~k
  else
    C.TError "karda locked surface: the validity lower bound is infinite"

(** The [count] prim: length of an untagged Data list (empty counts 0;
    the null check lives inside the walker body). *)
let list_length_shared () : C.var =
  shared_fix "len" (fun () ->
      let self = H.fresh_var "lk_len_self" in
      let cur = H.fresh_var "lk_len_lst" in
      let acc = H.fresh_var "lk_len_acc" in
      let ret = H.fresh_var "lk_len_ret" in
      let is_empty = H.fresh_var "lk_len_empty" in
      let k_empty = H.fresh_cont "lk_len_k_empty" in
      let tail = H.fresh_var "lk_len_tail" in
      let next = H.fresh_var "lk_len_next" in
      let k_add = H.fresh_cont "lk_len_k_add" in
      let one = H.fresh_var "lk_len_one" in
      let step =
        H.bind_primop C.PTailList [ C.TVar cur ] tail
          (C.TLet (one, C.TValue (C.VInt 1),
             C.TLetCont (k_add, [ next ],
               C.TApp
                 ( C.TVar self,
                   [ C.TVar tail; C.TVar next; C.TVar ret ] ),
               C.TPrimApp (C.PAdd, [ C.TVar acc; C.TVar one ], k_add))))
      in
      let walker_body =
        C.TLetCont (k_empty, [ is_empty ],
          C.TIf
            ( C.TVar is_empty,
              C.TApp (C.TVar ret, [ C.TVar acc ]),
              step ),
          C.TPrimApp (C.PNullList, [ C.TVar cur ], k_empty))
      in
      C.TApp
        ( C.TValue (C.VBuiltin "fix"),
          [ lam_nest [ self; cur; acc; ret ] walker_body ] ))

let list_length ~(lst : C.var) ~(k : C.var -> C.term) : C.term =
  let shared = list_length_shared () in
  let k_out = H.fresh_cont "lk_len_k_out" in
  let result = H.fresh_var "lk_len_result" in
  C.TLetCont (k_out, [ result ], k result,
    C.TApp
      ( C.TVar shared,
        [ C.TVar lst; C.TValue (C.VInt 0); ret_lambda k_out ] ))

(** Unwrap a cell that has no opening yet. [guard] inserts [chooseData]
    and rejects through the error term. A raw field read leaves the
    builtin fault, which is that path's previous behaviour. The tag and
    the field list are kept either way. (r12b: the unguarded arm is
    restored — the guarded form reclasses builtin faults to error
    terms and grows every open; the dead lk_open_tag remainder is
    known, see report. First-touch field reads still extract
    minimally in [project_field].) *)
let open_cell ~(cell : C.var) ?(reject : string = "") ~(guard : bool)
    (k : opening -> C.term) : C.term =
  match lookup_opening cell with
  | Some o -> k o
  | None ->
      let pair = H.fresh_var "lk_open_pair" in
      let tag = H.fresh_var "lk_open_tag" in
      let flds = H.fresh_var "lk_open_flds" in
      let body =
        store_opening cell
          { o_tag = tag;
            o_tag_const = None;
            o_fields = flds;
            o_arity = None;
            o_slots = [];
            o_shaped = false };
        k (Option.get (lookup_opening cell))
      in
      (* B1: the bare unwrap is built only on the unguarded arm — hoisting
         it would allocate three primop continuations (and shift fresh
         numbering) on the guarded arm that discards it. *)
      if guard then
        expect_data_kind ~cell ~want:0 ~reject ~unwrapped:pair
          (H.bind_primop C.PFstPair [ C.TVar pair ] tag
             (H.bind_primop C.PSndPair [ C.TVar pair ] flds body))
      else
        H.bind_primop C.PUnConstrData [ C.TVar cell ] pair
          (H.bind_primop C.PFstPair [ C.TVar pair ] tag
             (H.bind_primop C.PSndPair [ C.TVar pair ] flds body))

(** One field of an opened cell. The first read heads it and keeps the
    variable; a later read of the same index reuses that variable.
    (r12b: minimal extraction is reverted — skipping the stored
    opening duplicates one unConstr+access per later reader and grew
    FC02; the dead lk_open_tag on tag-never-compared opens is a known
    r12 remainder, see report.) *)
let project_field ~(cell : C.var) ~(idx : int) (k : C.var -> C.term) : C.term =
  let use (o : opening) =
    match List.assoc_opt idx o.o_slots with
    | Some var -> k var
    | None ->
        let var = H.fresh_var "lk_proj" in
        H.access_field_at o.o_fields idx var
          (store_opening cell
             { o with o_slots = merge_slots o.o_slots [ (idx, var) ] };
           k var)
  in
  open_cell ~cell ~guard:false use

let bind_shared_txfields ~(txinfo : C.var) ~(counts : (int * int) list)
    (k : unit -> C.term) : C.term =
  (* Bind each repeatedly-read TxInfo field once, right after the
     arity check (whose [needed] walk validated the shape), and record
     the variable program-wide: every later [with_tx_field] for the
     same (var, idx) reuses it instead of re-extracting per isolated
     copy. Only idxs read at least twice float (a singleton would be a
     dead-or-duplicate bind); the [counts] walk mirrors the emitter's
     flag skips, so every floated field is referenced. Uses the same
     bare unwrap the inline path emits. *)
  let repeated =
    List.sort_uniq compare
      (List.fold_left
         (fun acc (idx, n) -> if n >= 2 then idx :: acc else acc)
         [] counts)
  in
  let rec loop = function
    | [] -> k ()
    | idx :: rest ->
        (* [project_field] emits the same bare unwrap the inline path
           uses (no kind probe; use sites keep their own), and primes
           the openings memo as a side benefit: later same-cell opens
           reuse the tag/fields binders instead of unwrapping again. *)
        project_field ~cell:txinfo ~idx (fun v ->
            store_shared_txfield txinfo idx v;
            loop rest)
  in
  loop repeated

(** Explicit cast of a kind-checked cell.

    An unopened cell is [chooseData] constructor, then one [unConstrData].
    One null-proven walk checks the tag, the field count and each field's
    Data kind. [None] counts a field and does not check its kind. Every
    field is headed on that walk and kept beside the original cell. A cell
    opened earlier reuses its tag and field list: the cast still checks
    the tag, the count and the shapes, and it does not unwrap again.
    Success continues with the original cell. *)
let emit_shaped_cast ~(d : C.var) ~(ctag : int) ~(cspelling : string)
    ~(cshapes : shape_kind option list) ~(cledger : bool)
    (k : C.var -> C.term) : C.term =
  let not_constr =
    Printf.sprintf
      "karda cast: the cell is not a %s (expected a constructor)" cspelling
  in
  let tag_message =
    Printf.sprintf
      "karda cast: the cell is not a %s (expected Constr tag %d)"
      cspelling ctag
  in
  let arity = List.length cshapes in
  let arity_message =
    Printf.sprintf
      "karda cast: the cell is not a %s (expected exactly %d fields)"
      cspelling arity
  in
  let kind_tag = function
    | Shape_bytes | Shape_bytes28 -> 4
    | Shape_int -> 3
  in
  let kind_word = function
    | Shape_bytes -> "bytes"
    | Shape_int -> "an integer"
    | Shape_bytes28 -> "a 28-byte key hash"
  in
  (* [keep] false returns [body]. The default builds the old chooseData. *)
  (* [expect_tag_keep] checks the Data kind tag and runs [body] on a
     match, else [reject]. It is used only where the probe statically
     stays (the forced shapes, whose [keep] is always true), so no drop
     is possible here and no unwrap is emitted: the continuation reads
     the cell exactly as before. *)
  let expect_tag_keep ~(cell : C.var) ~(want : int) ~(reject : string)
      (body : C.term) : C.term =
    prim_k C.PChooseData
      [ C.TVar cell;
        C.TValue (C.VInt 0); C.TValue (C.VInt 1); C.TValue (C.VInt 2);
        C.TValue (C.VInt 3); C.TValue (C.VInt 4); C.TValue (C.VInt 5) ]
      ~k:(fun got ->
        prim_k C.PEq [ C.TVar got; C.TValue (C.VInt want) ]
          ~k:(fun ok -> C.TIf (C.TVar ok, body, C.TError reject)))
  in
  (* [expect_tag_strict] is the droppable tag probe. B1 structural rule:
     the helper binds the matching strict unwrap itself, to the
     caller-supplied [unwrapped] variable, on every path — the named
     check wraps that same binding, and the drop path emits it bare.
     The continuation uses [unwrapped] instead of unwrapping the cell
     again, so there is exactly one faulting operation. *)
  let expect_tag_strict ~(cell : C.var) ~(want : int) ~(reject : string)
      ~(keep : bool) ~(unwrapped : C.var) (body : C.term) : C.term =
    let emit () =
      H.bind_primop (unwrap_of_want want) [ C.TVar cell ] unwrapped body
    in
    if keep then
      prim_k C.PChooseData
        [ C.TVar cell;
          C.TValue (C.VInt 0); C.TValue (C.VInt 1); C.TValue (C.VInt 2);
          C.TValue (C.VInt 3); C.TValue (C.VInt 4); C.TValue (C.VInt 5) ]
        ~k:(fun got ->
          prim_k C.PEq [ C.TVar got; C.TValue (C.VInt want) ]
            ~k:(fun ok -> C.TIf (C.TVar ok, emit (), C.TError reject)))
    else emit ()
  in
  let finish ~(tag_var : C.var) ~(fields : C.var) (slots : (int * C.var) list)
      : C.term =
    (* A purpose decoder whose tag test was skipped did not prove the tag.
       Lane 57: purpose-tag off skips the test the same way purpose off
       does. *)
    let remembered =
      if
        (purpose_on () && purpose_tag_on ())
        || not (purpose_decoder cledger cspelling)
      then Some ctag
      else None
    in
    store_opening d
      { o_tag = tag_var;
        o_tag_const = remembered;
        o_fields = fields;
        o_arity = Some arity;
        o_slots = slots;
        o_shaped = true };
    k d
  in
  (* Lane 57: scriptinfo-payload off drops the arity null-tests on
     purpose-script casts (other casts keep them). Heads fault on
     short lists, so malformed inputs still fail; long lists are
     tolerated while the class is off. *)
  let si_shapes =
    (not (purpose_decoder cledger cspelling)) || si_payload_on ()
  in
  let rec walk ~(tag_var : C.var) ~(fields : C.var) (current : C.var)
      (shapes : shape_kind option list) (index : int)
      (slots : (int * C.var) list) : C.term =
    let is_null = H.fresh_var "lk_shape_null" in
    match shapes with
    | [] ->
        if si_shapes then
          H.bind_primop C.PNullList [ C.TVar current ] is_null
            (C.TIf
               ( C.TVar is_null,
                 finish ~tag_var ~fields slots,
                 C.TError arity_message ))
        else finish ~tag_var ~fields slots
    | kind :: rest ->
        let continue head slots_here =
          let tail = H.fresh_var "lk_shape_tail" in
          let after =
            H.bind_primop C.PTailList [ C.TVar current ] tail
              (walk ~tag_var ~fields tail rest (index + 1) slots_here)
          in
          match kind with
          | None -> after
          | Some sk ->
              let reject =
                Printf.sprintf
                  "karda cast: the cell is not a %s (field %d expected %s)"
                  cspelling index (kind_word sk)
              in
              (* Bytes are proven before the length read. A key hash is
                 that proof plus the declared width, in this same step.
                 B1: the droppable shapes take their unwrap from the
                 helper ([expect_tag_strict] binds it to the
                 caller-supplied variable); the forced shapes keep the
                 probe with no following unwrap. Either way there is
                 exactly one faulting operation. *)
              (match sk with
              | Shape_bytes28 ->
                  let raw = H.fresh_var "lk_b28" in
                  let len = H.fresh_var "lk_b28n" in
                  let fit = H.fresh_var "lk_b28ok" in
                  expect_tag_strict ~cell:head ~want:(kind_tag sk) ~reject
                    ~keep:(keep_kind ()) ~unwrapped:raw
                    (H.bind_primop C.PLengthOfByteString [ C.TVar raw ] len
                       (H.bind_primop
                          C.PEq
                          [ C.TVar len;
                            C.TValue (C.VInt Locked_prim.pub_key_hash_bytes) ]
                          fit
                          (C.TIf (C.TVar fit, after, C.TError reject))))
              | Shape_int when not cledger ->
                  (* Non-ledger integer: the unwrap is the check and its
                     value is unused. The branch is static per compile:
                     keep the probe, or emit the bare forced unwrap —
                     exactly one faulting operation either way, and no
                     unwrap on the named path. (r12b: the probe-always
                     form is reverted — it reclassed evaluator faults
                     to error terms (D2) and grew the bytes; the dead
                     lk_shape_int binder is a known r12 remainder, see
                     report.) *)
                  if keep_kind () then
                    expect_tag_keep ~cell:head ~want:(kind_tag sk) ~reject
                      after
                  else
                    let unwrapped = H.fresh_var "lk_shape_int" in
                    H.bind_primop C.PUnIData [ C.TVar head ] unwrapped after
              | _ ->
                  (* Forced shapes (plain bytes, ledger integers): the
                     probe stays and no unwrap follows. *)
                  expect_tag_keep ~cell:head ~want:(kind_tag sk) ~reject after)
        in
        let step =
          match List.assoc_opt index slots with
          | Some head -> continue head slots
          (* r12b: the tail-only skip is reverted — later readers
             re-extract through their own projections and grew FC02;
             the dead lk_shape_head on unchecked uncached fields is a
             known r12 remainder, see report. *)
          | None ->
              let head = H.fresh_var "lk_shape_head" in
              H.bind_primop C.PHeadList [ C.TVar current ] head
                (continue head (merge_slots slots [ (index, head) ]))
        in
        if si_shapes then
          H.bind_primop C.PNullList [ C.TVar current ] is_null
            (C.TIf (C.TVar is_null, C.TError arity_message, step))
        else step
  in
  let prove ~(tag_var : C.var) ~(tag_const : int option) ~(fields : C.var)
      ~(slots : (int * C.var) list) : C.term =
    let body = walk ~tag_var ~fields fields cshapes 0 slots in
    match tag_const with
    | Some known when known = ctag -> body
    | Some _ -> C.TError tag_message
    | None ->
        if
          (purpose_on () && purpose_tag_on ())
          || not (purpose_decoder cledger cspelling)
        then
          prim_k C.PEq [ C.TVar tag_var; C.TValue (C.VInt ctag) ]
            ~k:(fun ok -> C.TIf (C.TVar ok, body, C.TError tag_message))
        else body
  in
  match lookup_opening d with
  | Some o ->
      prove ~tag_var:o.o_tag ~tag_const:o.o_tag_const ~fields:o.o_fields
        ~slots:o.o_slots
  | None ->
      let pair = H.fresh_var "lk_cast_pair" in
      let tag = H.fresh_var "lk_cast_tag" in
      let flds = H.fresh_var "lk_cast_flds" in
      expect_tag_strict ~cell:d ~want:0 ~reject:not_constr
        ~keep:(keep_kind ()) ~unwrapped:pair
        (H.bind_primop C.PFstPair [ C.TVar pair ] tag
           (H.bind_primop C.PSndPair [ C.TVar pair ] flds
              (prove ~tag_var:tag ~tag_const:None ~fields:flds ~slots:[])))

(** Expression lowering (CPS): each node takes its value to [k]. The
    validity endpoints walk TxInfo.valid_range → Interval → Bound →
    Extended Finite with the closure adjustment (KRD-06/KRD-09/T-K);
    lower-view bad bounds reject, upper-view infinite bounds fence. *)
let rec emit_expr ~(path : string) ~(env : lenv)
    ~(txinfo : C.var) ~(own_policy : C.var option) ~(k : C.var -> C.term)
    (e : lexpr) : C.term =
  match e with
  | LBool b -> bool_const_term b ~k
  | LInt n ->
      let v = H.fresh_var "lk_int" in
      C.TLet (v, C.TValue (C.VInteger n), k v)
  | LBytes bytes ->
      let v = H.fresh_var "lk_bytes" in
      H.bind_primop C.PBData [ C.TValue (C.VByteString bytes) ] v (k v)
  | LName name -> k (env_var env name)
  | LTxSignatories -> signatories_list ~txinfo ~k
  | LInputsTxid -> inputs_txid_list ~txinfo ~k_out:k
  | LInputsIndex -> inputs_index_list ~txinfo ~k_out:k
  | LMintPolicy -> mint_policy_list ~txinfo ~k_out:k
  | LMintQuantity -> mint_quantity_list ~txinfo ~k_out:k
  | LWhere (qlist, mask) ->
      emit_as_list ~path ~env ~txinfo ~own_policy qlist ~k:(fun q ->
          emit_as_list ~path ~env ~txinfo ~own_policy mask ~k:(fun m ->
              masked_rows ~q ~mask:m ~k_out:k))
  | LEqVec (list_side, scalar, is_eq, width) ->
      let with_scalar_data k =
        match width with
        | WBytes ->
            emit_as_data ~path ~env ~txinfo ~own_policy scalar ~k:(fun sd ->
                k (C.TVar sd))
        | WInt ->
            emit_as_int ~path ~env ~txinfo ~own_policy scalar ~k:(fun si ->
                let d = H.fresh_var "lk_eq_scalar" in
                H.bind_primop C.PIData [ C.TVar si ] d (k (C.TVar d)))
      in
      emit_as_list ~path ~env ~txinfo ~own_policy list_side ~k:(fun lst ->
          with_scalar_data (fun sd -> eq_rows ~lst ~scalar:sd ~is_eq ~k_out:k))
  | LAndVec (a, b) ->
      emit_as_list ~path ~env ~txinfo ~own_policy a ~k:(fun la ->
          emit_as_list ~path ~env ~txinfo ~own_policy b ~k:(fun lb ->
              and_rows ~a:la ~b:lb ~k_out:k))
  | LValidityFrom ->
      validity_endpoint ~upper:false ~txinfo
        ~finite:k
        ~infinite:(fun () ->
          C.TError
            "karda locked surface: the validity lower bound is infinite")
  | LValidityTo ->
      (* Outside a direct fence comparison the infinite-upper corner has no
         readable value: fail closed on access (never a sentinel). *)
      validity_endpoint ~upper:true ~txinfo
        ~finite:k
        ~infinite:(fun () ->
          C.TError
            "karda locked surface: the validity upper bound is infinite")
  | LMintAsset tn -> (
      (* The minted quantity of one token under the context-derived own
         policy id (FAM-2): tx.mint (TxInfo field 4) is the nested
         Map CurrencySymbol (Map TokenName Integer); the two-level
         value_of_asset_lookup reads the matched amount and ABSENT ASSETS
         READ 0 (the KRD-20 value law).  own_policy arrives pre-derived
         (a Data bytestring) whenever the checker saw a mint view. *)
      match own_policy with
      | None -> invalid_arg "locked_surface: mint view without the derived own policy id"
      | Some own -> (
          let name_d = H.fresh_var "lk_mint_name" in
          let mint_pairs = H.fresh_var "lk_mint_pairs" in
          let amt = H.fresh_var "lk_mint_amt" in
          H.bind_primop C.PBData [ C.TValue (C.VByteString tn) ] name_d
            (with_tx_field ~txinfo ~idx:Schema.TxInfo.mint (fun mint_d ->
                C.TLet (amt,
                    H.value_of_asset_lookup ~policy_data_term:(C.TVar own)
                      ~name_data_term:(C.TVar name_d)
                      (H.bind_primop C.PUnMapData [ C.TVar mint_d ] mint_pairs
                         (C.TVar mint_pairs)),
                    k amt)))))
  | LMintCountAt -> (
      (* The per-policy mint census (R4MV): the distinct token names the
         mint map carries under the context-derived own policy id
         (FAM-2); an absent policy reads 0.  Complete two-level walk —
         the same walker the checked route and the cabol probes use. *)
      match own_policy with
      | None ->
          invalid_arg
            "locked_surface: mint census without the derived own policy id"
      | Some own -> (
          let mint_pairs = H.fresh_var "lk_mcnt_pairs" in
          let cnt = H.fresh_var "lk_mcnt" in
          with_tx_field ~txinfo ~idx:Schema.TxInfo.mint (fun mint_d ->
              C.TLet (cnt,
                  H.count_mint_assets_under_policy_pairs ~prefix:"lk_mcnt"
                    (H.bind_primop C.PUnMapData [ C.TVar mint_d ] mint_pairs
                       (C.TVar mint_pairs))
                    ~policy_data_term:(C.TVar own),
                  k cnt))))
  | LPaidTo key ->
      (* Extension A: the lovelace sum over distinct outputs whose payment
         credential is the key (S1 Set-parity). The key evaluates to Data
         and unwraps to raw bytes once; script outputs contribute nothing
         but still join the seen-list. *)
      emit_as_data ~path ~env ~txinfo ~own_policy key ~k:(fun kd ->
          let kb = H.fresh_var "lk_paid_key" in
          H.bind_primop C.PUnBData [ C.TVar kd ] kb
            (paid_to_fold ~txinfo ~key_b:kb
               ~k_out:(fun total ->
                 let v = H.fresh_var "lk_paid_int" in
                 C.TLet (v, C.TVar total, k v))))
  | LMintCount ->
      (* The whole-mint census (R4MV): the number of distinct (policy,
         token) assets the whole mint map carries; an absent mint reads 0. *)
      let mint_pairs = H.fresh_var "lk_mall_pairs" in
      let cnt = H.fresh_var "lk_mall" in
      with_tx_field ~txinfo ~idx:Schema.TxInfo.mint (fun mint_d ->
          C.TLet (cnt,
              H.count_mint_assets_pairs ~prefix:"lk_mall"
                (H.bind_primop C.PUnMapData [ C.TVar mint_d ] mint_pairs
                   (C.TVar mint_pairs)),
              k cnt))
  | LBytesList _ as l ->
      (* A literal in general expression position lowers through the list
         consult (its repr is the untagged RList, like the signatories
         view). *)
      emit_as_list ~path ~env ~txinfo ~own_policy l ~k
  | LIn (needle, list_side, elem) ->
      (* Scalar membership walks strict: a key list enforces KRD-10
         element shape (membership-elem, boundary-strict pins). *)
      emit_as_data ~path ~env ~txinfo ~own_policy needle
        ~k:(fun nd ->
          emit_as_list ~path ~env ~txinfo ~own_policy list_side
            ~k:(fun lst ->
              scalar_membership ~elem ~needle:(C.TVar nd) ~lst ~strict:true
                ~k_found:(fun found -> k found)))
  | LInVec (needles, list_side, elem) ->
      (* A bare membership vector is not a reduction: it keeps the count
         fold.  [&/] and [+/] pass their own [sum] from [emit_reduce]. *)
      emit_membership_vector ~path ~env ~txinfo ~own_policy ~sum:true
        ~elem needles list_side ~k
  | LSumVec operand ->
      emit_reduce ~path ~env ~txinfo ~own_policy ~sum:true operand ~k
  | LAllVec operand ->
      emit_reduce ~path ~env ~txinfo ~own_policy ~sum:false operand ~k
  | LAnd (left, right) ->
      (* A single term-level thunk carries the result: the rest of the
         program is bound once, not once per branch (the unjoined shape
         rebuilt the continuation in both arms, multiplying every
         downstream walker per conjunction -- the same disease the
         singleton-count join next to emit_cmp_int cures). A term-level
         [TLet] + [TApp] is used, not a [TLetCont] join: codegen
         deliberately un-shares natural multi-use continuations, while
         term lambdas applied at multiple sites are respected exactly
         like the existing shared walker fragments. The thunk is a
         value; each application runs the already-built downstream at
         the taken arm, so evaluation counts and order are untouched. *)
      emit_expr ~path ~env ~txinfo ~own_policy left ~k:(fun lv ->
          let j = H.fresh_var "lk_and_join" in
          let result = H.fresh_var "lk_and_res" in
          let join_body = emit_isolated (fun () -> k result) in
          C.TLet (j, lam_nest [ result ] join_body,
            C.TIf (C.TVar lv,
              emit_isolated (fun () ->
                  emit_expr ~path ~env ~txinfo ~own_policy right
                    ~k:(fun rv -> C.TApp (C.TVar j, [ C.TVar rv ]))),
              emit_isolated (fun () ->
                  bool_const_term false
                    ~k:(fun fv -> C.TApp (C.TVar j, [ C.TVar fv ]))))))
  | LOr (left, right) ->
      (* Term-level thunk like [LAnd]: the rest of the program is bound
         once, not once per branch. [bool_const_term] is pure (a [TLet]
         over a boolean literal), so discharging through the thunk is
         evaluation-identical; only the continuation copy is saved. *)
      emit_expr ~path ~env ~txinfo ~own_policy left ~k:(fun lv ->
          let j = H.fresh_var "lk_or_join" in
          let result = H.fresh_var "lk_or_res" in
          let join_body = emit_isolated (fun () -> k result) in
          C.TLet (j, lam_nest [ result ] join_body,
            C.TIf (C.TVar lv,
              emit_isolated (fun () ->
                  bool_const_term true ~k:(fun tv ->
                      C.TApp (C.TVar j, [ C.TVar tv ]))),
              emit_isolated (fun () ->
                  emit_expr ~path ~env ~txinfo ~own_policy right
                    ~k:(fun rv -> C.TApp (C.TVar j, [ C.TVar rv ]))))))
  | LNot operand ->
      (* Term-level thunk like [LAnd]: both constant arms discharge
         through one bound continuation instead of rebuilding it. *)
      emit_expr ~path ~env ~txinfo ~own_policy operand ~k:(fun ov ->
          let j = H.fresh_var "lk_not_join" in
          let result = H.fresh_var "lk_not_res" in
          let join_body = emit_isolated (fun () -> k result) in
          C.TLet (j, lam_nest [ result ] join_body,
            C.TIf (C.TVar ov,
              emit_isolated (fun () ->
                  bool_const_term false ~k:(fun fv ->
                      C.TApp (C.TVar j, [ C.TVar fv ]))),
              emit_isolated (fun () ->
                  bool_const_term true ~k:(fun tv ->
                      C.TApp (C.TVar j, [ C.TVar tv ]))))))
  | LEqBool (left, right) ->
      (* Term-level thunk like [LAnd]: three continuation copies (the
         taken arm plus both constant arms) become three applications
         of one bound continuation. *)
      emit_expr ~path ~env ~txinfo ~own_policy left ~k:(fun lv ->
          emit_expr ~path ~env ~txinfo ~own_policy right ~k:(fun rv ->
              let j = H.fresh_var "lk_eqb_join" in
              let result = H.fresh_var "lk_eqb_res" in
              let join_body = emit_isolated (fun () -> k result) in
              C.TLet (j, lam_nest [ result ] join_body,
                C.TIf (C.TVar lv,
                  emit_isolated (fun () ->
                      C.TApp (C.TVar j, [ C.TVar rv ])),
                  C.TIf (C.TVar rv,
                    emit_isolated (fun () ->
                        bool_const_term false ~k:(fun fv ->
                            C.TApp (C.TVar j, [ C.TVar fv ]))),
                    emit_isolated (fun () ->
                        bool_const_term true ~k:(fun tv ->
                            C.TApp (C.TVar j, [ C.TVar tv ]))))))))
  | LNeBool (left, right) ->
      emit_expr ~path ~env ~txinfo ~own_policy
        (LNot (LEqBool (left, right)))
        ~k
  | LEqBytes (left, right) ->
      emit_as_data ~path ~env ~txinfo ~own_policy left ~k:(fun lv ->
          emit_as_data ~path ~env ~txinfo ~own_policy right
            ~k:(fun rv ->
              prim_k C.PEqualsData [ C.TVar lv; C.TVar rv ] ~k))
  | LNeBytes (left, right) ->
      emit_expr ~path ~env ~txinfo ~own_policy
        (LNot (LEqBytes (left, right)))
        ~k
  | LAdd (left, right) ->
      emit_as_int ~path ~env ~txinfo ~own_policy left ~k:(fun lv ->
          emit_as_int ~path ~env ~txinfo ~own_policy right
            ~k:(fun rv -> prim_k C.PAdd [ C.TVar lv; C.TVar rv ] ~k))
  | LMul (left, right) ->
      (* B4: integer multiplication lowers through the multiplyInteger
         builtin, like addition through addInteger. *)
      emit_as_int ~path ~env ~txinfo ~own_policy left ~k:(fun lv ->
          emit_as_int ~path ~env ~txinfo ~own_policy right
            ~k:(fun rv -> prim_k C.PMul [ C.TVar lv; C.TVar rv ] ~k))
  | LCmpInt (op, left, right) ->
      emit_cmp_int ~path ~env ~txinfo ~own_policy op left right ~k
  | LConstrTag subject ->
      emit_as_data ~path ~env ~txinfo ~own_policy subject
        ~k:(fun d ->
          open_cell ~cell:d ~guard:true
            ~reject:"karda locked surface: constrTag expects a constructor"
            (fun o -> k o.o_tag))
  | LDataKind subject ->
      (* B3: the chooseData kind code (0 constr, 1 map, 2 list, 3 int,
         4 bytes), as a raw integer for [LCmpInt]. The probe stays
         wherever the enclosing (ledger-context-gated) require stays. *)
      emit_as_data ~path ~env ~txinfo ~own_policy subject
        ~k:(fun d ->
          prim_k C.PChooseData
            [ C.TVar d;
              C.TValue (C.VInt 0);
              C.TValue (C.VInt 1);
              C.TValue (C.VInt 2);
              C.TValue (C.VInt 3);
              C.TValue (C.VInt 4);
              C.TValue (C.VInt 5) ]
            ~k)
  | LConstrFields subject ->
      emit_as_data ~path ~env ~txinfo ~own_policy subject
        ~k:(fun d ->
          open_cell ~cell:d ~guard:true
            ~reject:"karda locked surface: constrFields expects a constructor"
            (fun o -> k o.o_fields))
  | LCount subject ->
      emit_as_list ~path ~env ~txinfo ~own_policy subject
        ~k:(fun lst -> list_length ~lst ~k)
  | LFirst subject ->
      emit_as_list ~path ~env ~txinfo ~own_policy subject
        ~k:(fun lst ->
          let head = H.fresh_var "lk_first" in
          H.bind_primop C.PHeadList [ C.TVar lst ] head (k head))
  | LCast { ctag; carity; cspelling; csubject; cctx = _; cshapes; cledger;
            cnarrow = _ }
    ->
      (* Every cast is the total walk: [chooseData], the constructor tag,
         and a null-proven field count. [None] counts a field and does not
         check its kind. A declared kind is checked in that same walk.
         Ledger-context off skips only a ledger-decoder cast. *)
      if List.length cshapes <> carity then
        invalid_arg "locked_surface: cast shape list does not match the arity";
      emit_as_data ~path ~env ~txinfo ~own_policy csubject
        ~k:(fun d ->
          if (not (ledger_on ())) && cledger then k d
          else emit_shaped_cast ~d ~ctag ~cspelling ~cshapes ~cledger k)
  | LNominalField (subject, idx) ->
      emit_as_data ~path ~env ~txinfo ~own_policy subject
        ~k:(fun d -> project_field ~cell:d ~idx k)
  | LField (subject, idx) ->
      (* 3G: positional subset projection. Same unvalidated decode as a
         nominal read ([open_cell] with no guard: any tag, any arity at
         least idx+1); out-of-range and non-Constr cells fault exactly
         like the older route's per-field reads. Key lists, nominal
         records and unnarrowed script info never reach here: the
         checker refuses them, so the FAM-2 key walk stays the only
         reader of signatories. *)
      emit_as_data ~path ~env ~txinfo ~own_policy subject
        ~k:(fun d -> project_field ~cell:d ~idx k)
  | LByteLen operand ->
      emit_as_rawbytes ~path ~env ~txinfo ~own_policy operand
        ~k:(fun xb -> prim_k C.PLengthOfByteString [ C.TVar xb ] ~k)
  | LByteAt (operand, index) ->
      emit_as_rawbytes ~path ~env ~txinfo ~own_policy operand
        ~k:(fun xb ->
          emit_as_int ~path ~env ~txinfo ~own_policy index
            ~k:(fun ib ->
              prim_k C.PIndexByteString [ C.TVar xb; C.TVar ib ] ~k))
  | LByteSlice (operand, from_, to_) ->
      (* The Aiken-corpus reading [from,to): SliceByteString spells
         (start, LENGTH, bytes), so the length is the runtime difference
         to−from. Out-of-range corners are the builtin's own law,
         take-after-drop (verified against the pinned pluc: a negative
         start drops nothing, a negative length takes nothing, an
         over-long take clamps to the operand) — the same definition
         the checker ([Locked_check.slice_result_len]) and the closed
         folder ([Locked_program.r1_slice]) evaluate. *)
      emit_as_rawbytes ~path ~env ~txinfo ~own_policy operand
        ~k:(fun xb ->
          emit_as_int ~path ~env ~txinfo ~own_policy from_
            ~k:(fun fb ->
              emit_as_int ~path ~env ~txinfo ~own_policy to_
                ~k:(fun tb ->
                  prim_k C.PSub [ C.TVar tb; C.TVar fb ] ~k:(fun len ->
                    prim_k
                      C.PSliceByteString
                      [ C.TVar fb; C.TVar len; C.TVar xb ]
                      ~k))))
  | LByteConcat (left, right) ->
      emit_as_rawbytes ~path ~env ~txinfo ~own_policy left
        ~k:(fun lb ->
          emit_as_rawbytes ~path ~env ~txinfo ~own_policy right
            ~k:(fun rb ->
              prim_k C.PAppendByteString [ C.TVar lb; C.TVar rb ] ~k))
  | LSha256 operand ->
      (* Extension B: the UPLC sha2_256 builtin over the raw operand
         bytes; the 32-byte digest materializes raw (repr RBytes). The
         prim_k rest jumps to the fresh continuation (never a bare
         value rest — lane 90 r2 3A). *)
      emit_as_rawbytes ~path ~env ~txinfo ~own_policy operand
        ~k:(fun xb -> prim_k C.PSha256 [ C.TVar xb ] ~k)
  | LSha3_256 operand ->
      (* Lane 90 r37 (review r36 B4, CU-022): the UPLC sha3_256 builtin
         over the raw operand bytes — the same shape as sha256, with
         the FIPS-202 digest. *)
      emit_as_rawbytes ~path ~env ~txinfo ~own_policy operand
        ~k:(fun xb -> prim_k C.PSha3_256 [ C.TVar xb ] ~k)
  | LByteInt operand ->
      (* Big-endian unsigned decode: ByteStringToInteger(bigEndian, bytes)
         with the flag pinned TRUE — the corpus's decode legs
         (to_int_big_endian, the 16:32 expiry decode) are big-endian. *)
      emit_as_rawbytes ~path ~env ~txinfo ~own_policy operand
        ~k:(fun xb ->
          prim_k
            C.PByteStringToInteger
            [ C.TValue (C.VBool true); C.TVar xb ]
            ~k)

(** Integer-width comparison emission.  A direct validity fence keeps the
    T-K corner laws: an infinite UPPER bound makes every fence FALSE (the
    comparison result, not an error); an infinite LOWER bound rejects on
    access (KRD-06).  Operands normalize to integer values. *)
and emit_cmp_int ~(path : string) ~(env : lenv)
    ~(txinfo : C.var) ~(own_policy : C.var option) (op : int_cmp)
    (left : lexpr) (right : lexpr) ~(k : C.var -> C.term) : C.term =
  let is_validity = function
    | LValidityFrom | LValidityTo -> true
    | _ -> false
  in
  (* A [count = 1] test needs no fixpoint walk: a list is a singleton iff
     it is non-empty with an empty tail. The verdict matches the general
     count on every list (empty and multi-element both fail the equality;
     a non-list faults the nullList probe either way), and the enclosing
     require keeps its message, so the named check where it is kept is
     unchanged. Only the equality with the literal one fuses; every other
     count comparison keeps the general walk. The fusion fires only where
     the O3 backend realizes its saving (the D2 bit is set exactly at
     O3): below O3 the general walk is byte-stable, so -O0/-O1/-O2
     artifacts — and their fees — cannot move. *)
  let fuse_singleton_count () =
    Cabol_common.Check_policy.d2_on !active_policy
  in
  let singleton_subject =
    if not (fuse_singleton_count ()) then None
    else
      match op, left, right with
      | IEq, LCount subject, LInt one when Z.equal one Z.one -> Some subject
      | IEq, LInt one, LCount subject when Z.equal one Z.one -> Some subject
      | _ -> None
  in
  (* Lane 90 r10 ITEM 2 (exact small-count): [n = count l] for 2 <= n <=
     8 needs no fixpoint walk: probe the spine directly — a null-guarded
     tail per level, then a final null. Each tail runs only on a proven
     non-empty list, so a short list reads FALSE exactly where the length
     walk returns a smaller count; a non-list faults in the shared list
     normalization first, as with the walk. Fires only where the D2 bit
     is set (O3/default), mirroring the singleton: -O1 keeps the walk,
     byte-stable. Fires only inside a user [require] ([in_user_require]):
     adapter checks and dispatch arities keep the walk (Aiken parity). *)
  let exact_small_count =
    if not (fuse_singleton_count ()) then None
    else if not !in_user_require then None
    else
      let small = function
        | LInt n when Z.fits_int n ->
            let i = Z.to_int n in
            if 2 <= i && i <= 8 then Some i else None
        | _ -> None
      in
      match op, left, right with
      | IEq, LCount subject, n -> (
          match small n with
          | Some i -> Some (subject, i)
          | None -> None)
      | IEq, n, LCount subject -> (
          match small n with
          | Some i -> Some (subject, i)
          | None -> None)
      | _ -> None
  in
  match is_validity left, is_validity right with
  | true, false ->
      let upper = (left = LValidityTo) in
      emit_as_int ~path ~env ~txinfo ~own_policy right
        ~k:(fun bound ->
          validity_endpoint ~upper ~txinfo
            ~finite:(fun endpoint -> int_cmp_k op endpoint bound ~k)
            ~infinite:(fun () -> fence_infinite ~upper ~k))
  | false, true ->
      let upper = (right = LValidityTo) in
      emit_as_int ~path ~env ~txinfo ~own_policy left
        ~k:(fun bound ->
          validity_endpoint ~upper ~txinfo
            ~finite:(fun endpoint -> int_cmp_k op bound endpoint ~k)
            ~infinite:(fun () -> fence_infinite ~upper ~k))
  | false, false -> (
      match singleton_subject with
      | Some subject ->
          (* A single join continuation carries the result: the rest of the
             program is bound once, not once per branch (the unjoined shape
             tripled the continuation and grew -O1 artifacts). *)
          emit_as_list ~path ~env ~txinfo ~own_policy subject
            ~k:(fun lst ->
              let is_empty = H.fresh_var "lk_sg_empty" in
              let tail = H.fresh_var "lk_sg_tail" in
              let tail_empty = H.fresh_var "lk_sg_tail_empty" in
              let result = H.fresh_var "lk_sg_result" in
              let k_join = H.fresh_cont "lk_sg_join" in
              C.TLetCont (k_join, [ result ], k result,
                H.bind_primop C.PNullList [ C.TVar lst ] is_empty
                  (C.TIf
                     ( C.TVar is_empty,
                       C.TContApp (k_join, [ C.TValue (C.VBool false) ]),
                       H.bind_primop C.PTailList [ C.TVar lst ] tail
                         (H.bind_primop C.PNullList [ C.TVar tail ]
                            tail_empty
                            (C.TIf
                               ( C.TVar tail_empty,
                                 C.TContApp
                                   (k_join, [ C.TValue (C.VBool true) ]),
                                 C.TContApp
                                   (k_join, [ C.TValue (C.VBool false) ])
                               )))))))
      | None -> (
          match exact_small_count with
          | Some (subject, n) ->
              (* The null-guarded spine probe through one join: short
                 lists read FALSE at the first empty level (or past it),
                 exactly-n reads TRUE at the final null. *)
              emit_as_list ~path ~env ~txinfo ~own_policy subject
                ~k:(fun lst ->
                  let result = H.fresh_var "lk_exact_result" in
                  let k_join = H.fresh_cont "lk_exact_join" in
                  let rec probe i cur =
                    let is_empty = H.fresh_var "lk_exact_empty" in
                    H.bind_primop C.PNullList [ C.TVar cur ] is_empty
                      (C.TIf
                         ( C.TVar is_empty,
                           C.TContApp
                             (k_join, [ C.TValue (C.VBool (i = n)) ]),
                           (if i = n then
                              C.TContApp
                                (k_join, [ C.TValue (C.VBool false) ])
                            else
                              let tail = H.fresh_var "lk_exact_tail" in
                              H.bind_primop C.PTailList [ C.TVar cur ]
                                tail
                                (probe (i + 1) tail))))
                  in
                  C.TLetCont (k_join, [ result ], k result, probe 0 lst))
          | None ->
              emit_as_int ~path ~env ~txinfo ~own_policy left
                ~k:(fun lv ->
                  emit_as_int ~path ~env ~txinfo ~own_policy right
                    ~k:(fun rv -> int_cmp_k op lv rv ~k))))
  | true, true -> invalid_arg "locked_surface: two validity fence operands"

(** Integer-value normalization: Data-carrying operands (datum fields,
    Data-typed names) decode through UnIData — a non-integer field fails
    the CEK, fail-closed; integer-valued operands pass through. *)
and emit_as_int ~(path : string) ~(env : lenv)
    ~(txinfo : C.var) ~(own_policy : C.var option) (e : lexpr)
    ~(k : C.var -> C.term) : C.term =
  match e with
  | LInt _ | LAdd _ | LMul _ | LSumVec _ | LInVec _ | LMintAsset _
  | LMintCountAt
  | LMintCount | LPaidTo _ | LValidityFrom | LValidityTo | LConstrTag _
  | LCount _ | LDataKind _ | LByteLen _ | LByteAt _ | LByteInt _ ->
      (* the byte views' integer results materialize as RAW integers
         (R4BS re-base) *)
      emit_expr ~path ~env ~txinfo ~own_policy e ~k
  | LName name ->
      if env_repr env name = RData then
        let raw = env_var env name in
        prim_k C.PUnIData [ C.TVar raw ] ~k
      else k (env_var env name)
  | LNominalField _ | LField _ ->
      emit_expr ~path ~env ~txinfo ~own_policy e ~k:(fun raw ->
          prim_k C.PUnIData [ C.TVar raw ] ~k)
  | _ -> invalid_arg "locked_surface: emit_as_int on a non-integer operand"

(** Raw-bytestring normalization (R4BS re-base): the byte views' byte
    operands.  A quoted-string byte operand emits its raw bytes; a name
    bound over a byte view's byte result already carries the raw
    bytestring (RBytes); anything Data-carrying (a declared nominal
    field, a Data-typed name) untags through UnBData — a non-bytes field
    fails the CEK, fail-closed (the decode-at-the-use law). *)
and emit_as_rawbytes ~(path : string) ~(env : lenv)
    ~(txinfo : C.var) ~(own_policy : C.var option) (e : lexpr)
    ~(k : C.var -> C.term) : C.term =
  match e with
  | LBytes bytes ->
      (* the RAW literal — emit_expr's LBytes wraps BData for Data
         contexts, which a byte view's builtin argument must not take *)
      let v = H.fresh_var "lk_bytes_raw" in
      C.TLet (v, C.TValue (C.VByteString bytes), k v)
  | LByteSlice _ | LByteConcat _ | LSha256 _ | LSha3_256 _ ->
      emit_expr ~path ~env ~txinfo ~own_policy e ~k
  | LName name ->
      if env_repr env name = RBytes then k (env_var env name)
      else
        let raw = env_var env name in
        prim_k C.PUnBData [ C.TVar raw ] ~k
  | LNominalField _ | LField _ ->
      emit_expr ~path ~env ~txinfo ~own_policy e ~k:(fun raw ->
          prim_k C.PUnBData [ C.TVar raw ] ~k)
  | _ -> invalid_arg "locked_surface: emit_as_rawbytes on a non-bytes operand"

(** Data normalization: byte values, Data-typed names, and datum fields.
    A byte view's raw bytestring result (and a name bound over one, repr
    RBytes) wraps once through BData here — PEqualsData compares Data, and
    the membership needle rides the same normalization (R4BS re-base). *)
and emit_as_data ~(path : string) ~(env : lenv)
    ~(txinfo : C.var) ~(own_policy : C.var option) (e : lexpr)
    ~(k : C.var -> C.term) : C.term =
  match e with
  | LByteSlice _ | LByteConcat _ | LSha256 _ | LSha3_256 _ ->
      emit_expr ~path ~env ~txinfo ~own_policy e ~k:(fun raw ->
          let v = H.fresh_var "lk_bytes_data" in
          H.bind_primop C.PBData [ C.TVar raw ] v (k v))
  | LName name when env_repr env name = RBytes ->
      let v = H.fresh_var "lk_bytes_data" in
      H.bind_primop C.PBData [ C.TVar (env_var env name) ] v (k v)
  | LBytes _ | LName _ | LFirst _ | LField _ | LCast _ | LNominalField _ ->
      emit_expr ~path ~env ~txinfo ~own_policy e ~k
  | _ -> invalid_arg "locked_surface: emit_as_data on a non-Data operand"

(** List normalization for membership's right side: the signatories view
    emits the untagged list; a Data list operand untags through PUnListData
    (a non-list fails the CEK — fail-closed).  A bound name untags only
    when its binding repr is RData (the raw tagged Data cell): a name bound
    over the tx`signatories view carries RList and its variable already
    holds the untagged list — the RData consult mirrors emit_as_int's
    decode-at-the-use law (round-2 NF1). *)
and emit_as_list ~(path : string) ~(env : lenv)
    ~(txinfo : C.var) ~(own_policy : C.var option) (e : lexpr)
    ~(k : C.var -> C.term) : C.term =
  match e with
  | LTxSignatories | LConstrFields _ ->
      emit_expr ~path ~env ~txinfo ~own_policy e ~k
  | LName name ->
      if env_repr env name = RData then
        prim_k C.PUnListData [ C.TVar (env_var env name) ] ~k
      else k (env_var env name)
  | LFirst _ | LNominalField _ | LField _ ->
      emit_expr ~path ~env ~txinfo ~own_policy e ~k:(fun raw ->
          prim_k C.PUnListData [ C.TVar raw ] ~k)
  | LInputsTxid -> inputs_txid_list ~txinfo ~k_out:k
  | LInputsIndex -> inputs_index_list ~txinfo ~k_out:k
  | LMintPolicy -> mint_policy_list ~txinfo ~k_out:k
  | LMintQuantity -> mint_quantity_list ~txinfo ~k_out:k
  | LEqVec (list_side, scalar, is_eq, width) ->
      (* The scalar meets the rows as Data: bytes scalars wrap through
         emit_as_data; integer scalars decode through emit_as_int and
         wrap as IData (an undecodable scalar faults, fail-closed). *)
      let with_scalar_data k =
        match width with
        | WBytes ->
            emit_as_data ~path ~env ~txinfo ~own_policy scalar ~k:(fun sd ->
                k (C.TVar sd))
        | WInt ->
            emit_as_int ~path ~env ~txinfo ~own_policy scalar ~k:(fun si ->
                let d = H.fresh_var "lk_eq_scalar" in
                H.bind_primop C.PIData [ C.TVar si ] d (k (C.TVar d)))
      in
      emit_as_list ~path ~env ~txinfo ~own_policy list_side ~k:(fun lst ->
          with_scalar_data (fun sd -> eq_rows ~lst ~scalar:sd ~is_eq ~k_out:k))
  | LAndVec (a, b) ->
      emit_as_list ~path ~env ~txinfo ~own_policy a ~k:(fun la ->
          emit_as_list ~path ~env ~txinfo ~own_policy b ~k:(fun lb ->
              and_rows ~a:la ~b:lb ~k_out:k))
  | LWhere (qlist, mask) ->
      emit_as_list ~path ~env ~txinfo ~own_policy qlist ~k:(fun q ->
          emit_as_list ~path ~env ~txinfo ~own_policy mask ~k:(fun m ->
              masked_rows ~q ~mask:m ~k_out:k))
  | LBytesList (elems, _) ->
      (* Extension D: a literal byte list materializes as the untagged
         UPLC list of its Data elements — the needle/haystack shape the
         membership walks consume. The continuation runs exactly once, at
         the end of the cons chain. *)
      let rec build l k2 =
        match l with
        | [] ->
            let nil = H.fresh_var "lk_lit_nil" in
            H.bind_primop C.PMkNilData [ C.TValue C.VUnit ] nil (k2 nil)
        | lx :: rest ->
            emit_as_data ~path ~env ~txinfo ~own_policy lx ~k:(fun d ->
                build rest (fun tl ->
                    let cons = H.fresh_var "lk_lit_cons" in
                    H.bind_primop C.PMkCons [ C.TVar d; C.TVar tl ] cons
                      (k2 cons)))
      in
      build elems k
  | _ -> invalid_arg "locked_surface: emit_as_list on a non-list operand"

(** List-left membership, fused.  [sum:true] is the [+/] count, and it is
    also what a bare, unreduced vector lowers to.  [sum:false] is the [&/]
    all-hold (the empty vector vacuously holds).  The needle consults the
    SAME repr law as the list side (round-2 ITEM11): a name bound over the
    tx`signatories view carries RList — its variable already holds the
    untagged list — and a datum list field carries RData and untags once
    here.  emit_as_list is the proven NF1 helper for exactly this
    decode-at-the-use decision; routing the repr-blind emit_as_data here
    made the fold re-untag an already-untagged list (the third unListData,
    a CEK error on every context while check reports ok). *)
and emit_membership_vector ~(path : string) ~(env : lenv)
    ~(txinfo : C.var) ~(own_policy : C.var option) ~(sum : bool)
    ~(elem : byte_elem) (needles : lexpr) (list_side : lexpr)
    ~(k : C.var -> C.term) : C.term =
  emit_as_list ~path ~env ~txinfo ~own_policy needles
    ~k:(fun nd ->
      emit_as_list ~path ~env ~txinfo ~own_policy list_side
        ~k:(fun lst ->
          vector_membership_fold ~sum ~elem ~needle_list:nd
            ~signatories:lst ~k_out:k))

(** The reduce lowering: over a membership vector it is the fused count /
    all-match fold (the reduction's own [sum], not the bare vector's
    count); over an unknown-width list operand it is the integer walk
    ([+/] sums, [&/] tests all-nonzero) — the null check lives inside the
    walker body (the fold_list discipline). *)
and emit_reduce ~(path : string) ~(env : lenv)
    ~(txinfo : C.var) ~(own_policy : C.var option) ~(sum : bool)
    (operand : lexpr) ~(k : C.var -> C.term) : C.term =
  let materialized operand =
    emit_as_list ~path ~env ~txinfo ~own_policy operand
      ~k:(fun lst ->
        let shared = reduce_worker_shared ~sum () in
        let k_r = H.fresh_cont "lk_red_out" in
        let result = H.fresh_var "lk_red_result" in
        let start =
          if sum then C.TValue (C.VInt 0) else C.TValue (C.VBool true)
        in
        C.TLetCont (k_r, [ result ], k result,
          C.TApp
            ( C.TVar shared,
              [ C.TVar lst; start; ret_lambda k_r ])))
  in
  (* Fusing (lane 90 r9 ITEM 3, FC04 P2): [+/] over a single
     mint-policy [=] leg counts matching rows; [+/] over a
     mint-quantity [where] masked by a mint-policy [=] leg sums the
     matching quantities. One fused walk binds both; a repeated policy
     with the same resolved denotation reuses the bound pair (always
     sound: the skeleton takes the policy as an argument, the key
     resolves every name to the C.var it denotes so a rebound name
     keys differently, and the memo follows the emit_isolated
     discipline). Anything unfused materializes. A policy that does
     not resolve walks per use. (Lane 90 r14 N1: no keep-alive — the
     unread side of a single-need walk is the optimizer's dead binder,
     as at r11, so single-need fused legs cost no more than R11.) *)
  let fused_walk_once pols k =
    emit_as_data ~path ~env ~txinfo ~own_policy pols ~k:(fun pols_d ->
        fused_mint_counts_apply ~txinfo ~pols:(C.TVar pols_d) ~k)
  in
  let fused_count pols k =
    match fused_policy_key env pols with
    | None -> fused_walk_once pols (fun c _ -> k c)
    | Some key -> (
        match lookup_fused_counts txinfo key with
        | Some (c, _) -> k c
        | None ->
            fused_walk_once pols (fun c s ->
                store_fused_counts txinfo key (c, s);
                k c))
  in
  let fused_sum pols k =
    match fused_policy_key env pols with
    | None -> fused_walk_once pols (fun _ s -> k s)
    | Some key -> (
        match lookup_fused_counts txinfo key with
        | Some (_, s) -> k s
        | None ->
            fused_walk_once pols (fun c s ->
                store_fused_counts txinfo key (c, s);
                k s))
  in
  match operand with
  | LInVec (LBytesList ([ needle ], _), list_side, elem) when sum ->
      (* Single-needle count (lane 90 r10 ITEM 2, fixed lane 90 r11
         B1): one membership (0/1) walk over the haystack, no
         needle-list materialization, no outer needle walk. Only the
         counting reduction fuses this way; [&/] keeps the nested
         all-fold below. *)
      emit_as_data ~path ~env ~txinfo ~own_policy needle ~k:(fun nd ->
          emit_as_list ~path ~env ~txinfo ~own_policy list_side
            ~k:(fun lst ->
              count_matches_apply ~elem ~needle:(C.TVar nd) ~lst ~k_out:k))
  | LInVec (needles, list_side, elem) ->
      emit_membership_vector ~path ~env ~txinfo ~own_policy ~sum ~elem
        needles list_side ~k
  | LAndVec (a, b) when sum -> (
      (* Fusing peephole (lane 90 r9 ITEM 3, FC04 P1): [+/] over an
         inputs-txid [=] leg and an inputs-index [=] leg counts matching
         rows in one traversal. Anything else keeps the materializing
         path. *)
      match fused_inputs_match_args a b with
      | Some (txs_e, ixs_e) ->
          emit_as_data ~path ~env ~txinfo ~own_policy txs_e
            ~k:(fun txs_d ->
              emit_as_int ~path ~env ~txinfo ~own_policy ixs_e
                ~k:(fun ixs_i ->
                  let ixs_d = H.fresh_var "lk_fim_ixs_data" in
                  H.bind_primop C.PIData [ C.TVar ixs_i ] ixs_d
                    (fused_inputs_match_apply ~txinfo ~txs:(C.TVar txs_d)
                       ~ixs:(C.TVar ixs_d) ~k)))
      | None -> materialized operand)
  | (LEqVec _ | LWhere _) when sum -> (
      match fused_mint_counts_args operand with
      | None -> materialized operand
      | Some (`Count pols) -> fused_count pols k
      | Some (`Sum pols) -> fused_sum pols k)
  | (LName _ | LNominalField _ | LField _ | LWhere _ | LMintQuantity
    | LInputsIndex | LEqVec _ | LAndVec _) ->
      materialized operand
  | _ -> invalid_arg "locked_surface: reduce over a non-vector operand"

(** The reduce worker, shared per [sum] shape: [+/] sums the decoded
    integers, [&/] tests all-nonzero. *)
and reduce_worker_shared ~(sum : bool) () : C.var =
  shared_fix (if sum then "red:sum" else "red:all") (fun () ->
      let r_self = H.fresh_var "lk_red_self" in
      let r_lst = H.fresh_var "lk_red_lst" in
      let r_acc = H.fresh_var "lk_red_acc" in
      let r_ret = H.fresh_var "lk_red_ret" in
      let r_empty = H.fresh_var "lk_red_empty" in
      let k_r_empty = H.fresh_cont "lk_red_k_empty" in
      let r_head = H.fresh_var "lk_red_head" in
      let r_tail = H.fresh_var "lk_red_tail" in
      let r_n = H.fresh_var "lk_red_n" in
      let r_zero = H.fresh_var "lk_red_zero" in
      let r_new = H.fresh_var "lk_red_acc1" in
      let k_r_add = H.fresh_cont "lk_red_k_add" in
      (* The head of [r_lst] is bound before either arm reads it.
         [PUnIData] fails the CEK on a non-integer element. *)
      let step =
        H.bind_primop C.PHeadList [ C.TVar r_lst ] r_head
          (if sum then
             H.bind_primop C.PUnIData [ C.TVar r_head ] r_n
               (C.TLetCont (k_r_add, [ r_new ],
                   H.bind_primop C.PTailList [ C.TVar r_lst ] r_tail
                     (C.TApp
                        ( C.TVar r_self,
                          [ C.TVar r_tail; C.TVar r_new; C.TVar r_ret ] )),
                   C.TPrimApp (C.PAdd, [ C.TVar r_acc; C.TVar r_n ], k_r_add)))
           else
             H.bind_primop C.PUnIData [ C.TVar r_head ] r_n
               (H.bind_primop
                  C.PEq [ C.TVar r_n; C.TValue (C.VInt 0) ] r_zero
                  (C.TIf (C.TVar r_zero,
                     H.bind_primop C.PTailList [ C.TVar r_lst ] r_tail
                       (bool_const_term false ~k:(fun f ->
                            C.TApp
                              ( C.TVar r_self,
                                [ C.TVar r_tail;
                                  C.TVar f;
                                  C.TVar r_ret ] ))),
                     H.bind_primop C.PTailList [ C.TVar r_lst ] r_tail
                       (C.TApp
                          ( C.TVar r_self,
                            [ C.TVar r_tail;
                              C.TVar r_acc;
                              C.TVar r_ret ] ))))))
      in
      let walker_body =
        C.TLetCont (k_r_empty, [ r_empty ],
          C.TIf
            ( C.TVar r_empty,
              C.TApp (C.TVar r_ret, [ C.TVar r_acc ]),
              step ),
          C.TPrimApp (C.PNullList, [ C.TVar r_lst ], k_r_empty))
      in
      C.TApp
        ( C.TValue (C.VBuiltin "fix"),
          [ lam_nest [ r_self; r_lst; r_acc; r_ret ] walker_body ] ))

(* ------------------------------------------------------------------ *)
(* CPS lowering: the context-derived own policy id (FAM-2, R3-MK)      *)
(* ------------------------------------------------------------------ *)

(** The running script's own policy id as a Data bytestring, derived from
    the ScriptInfo (never a literal, KRD-12/FAM-2).  The locked-route port
    of value_view's own-identity law: under the MINTING ScriptInfo
    (Constr 0 [CurrencySymbol]) the currency symbol IS the policy id; under
    the SPENDING shape the own TxOutRef resolves against TxInfo.inputs — a
    complete, no-cap walk comparing TxOutRefs as Data — and the resolved
    output's payment credential must be the Script credential (Constr 1
    [B hash]), whose payload continues.  Every other ScriptInfo shape, a
    PubKey credential at the own address, or an own reference absent from
    the inputs is a fail-closed CEK error — the boundary never fabricates
    identity. *)
let rec derive_own_policy ~(txinfo : C.var) ~(scriptinfo : C.var)
    ~(found : C.var -> C.term) : C.term =
  let si_pair = H.fresh_var "lk_op_si_pair" in
  let si_tag = H.fresh_var "lk_op_si_tag" in
  let si_fields = H.fresh_var "lk_op_si_flds" in
  let is_spending = H.fresh_var "lk_op_is_spend" in
  let is_minting = H.fresh_var "lk_op_is_mint" in
  let k_found = H.fresh_cont "lk_op_k_found" in
  (* Minting: the currency symbol at field 0 IS the script's own policy id. *)
  let own_policy = H.fresh_var "lk_op_own" in
  (* Lane 79 (DEBT-R2-KARDA-DOUBLE-UNCONSTRDATA): the tag and field variables
     are parameters. A recorded opening reuses its own variables directly, so
     the reuse adds no alias lets (at -O0 an alias would stay live across
     the dispatch and raise the fee); otherwise the fresh ones below are
     bound by the unwrap. *)
  let dispatch_on ~si_tag ~si_fields =
    let minting_branch =
      H.access_field_at si_fields Schema.ScriptInfo.Minting.currency_symbol_idx
        own_policy (C.TContApp (k_found, [ C.TVar own_policy ]))
    in
    let spending_branch =
      let own_ref = H.fresh_var "lk_op_own_ref" in
      H.access_field_at si_fields Schema.ScriptInfo.Spending.tx_out_ref_idx
        own_ref
        (find_own_input ~txinfo ~own_ref
           ~with_payload:(fun payload ->
              C.TContApp (k_found, [ C.TVar payload ])))
    in
    (* k_found scopes the WHOLE dispatch: both branches converge on it. *)
    H.bind_primop
      C.PEq
      [ C.TVar si_tag; C.TValue (C.VInt Schema.ScriptInfo.spending_tag) ]
      is_spending
      (C.TIf (C.TVar is_spending, spending_branch,
         H.bind_primop
           C.PEq
           [ C.TVar si_tag; C.TValue (C.VInt Schema.ScriptInfo.minting_tag) ]
           is_minting
           (C.TIf (C.TVar is_minting, minting_branch,
              C.TError
                "karda locked surface: the ScriptInfo shape does not carry \
                 a derivable own policy id (minting does; this purpose does \
                 not)"))))
  in
  let converge ~si_tag ~si_fields () =
    C.TLetCont
      (k_found, [ own_policy ], found own_policy, dispatch_on ~si_tag ~si_fields)
  in
  match lookup_opening scriptinfo with
  | Some o -> converge ~si_tag:o.o_tag ~si_fields:o.o_fields ()
  | None ->
      (* Record the tag and the fields before [found] emits the rest, so a
         later constrTag or cast of this ScriptInfo reuses them. No kind
         test: an unproven purpose cell keeps the raw unwrap. *)
      store_opening scriptinfo
        { o_tag = si_tag;
          o_tag_const = None;
          o_fields = si_fields;
          o_arity = None;
          o_slots = [];
          o_shaped = false };
      H.bind_primop C.PUnConstrData [ C.TVar scriptinfo ] si_pair
        (H.bind_primop C.PFstPair [ C.TVar si_pair ] si_tag
           (H.bind_primop C.PSndPair [ C.TVar si_pair ] si_fields
              (converge ~si_tag ~si_fields ())))

(** The spending branch's own-reference resolution: walk TxInfo.inputs
    (complete, no cap — KRD-10's law) for the TxInInfo whose TxOutRef is
    the script info's own reference (Data equality), then read the resolved
    output's Address payment credential; it must be the Script credential
    and its payload continues. Lane 57: this walk is deliberately not
    gated by txoutref-walk — it provides the [found] policy id (the
    boundary never fabricates identity), so there is no hook to drop
    it; txoutref-walk off is a no-op on this route. *)
and find_own_input ~(txinfo : C.var) ~(own_ref : C.var)
    ~(with_payload : C.var -> C.term) : C.term =
  let lst = H.fresh_var "lk_op_in_lst" in
  let self = H.fresh_var "lk_op_in_self" in
  let walker = H.fresh_var "lk_op_in_walker" in
  let head = H.fresh_var "lk_op_in_head" in
  let is_empty = H.fresh_var "lk_op_in_empty" in
  let k_empty = H.fresh_cont "lk_op_in_k_empty" in
  let body =
    let in_flds = H.fresh_var "lk_op_in_flds" in
    let in_ref = H.fresh_var "lk_op_in_ref" in
    let matched = H.fresh_var "lk_op_in_match" in
    let k_match = H.fresh_cont "lk_op_in_k_match" in
    let txout_d = H.fresh_var "lk_op_txout_d" in
    let out_flds = H.fresh_var "lk_op_oflds" in
    let addr_d = H.fresh_var "lk_op_addr_d" in
    let addr_flds = H.fresh_var "lk_op_aflds" in
    let cred_d = H.fresh_var "lk_op_cred" in
    let cred_pair = H.fresh_var "lk_op_cpair" in
    let cred_tag = H.fresh_var "lk_op_ctag" in
    let is_script = H.fresh_var "lk_op_is_script" in
    let k_tag = H.fresh_cont "lk_op_k_tag" in
    let cred_flds = H.fresh_var "lk_op_cflds" in
    let payload = H.fresh_var "lk_op_payload" in
    let tail = H.fresh_var "lk_op_in_tail" in
    let script_payload =
      H.bind_primop C.PSndPair [ C.TVar cred_pair ] cred_flds
        (H.bind_primop C.PHeadList [ C.TVar cred_flds ] payload
           (with_payload payload))
    in
    let tag_test =
      C.TLetCont (k_tag, [ is_script ],
        C.TIf
          ( C.TVar is_script,
            script_payload,
            C.TError
              "karda locked surface: the spent output's payment credential \
               is not a script credential" ),
        C.TPrimApp
          ( C.PEq,
            [ C.TVar cred_tag;
              C.TValue (C.VInt Locked_prim.credential_script_tag) ],
            k_tag ))
    in
    let cred_fields =
      H.bind_primop C.PFstPair [ C.TVar cred_pair ] cred_tag tag_test
    in
    let unpack_cred =
      H.bind_primop C.PUnConstrData [ C.TVar cred_d ] cred_pair cred_fields
    in
    let cred_of_addr = H.access_field_at addr_flds 0 cred_d unpack_cred in
    let addr_fields = H.unpack_constr_fields addr_d addr_flds cred_of_addr in
    let address_of_out =
      H.access_field_at out_flds Schema.TxOut.address addr_d addr_fields
    in
    let on_match =
      C.TIf (C.TVar matched,
        (* the resolved TxOut: TxInInfo field 1 *)
        H.access_field_at in_flds 1 txout_d
          (H.unpack_constr_fields txout_d out_flds address_of_out),
        H.bind_primop C.PTailList [ C.TVar lst ] tail
          (C.TApp (C.TVar self, [ C.TVar tail ])))
    in
    let ref_match =
      C.TLetCont (k_match, [ matched ], on_match,
        C.TPrimApp (C.PEqualsData, [ C.TVar in_ref; C.TVar own_ref ], k_match))
    in
    let ref_of_head =
      H.unpack_constr_fields head in_flds
        (H.access_field_at in_flds 0 in_ref ref_match)
    in
    C.TLetCont (k_empty, [ is_empty ],
      C.TIf
        ( C.TVar is_empty,
          C.TError
            "karda locked surface: the spending ScriptInfo's own reference \
             is not among the transaction inputs",
          H.bind_primop C.PHeadList [ C.TVar lst ] head ref_of_head ),
      C.TPrimApp (C.PNullList, [ C.TVar lst ], k_empty))
  in
  let fix =
    C.TApp (C.TValue (C.VBuiltin "fix"),
      [ C.TApp (C.TValue (C.VBuiltin "lambda"),
          [ C.TVar self;
            C.TApp (C.TValue (C.VBuiltin "lambda"),
              [ C.TVar lst; body ]) ]) ])
  in
  with_tx_field ~txinfo ~idx:Schema.TxInfo.inputs (fun field_d ->
      H.bind_primop C.PUnListData [ C.TVar field_d ] lst
        (C.TLet (walker, fix, C.TApp (C.TVar walker, [ C.TVar lst ]))))

(* ------------------------------------------------------------------ *)
(* CPS lowering: the policy                                            *)
(* ------------------------------------------------------------------ *)

(** The TxInfo cell's shape (Constr [tag] with exactly [arity] fields) is
    checked eagerly, after [chooseData] and with null before every tail.
    [needed] fields are headed on that same walk. [continue] is built after
    the opening is recorded, so later views reuse those fields. Field kinds
    are not checked here: a view checks the field it reads. *)
let check_txinfo_cell ~(txinfo : C.var) ~(tag : int) ~(arity : int)
    ~(needed : int list) (continue : unit -> C.term) : C.term =
  let reject =
    Printf.sprintf
      "karda locked surface: the TxInfo is not Constr %d with exactly %d fields"
      tag arity
  in
  (* Lane 57: txinfo-arity off drops the TxInfo cell check the same
     way ledger-context off does; later views re-extract their fields. *)
  if ledger_on () && txinfo_arity_on () then
    let check =
      expect_constr ~cell:txinfo ~tag ~arity ~reject ~needed (fun _ ->
          continue ())
    in
    (* F2 order/kind (D1(A) same rejection kinds): the TxInfo gate
       rejects a non-Constr TxInfo with the named script error, not
       the guarded-unwrap fault, so a doubly-invalid context (bad
       datum tag plus non-Constr TxInfo) reports check-kind exactly
       like the retired envelope. Tag and arity below are already
       named (expect_constr/project_exact); only the kind unwrap
       faulted at default, so the gate is added only where it would
       otherwise fault (-O1 keeps its own named kind probe and its
       bytes unchanged). *)
    if keep_kind () then check
    else
      let got = H.fresh_var "lk_tx_kind" in
      let ok = H.fresh_var "lk_tx_kind_ok" in
      H.bind_primop C.PChooseData
        [ C.TVar txinfo;
          C.TValue (C.VInt 0); C.TValue (C.VInt 1); C.TValue (C.VInt 2);
          C.TValue (C.VInt 3); C.TValue (C.VInt 4); C.TValue (C.VInt 5) ]
        got
        (H.bind_primop C.PEq [ C.TVar got; C.TValue (C.VInt 0) ] ok
           (C.TIf (C.TVar ok, check, C.TError reject)))
  else continue ()

(** Source-map validity (DEBT-RC-SOURCE-MAPS-LOCKED): the line inventory of
    the compiled user source. Positions are 1-based lines and columns; a
    column one past the line length is the end-exclusive edge and still
    names the line. *)
let source_line_lengths (source : string) : int array =
  Array.of_list (List.map String.length (String.split_on_char '\n' source))

let position_in_source (lines : int array) ~line ~col =
  line >= 1
  && line <= Array.length lines
  && col >= 1
  && col <= lines.(line - 1) + 1

let span_in_source (lines : int array) (span : S.span) =
  position_in_source lines ~line:span.S.start_pos.S.line
    ~col:span.S.start_pos.S.column
  && position_in_source lines ~line:span.S.end_pos.S.line
       ~col:span.S.end_pos.S.column

(** Emit the checked statements in order, then the Boolean result through
    the policy boundary: require aborts on false with its own message
    (KRD-07); 1b accepts as the V3 Unit, 0b rejects.  [own_policy] carries
    the context-derived own policy id when (and only when) the policy body
    reads a mint view — programs without one lower exactly as before.
    [source_lines] is the compiled source's line inventory and
    [anchor_span] the user's combinator span: a require's CPS provenance
    must name a real position of the compiled source, so an inlined library
    guard (a library-text span) is attributed to the combinator application
    that fixed it (see the CRequire arm). *)
let rec emit_stmts ~(path : string) ~(source_lines : int array)
    ~(anchor_span : S.span) ~(env : lenv)
    ~(txinfo : C.var) ~(own_policy : C.var option) ~(is_r2 : bool)
    (stmts : checked_stmt list) (final : lexpr option)
    ~(k_result : C.var -> C.term) : C.term =
  match stmts with
  | [] -> (
      match final with
      | Some fe ->
          emit_expr ~path ~env ~txinfo ~own_policy fe ~k:k_result
      | None -> invalid_arg "locked_surface: policy without a Boolean result")
  | CRequire (message, cond, span, origin) :: rest ->
      (* A trusted purpose require is the declared-purpose test. Off, the
         statement is not emitted. The trusted payload requires are the
         ruling-18 ledger-context checks: off, they are not emitted.
         Every user require stays, whatever its message. *)
      if
        (not (purpose_on () && purpose_tag_on ()))
        && origin = Adapter_require
        && purpose_require message
      then
        emit_stmts ~path ~source_lines ~anchor_span ~env ~txinfo ~own_policy
          ~is_r2 rest final ~k_result
      else if
        (not (ledger_on ()))
        && origin = Adapter_require
        && ledger_payload_require message
      then
        emit_stmts ~path ~source_lines ~anchor_span ~env ~txinfo ~own_policy
          ~is_r2 rest final ~k_result
      else
        (* DEBT-RC-SOURCE-MAPS-LOCKED: CPS provenance must name a real
           position of the compiled source. An inlined library guard carries
           a library-text span, so it is attributed to the user's combinator
           application that fixed it; a user guard keeps its own span (the
           existence check is belt and braces). Locations are provenance
           only: the emitted UPLC is unchanged. *)
        let map_span =
          match origin with
          | Adapter_require -> anchor_span
          | User_require ->
              if span_in_source source_lines span then span else anchor_span
        in
        (* The user-require flag for [exact_small_count]: adapter checks
           and dispatch tests emit with it clear. Saved/restored around
           the condition (statement emission is flat, so no nesting). *)
        let was_user = !in_user_require in
        in_user_require := (origin = User_require);
        emit_expr ~path ~env ~txinfo ~own_policy cond ~k:(fun b ->
            in_user_require := was_user;
            located ~path map_span
              (C.TIf (C.TVar b,
                 emit_stmts ~path ~source_lines ~anchor_span ~env ~txinfo
                   ~own_policy ~is_r2 rest final ~k_result,
                 C.TError message)))
  | CExpr (value, _) :: rest ->
      (* M2: a bare statement evaluates for effects; its value is dropped. *)
      emit_expr ~path ~env ~txinfo ~own_policy value ~k:(fun _ ->
          emit_stmts ~path ~source_lines ~anchor_span ~env ~txinfo ~own_policy
            ~is_r2 rest final ~k_result)
  | CConstrDecl _ :: rest ->
      (* Extension C: declarations emit nothing; the dispatch entry
         re-verifies tag + arity at runtime. *)
      emit_stmts ~path ~source_lines ~anchor_span ~env ~txinfo ~own_policy
        ~is_r2 rest final ~k_result
  | COn { con_bridge = bridge; con_arms; con_reject; _ } :: rest ->
      (* Extension C: redeemer Constr dispatch over the bridge cell (bound
         once by its prefix [CBind]). Each arm tests its declared tag and
         exact arity; a matching arm runs its body and falls through to the
         statements after the dispatch. No arm matches: the reject message
         errors (same verdicts as the older constr-case + other: reject).
         Every test rest jumps to its continuation (lane 90 r2 3A). *)
      let cell = LName bridge in
      let test_tag tag =
        LCmpInt (IEq, LConstrTag cell, LInt (Z.of_int tag))
      in
      let test_arity arity =
        LCmpInt (IEq, LCount (LConstrFields cell), LInt (Z.of_int arity))
      in
      let rec dispatch = function
        | [] -> C.TError con_reject
        | (_, tag, fields, arm_stmts) :: more ->
            (* Extension C: each declared field binds its nominal
               projection off the bridge cell, in declaration order. The
               projections sit inside the tag+arity-proven branch, so the
               exact-arity walk they ride on cannot fail. The repr is the
               projection's own (RData: constr fields are Data, coerced at
               typed use sites like the older route's pattern vars). *)
            let rec with_fields fields env2 k =
              match fields with
              | [] -> k env2
              | (fname, _, fidx) :: more_fields ->
                  let proj = LNominalField (LName bridge, fidx) in
                  emit_expr ~path ~env ~txinfo ~own_policy proj
                    ~k:(fun v ->
                      with_fields more_fields
                        ((fname, v, preferred_repr proj) :: env2)
                        k)
            in
            let arm_term env2 =
              emit_stmts ~path ~source_lines ~anchor_span ~env:env2 ~txinfo
                ~own_policy ~is_r2 (arm_stmts @ rest) final ~k_result
            in
            (* Each arm is its own opening scope (emit_isolated): the
               tests unwrap the bridge cell fresh in every arm, so a
               later arm never reuses variables bound inside an earlier
               arm's branch. The prefix openings stay visible inside. *)
            (* The remaining dispatch is built once and shared by the
               two mismatch paths through one term-level thunk (the
               unjoined shape embedded the whole remaining dispatch --
               every later arm -- twice per arm test). A term-level
               [TLet] + [TApp] is used, not a [TLetCont] join: codegen
               deliberately un-shares natural multi-use continuations
               (only [shared_k_*] sweep names qualify), while term
               lambdas applied at multiple sites are respected exactly
               like the existing shared walker fragments. The thunk is
               a value; each application runs the already-built [next]
               at the mismatch point, so evaluation counts and order
               are untouched. *)
            let next = dispatch more in
            let emit_tests apply_thunk =
              emit_isolated (fun () ->
                  emit_expr ~path ~env ~txinfo ~own_policy (test_tag tag)
                    ~k:(fun t ->
                      emit_expr ~path ~env ~txinfo ~own_policy
                        (test_arity (List.length fields))
                        ~k:(fun n ->
                          C.TIf
                            (C.TVar t,
                             C.TIf
                               (C.TVar n,
                                with_fields fields env (fun env2 ->
                                    arm_term env2),
                                apply_thunk),
                             apply_thunk))))
            in
            (match more with
            | [] ->
                (* r12: the last arm's remainder is a bare reject: splice
                   it directly at both mismatch paths. A thunk here would
                   bind a parameter nothing reads (the reject is not a
                   value the body could use), and splicing two error
                   nodes is smaller than the lambda plus applications. *)
                emit_tests next
            | _ :: _ ->
                let thunk = H.fresh_var "lk_dispatch_thunk" in
                (* r12: the thunk's parameter is the bridge cell itself,
                   not a dummy: the remainder reads the bridge in every
                   arm test, so the binder is used (a dummy was a dead
                   lk_dispatch_u per arm on every compile). Shadowing is
                   exact: each mismatch site applies the thunk to the same
                   cell value the remainder would have read, and codegen
                   freshens the nested binders hygienically. *)
                let bridge_var = env_var env bridge in
                let apply_thunk =
                  C.TApp (C.TVar thunk, [ C.TVar bridge_var ])
                in
                C.TLet (thunk, lam_nest [ bridge_var ] next,
                  emit_tests apply_thunk))
      in
      dispatch con_arms
  | CBind (name, (LCast { cctx = Some cx; _ } as value), _) :: rest ->
      (* A cast whose target carries the checked TxInfo (the
         ScriptContext): after the cell check, that field is checked and
         becomes the ambient transaction; the own policy id derives from
         the script-info field when the rest reads a mint view. R2
         (user decision 2026-11-12): the ScriptInfo must be a
         constructor; tag, arity and payload stay raw. D2 is the
         helper's own: a named check at -O0/-O1, the guarded unwrap's
         fault at default/O3. Ledger-context off keeps the MAIN raw
         bind. Named walks already prove this through their purpose
         gate, so only the R2 walk adds it here. *)
      emit_expr ~path ~env ~txinfo ~own_policy value ~k:(fun d ->
          let env = (name, d, RData) :: env in
          let needed = tx_fields_needed rest final in
          (* The cast already headed every ScriptContext field. The TxInfo
             check then heads only the fields this transaction reads. *)
          project_field ~cell:d ~idx:cx.tx_idx (fun tx ->
              check_txinfo_cell ~txinfo:tx ~tag:cx.tx_tag ~arity:cx.tx_arity
                ~needed (fun () ->
                  bind_shared_txfields ~txinfo:tx
                    ~counts:(tx_field_use_counts rest final) (fun () ->
                      let continue si_opt =
                    match si_opt with
                    | Some si when body_mentions_mint rest final ->
                        derive_own_policy ~txinfo:tx ~scriptinfo:si
                          ~found:(fun own ->
                            emit_stmts ~path ~source_lines ~anchor_span ~env
                              ~txinfo:tx ~is_r2 ~own_policy:(Some own) rest
                              final ~k_result)
                    | _ ->
                        emit_stmts ~path ~source_lines ~anchor_span ~env
                          ~txinfo:tx ~is_r2 ~own_policy:None rest final
                          ~k_result
                  in
                  match cx.si_idx with
                  | Some idx when is_r2 && ledger_on () ->
                      project_field ~cell:d ~idx (fun si ->
                          (* Lane 79 (DEBT-R2-KARDA-DOUBLE-UNCONSTRDATA):
                             register this unwrap as the cell's opening so
                             [derive_own_policy] — and any later open of
                             the same cell — reuses its tag and fields
                             instead of unwrapping the same cell again.
                             (r12: the non-mint arm used to keep a bare
                             expect_data_kind term for byte-identity with
                             MAIN; that term bound a dead lk_si_constr and
                             the continuation re-unwrapped anyway. Both
                             arms now register.) The fault set is unchanged
                             on both arms: one checked unwrap with the same
                             reject,
                             named at -O0/-O1 and a guarded builtin fault
                             at default/O3. *)
                          (* r12: both arms register the opening. The old
                             non-mint arm bound a bare expect_data_kind
                             unwrap whose result the continuation never
                             read (a dead lk_si_constr on every compile),
                             and the continuation then opened the same
                             cell again. Registering the opening lets that
                             later open reuse the tag and fields: one
                             faulting unwrap, no dead binder. *)
                          open_cell ~cell:si ~guard:true
                            ~reject:
                              "karda locked surface: the ScriptInfo is not \
                               a constructor"
                            (fun _ -> continue (Some si)))
                  | Some idx when body_mentions_mint rest final ->
                      project_field ~cell:d ~idx (fun si ->
                          continue (Some si))
                  | _ -> continue None))))
  | CBind (name, value, vty) :: rest ->
      if vty = TBoolVec || vty = TStatic
         || (vty = TIntList
             &&
             match value with
             | LWhere _ -> true
             | _ -> false)
         || (match value with
             | LCast { cnarrow = true; cctx = None; _ } as cast
               when not (ledger_on ())
                    && List.mem name
                         (elidable_names ~drop_req:drop_requirement
                            (CBind (name, cast, vty))
                            rest final) ->
                 true
             | LName _ as alias
               when not (ledger_on ())
                    && List.mem name
                         (elidable_names ~drop_req:drop_requirement
                            (CBind (name, alias, vty))
                            rest final) ->
                 (* A dead alias (a renaming that performs no check) is
                    skipped with the dead chain it belongs to (r12b:
                    the pure-literal elision is reverted — it dropped
                    source-level dead binds like `unused: 1` whose
                    retention the public-artifact contract pins). *)
                 true
             | _ -> false)
      then
        (* A vector binding materializes nothing: its only consumers are
           reductions, which fused through the checker to the underlying
           LInVec (KRD-08). A filtered-list (where) binding likewise
           materializes nothing: every consumer fuses through the
           checker to the whole where nest (the reduction resolves the
           name via vector_of; any other position refuses located), so
           the name must never reach lowering. A static binding (M2)
           likewise never lowers. A narrow cast whose bound name is never
           read likewise never lowers under ledger-context off (lane 90
           r10): the adapter requires already dropped, the tag require
           stays, and the unread binding validated nothing the rest
           observes. Used narrow bindings keep every check. A dead
           alias (a renaming that performs no check) is skipped with
           the dead chain it belongs to; the elision set is closed
           under reference, so no emitted bind can dangle. *)
        emit_stmts ~path ~source_lines ~anchor_span ~env ~txinfo ~own_policy
          ~is_r2 rest final ~k_result
      else begin
        let repr =
          match value with
          | LName n -> env_repr env n
          | other -> preferred_repr other
        in
        emit_expr ~path ~env ~txinfo ~own_policy value ~k:(fun v ->
            emit_stmts ~path ~source_lines ~anchor_span
              ~env:((name, v, repr) :: env)
              ~txinfo ~own_policy ~is_r2 rest final ~k_result)
      end
