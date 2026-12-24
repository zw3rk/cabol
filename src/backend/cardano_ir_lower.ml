(** Wave 1 Phase 1A — lowering [Cardano_ir] to CPS.

    Single lowering path: [Cardano_ir.program] → [Cps_ast.program] →
    [Compile.compile_from_cps] under [Backend_input.No_fields].
    Representations: [TUnit]/[TBool]/[TInt]/[TBytes]/hashes/[TPosixTime]
    lower to native CPS values; every user [Data] schema
    ([TOption]/[TList]/[TMap]/[TTuple]/[TRecord]/[TVariant]/[TOpaqueData])
    is a Plutus [Data] value validated fail-closed on decode. *)

module IR = Cardano_ir
module C = Cabol_cps.Cps_ast
module B = Cps_builder
module BI = Backend_input
module BC = Backend_config
module CC = Compile
module D = Diagnostic
module U = Cabol_uplc.Uplc_ast
module PV3 = Cabol_common.Plutus_v3
module SC = Cabol_kernel.Script_context

exception Lower_error of D.t

(** Frontend id of the program currently lowering, set by
    [lower_with_locs] for the duration of one synchronous lowering
    (restored on exit). [fail_l] below has no [ctx] at many call
    sites, so the owning frontend travels here instead of being
    overwritten with ["cardano-ir"] (Wave P0). *)
let active_language_id = ref "cardano-ir"

(** Coded internal-compiler-error diagnostic: an unexpected raise or
    a post-validation drift failure is a compiler bug, never user
    input to blame. The [help] line carries the report request so it
    survives every renderer (CLI, LSP, browser). *)
let internal_error_diag ?language_id code message =
  D.error ~code ~message ~origin:D.Lowering ?language_id
    ~help:"internal compiler error — please report"
    ()

let fail_l (sp : IR.span) code msg =
  let is_drift =
    code = "CIR-E-LOWER"
    && (String.ends_with ~suffix:"drift after validate" msg
        || String.ends_with ~suffix:"drift" msg)
  in
  raise
    (Lower_error
       (if is_drift then
          D.error ~code ~primary:sp ~origin:D.Lowering
            ~language_id:!active_language_id
            ~message:("internal compiler error: " ^ msg)
            ~help:"internal compiler error — please report"
            ()
        else
          D.error ~code ~message:msg ~primary:sp ~origin:D.Lowering
            ~language_id:!active_language_id ()))

(** Environment: IR name → (type, CPS variable). Every user binder (let,
    match, helper parameter, script parameter) is alpha-renamed to a fresh
    [cir_<name>_<n>] CPS variable ({!user_var}); [validate] reserves the
    [cir_] prefix, so a user name can never capture a preamble/ledger view
    nor another binder. The source name and span survive in the Source Map
    v3 [loc_map] ({!source_map_locs_of}). *)
type needs = {
  mutable n_inputs : bool;
  mutable n_refinputs : bool;
  mutable n_outputs : bool;
  mutable n_signatories : bool;
  mutable n_range : bool;
  mutable n_lo : bool;  (** a lower-bound fence is used *)
  mutable n_hi : bool;  (** an upper-bound fence is used *)
  mutable n_mint : bool;
  mutable n_mintflat : bool;
  mutable n_certs : bool;
  mutable n_wdrl : bool;
  mutable n_votes : bool;
  mutable n_props : bool;
  mutable n_fee : bool;
  mutable n_txid : bool;
  mutable n_datums : bool;
  mutable n_redeemers : bool;
  mutable n_redeemer : bool;
  mutable n_scriptinfo : bool;
  mutable n_ownref : bool;
  mutable n_datum : bool;
}

let blank_needs () =
  {
    n_inputs = false;
    n_refinputs = false;
    n_outputs = false;
    n_signatories = false;
    n_range = false;
    n_lo = false;
    n_hi = false;
    n_mint = false;
    n_mintflat = false;
    n_certs = false;
    n_wdrl = false;
    n_votes = false;
    n_props = false;
    n_fee = false;
    n_txid = false;
    n_datums = false;
    n_redeemers = false;
    n_redeemer = false;
    n_scriptinfo = false;
    n_ownref = false;
    n_datum = false;
  }


(** Pillar 1D value representation, tracked statically per binder:
    [Rep_native] — primitives ([TUnit]/[TBool]/[TInt]/[TPosixTime]/
    bytes/hashes/BLS) as native UPLC values; [Rep_sop] — native CIP-85
    [Constr] values (records, variants, options, synthetic joins and
    loop accumulators produced by this lowering, containing no wire
    [Data]); [Rep_data] — wire Plutus [BuiltinData] (ledger views,
    shallowly decoded [EDatum]/[ERedeemer]/[DecodeData], opaque data).
    [Rep_sop] coerces to [Rep_data] only at real [Data] boundaries. *)
type val_rep =
  | Rep_native
  | Rep_sop
  | Rep_data
  | Rep_never  (** No value reaches the continuation. *)

type env = (string * (IR.ty * val_rep * string * string list)) list

(** Pillar 1A helper plan: [fp_hidden] are the pre-existing CPS global
    variable names (ledger views, arm-bound vars, decoded script
    parameters) the helper body reads transitively; a shared lambda
    takes them as hidden trailing parameters so it has no free
    variables and works across every [EDispatch] arm. *)
type fn_plan = {
  fp_decl : IR.fn_decl;
  fp_shared : bool;
  fp_cv : string option;
  fp_hidden : string list;
  fp_param_reps : val_rep list;  (** Unified per-parameter reps (1D). *)
  fp_return_rep : val_rep option;  (** Unified return rep (1D). *)
}

type ctx = {
  prog : IR.program;
  mutable counter : int;
  strict_lengths : bool;
  compact_guards : bool;
  guard_unwraps : bool;
  checked_spending_datum : bool;
  debug_labels : bool;
      (** Emit a [trace "<msg> @file:line"] before each error term (for the
          discriminating-reject battery; never in deployable output). *)
  mutable penv : env;  (** Decoded script parameters (helper/body scope). *)
  mutable bound : (string * Cabol_common.Ast.loc) list;
      (** Renamed CPS binder → source span, newest first. *)
  mutable fns : fn_plan list;  (** Pillar 1A helper plan. *)
  mutable rt_asset_qty : bool;  (** [cir_rt_asset_qty] prelude bound *)
  mutable rt_lookup : bool;  (** [cir_rt_lookup_map] prelude bound *)
  mutable mint_groups : bool;  (** Preserve token maps for policy filters. *)
  mutable mint_fold : bool;  (** All mint consumers can use a fold. *)
  mutable mint_lookup_cache : bool;
      (** Two or more policy-guarded mint folds share one preamble
          policy->entries lookup ([cir_mint_by_policy]). *)
  unchecked_signers : bool;
      (** [field_kinds] or [ledger_context] checking is off: existential
          signatory folds may short-circuit on [equalsByteString]
          (Step 2c). [false] in the default strictly-checked build. *)
  elide_field_kinds : bool;
      (** An explicit policy turned [field_kinds] off: [chooseData]
          probes ahead of Data unwraps are elided even in audit
          ([guard_unwraps]) builds. [false] for [None]/all-on. *)
  elide_widths : bool;
      (** [fault_guards] or [payload_shape] is off in an explicit
          policy: FAM-2 byte-length assertions are elided. *)
  elide_user_arity : bool;
      (** [fault_guards] or [payload_shape] is off in an explicit
          policy: exact-arity tail-nil checks on user datum/redeemer
          records, variants and options are elided (constructor tag
          dispatch is kept). *)
  elide_ledger_arity : bool;
      (** [ledger_context] or [txinfo_arity] is off in an explicit
          policy: exact-arity tail-nil checks and tag checks on
          ledger-supplied shapes (TxInfo validity interval/bounds,
          ScriptInfo payloads, the mint map spine) are elided in
          unchecked builds. Ledger shapes are well-formed by
          construction, so business verdicts are unchanged; surplus
          malformed fields are tolerated only in unchecked builds.
          [false] for [None]/all-on policies. *)
  mutable rt_pays : bool;  (** [cir_rt_pays] prelude bound *)
  mutable sink_match_arms : IR.match_arm list option;
      (** Pillar 1C: top-level [EMatchVariant] arms receiving sunk binds. *)
  mutable sink_dispatch_arms : IR.dispatch_arm list option;
      (** Pillar 1C: top-level [EDispatch] arms receiving sunk binds. *)
  mutable sink_needs : needs list;
      (** Per-top-arm ledger needs (index-aligned with the target arms). *)
  mutable sunk : needs;  (** Flags sunk from the global preamble. *)
  mutable apply_sunk :
    (Diagnostic.loc -> needs -> Cabol_cps.Cps_ast.term -> Cabol_cps.Cps_ast.term)
    option;
      (** Sunk-bind wrapper, installed by [lower_with_locs] once the
          preamble helpers are in scope (they sit below the match and
          dispatch lowerings in this file). *)
  mutable rep_returns : (string * val_rep) list;
      (** Helper return reps computed by [analyze_fns] (Pillar 1D). *)
  mutable rep_phase : int;
      (** 0 = param unification, 1 = return computation, 2 = lowering. *)
  mutable rep_inlining : string list;
      (** Inline helpers currently being inferred by [rep_of_expr]
          (cycle guard; newest first). *)
}

let mk_ctx ?(debug_labels = false) ~compact_guards ~guard_unwraps ~checked_spending_datum ~unchecked_signers ~elide_field_kinds ~elide_widths ~elide_user_arity ~elide_ledger_arity prog =
  {
    prog;
    counter = 0;
    compact_guards = compact_guards && not debug_labels;
    checked_spending_datum;
    guard_unwraps;
    strict_lengths =
      (match prog.IR.check_policy with
      | IR.Strict_lengths -> true
      | IR.Lenient_lengths -> false);
    debug_labels;
    penv = [];
    bound = [];
    fns = [];
    rt_asset_qty = false;
    rt_lookup = false;
    mint_groups = false;
    mint_fold = false;
    mint_lookup_cache = false;
    unchecked_signers;
    elide_field_kinds;
    elide_widths;
    elide_user_arity;
    elide_ledger_arity;
    rt_pays = false;
    sink_match_arms = None;
    sink_dispatch_arms = None;
    sink_needs = [];
    sunk = blank_needs ();
    apply_sunk = None;
    rep_returns = [];
    rep_phase = 2;
    rep_inlining = [];
  }

let fresh cx base =
  cx.counter <- cx.counter + 1;
  Printf.sprintf "cir_%s_%d" base cx.counter

(** Join-point continuation name: the [cirjoin_k_] prefix enrolls the
    binding in codegen's emit-once share path (see [Codegen_textual]). *)
let fresh_join cx =
  cx.counter <- cx.counter + 1;
  Printf.sprintf "cirjoin_k_%d" cx.counter

let aloc (s : IR.span) : Cabol_common.Ast.loc =
  {
    filename = s.D.filename;
    line_start = s.D.line_start;
    line_end = s.D.line_end;
    col_start = s.D.col_start;
    col_end = s.D.col_end;
  }

(** Fresh CPS variable for the user binder [x] introduced at [sp]. *)
let user_var cx (sp : IR.span) x =
  let v = fresh cx x in
  cx.bound <- (v, aloc sp) :: cx.bound;
  v

(** [join cx sp k f]: bind [cirjoin_k_<n> [x] = k x] once and hand the
    small join to [f]. Every branch of a multi-use site jumps to the join
    instead of the (large) caller continuation [k], so [k]'s body is
    emitted once, never per branch (BLOCKING-1: the 722x copy blow-up). *)
let join cx sp k f =
  let j = fresh_join cx in
  let x = fresh cx "jx" in
  B.letcont sp j [ x ] (B.cont_app sp k [ B.var sp x ]) (f j)

(** Error term; under [debug_labels] it first traces a stable
    ["<msg> @<file>:<line>"] label so a reject names the check that fired. *)
let cerr cx (sp : IR.span) msg =
  if not cx.debug_labels then B.error sp msg
  else
    let label =
      Printf.sprintf "%s @%s:%d" msg sp.D.filename sp.D.line_start
    in
    (* [trace] is total, so a dead trace is dropped by the optimizer. The
       error is therefore guarded by the trace's own result ([true]), which
       the optimizer cannot evaluate; the else arm is unreachable. *)
    let k = fresh cx "kdbg" in
    let t = fresh cx "dbg" in
    B.letcont sp k [ t ]
      (B.if_ sp (B.var sp t) (B.error sp msg) (B.unit sp))
      (B.prim sp C.PTrace [ B.string sp label; B.bool sp true ] k)

let tenv_of env = List.map (fun (n, (t, _, _, _)) -> (n, t)) env

let tyof cx env e =
  match IR.typeof_expr cx.prog (tenv_of env) e with
  | Ok t -> t
  | Error d -> raise (Lower_error d)

let lookup_var _cx sp env x =
  match List.assoc_opt x env with
  | Some (_, _, cv, _) -> cv
  | None -> fail_l sp "CIR-E-LOWER" ("unbound variable '" ^ x ^ "'")

let plan_of cx f =
  List.find_opt (fun (p : fn_plan) -> p.fp_decl.IR.fn_name = f) cx.fns

let findi_opt p xs =
  let rec go i = function
    | [] -> None
    | x :: rest -> if p i x then Some i else go (i + 1) rest
  in
  go 0 xs

(** Pillar 1C: per-arm needs for a top-level sink-target match arm
    (physical identity on the arms list and the arm body). *)
let sink_match_nd cx arms body =
  match cx.sink_match_arms with
  | Some target when target == arms ->
      let idx = findi_opt (fun _ (a : IR.match_arm) -> a.IR.arm_body == body) arms in
      (match idx with Some i -> List.nth_opt cx.sink_needs i | None -> None)
  | _ -> None

(** Pillar 1C: per-arm needs for a top-level sink-target dispatch arm. *)
let sink_dispatch_nd cx arms idx =
  match cx.sink_dispatch_arms with
  | Some target when target == arms -> List.nth_opt cx.sink_needs idx
  | _ -> None

(** Wrap [term] with sunk binds for [arm_nd] when a sink plan applies. *)
let sunk_wrap_term cx sp arm_nd_opt term =
  match (cx.apply_sunk, arm_nd_opt) with
  | Some f, Some arm_nd -> f sp arm_nd term
  | _ -> term

(** Pillar 1C split-cache evidence: does [e] project (record field,
    TxOut or TxIn) the variable [x], respecting shadowing binders? *)
let expr_projects_on x e =
  let rec go shadowed e =
    if shadowed then false
    else
      match e with
      | IR.EVar _ | IR.EInt _ | IR.EBytes _ | IR.EBool _ | IR.EUnit _
      | IR.EOwnTxOutRef _ | IR.EOwnScriptHash _ | IR.EDatum _ | IR.ERedeemer _
      | IR.EScriptContext _ | IR.EScriptInfo _ | IR.EScriptSubject _ | IR.EScriptInfoArg _ | IR.ETxFee _ | IR.ETxId _
      | IR.ETxCerts _ | IR.ETxVotes _ | IR.ETxProposals _ | IR.ETxMintData _
      | IR.ETxInputs _ | IR.ETxRefInputs _ | IR.ETxOutputs _
      | IR.ETxWithdrawals _ | IR.ETxSignatories _ | IR.ETxRedeemers _
      | IR.ETxDatums _ | IR.EListNil _ | IR.EValidTime _ | IR.EEndpoint _ | IR.EReject _ ->
          false
      | IR.EProject (IR.EVar (y, _), _, _) -> y = x
      | IR.ETxOutProj (_, IR.EVar (y, _), _) -> y = x
      | IR.ETxInProj (_, IR.EVar (y, _), _) -> y = x
      | IR.EProject (r, _, _) -> go false r
      | IR.ETxOutProj (p, r, _) ->
          go false r || List.exists (go false) (IR.txout_payloads p)
      | IR.ETxInProj (p, r, _) ->
          let extra =
            match p with IR.InTxOut q -> IR.txout_payloads q | _ -> []
          in
          go false r || List.exists (go false) extra
      | IR.ELet (y, _, b, body, _) ->
          go false b || go (y = x) body
      | IR.ECall (_, args, _) -> List.exists (go false) args
      | IR.EHalt (a, _) | IR.EUnop (_, a, _) -> go false a
      | IR.EBinop (_, a, b, _) -> go false a || go false b
      | IR.ETernop (_, a, b, c, _) -> go false a || go false b || go false c
      | IR.EIf (c, t, f, _) -> go false c || go false t || go false f
      | IR.EMakeRecord (_, fs, _) -> List.exists (go false) fs
      | IR.EMakeVariant (_, _, fs, _) -> List.exists (go false) fs
      | IR.EMatchVariant (s, arms, _) ->
          go false s
          || List.exists
               (fun a ->
                 go (List.mem x (List.map fst a.IR.binders)) a.IR.arm_body)
               arms
      | IR.EDispatch (arms, _) ->
          List.exists (fun (a : IR.dispatch_arm) -> go false a.IR.dispatch_body) arms
      | IR.EFence (_, d, _) -> go false d
      | IR.ETxDatumLookup (h, _) | IR.ETxRedeemerLookup (h, _)
      | IR.EMapKeys (h, _) | IR.EMapEntries (h, _) | IR.EWithdrawOf (h, _)
      | IR.EListLen (h, _) | IR.EDataKind (h, _) | IR.ERequire (h, _) ->
          go false h
      | IR.EMintQty (a, b, _) | IR.EListMem (a, b, _) ->
          go false a || go false b
      | IR.EFold (s, _) ->
          let user =
            match s.IR.fold_coll with IR.UserList r -> go false r | _ -> false
          in
          let sh = s.IR.fold_elem = x || s.IR.fold_acc = x || s.IR.fold_index = x in
          user || go false s.IR.fold_acc_init
          || (match s.IR.fold_pred with Some p -> go sh p | None -> false)
          || go sh s.IR.fold_body
      | IR.EFindUnique (s, _) ->
          let user =
            match s.IR.find_coll with IR.UserList r -> go false r | _ -> false
          in
          let sh = s.IR.find_elem = x || s.IR.find_index = x in
          user || go sh s.IR.find_pred || go sh s.IR.find_body
      | IR.EMapLookup (m, key, _) -> go false m || go false key
      | IR.EForRange (s, _) ->
          let sh = s.IR.for_acc = x || s.IR.for_index = x in
          go false s.IR.for_lo || go false s.IR.for_hi
          || go false s.IR.for_acc_init
          || (match s.IR.for_stop with Some p -> go sh p | None -> false)
          || go sh s.IR.for_body
      | IR.EMapFold (s, _) ->
          let sh =
            s.IR.map_fold_acc = x || s.IR.map_fold_key = x
            || s.IR.map_fold_value = x
          in
          go false s.IR.map_fold_map || go false s.IR.map_fold_acc_init
          || go sh s.IR.map_fold_body
      | IR.EValueQty (v, a, b, _) -> go false v || go false a || go false b
      | IR.EValueLovelace (v, _) -> go false v
      | IR.EListCons (a, b, _) | IR.EListAt (a, b, _) | IR.EMapAt (a, b, _) ->
          go false a || go false b
      | IR.EListRev (a, _) -> go false a
      | IR.EMatchList (s, _) ->
          let sh = s.IR.ml_head = x || s.IR.ml_tail = x in
          go false s.IR.ml_list || go false s.IR.ml_nil || go sh s.IR.ml_cons
      | IR.EFoldTree (s, _) ->
          go false s.IR.ft_root
          || List.exists
               (fun (a : IR.tree_arm) ->
                 let sh =
                   List.exists
                     (function
                       | IR.TfLeaf (v, _) | IR.TfChild v | IR.TfChildList v ->
                           v = x)
                     a.IR.ta_fields
                 in
                 go sh a.IR.ta_body)
               s.IR.ft_arms
  in
  go false e

let expr_observes ~halt x e =
  let rec go shadowed e =
    if shadowed && not halt then false
    else
      match e with
      | IR.EVar (y, _) -> not halt && y = x
      | IR.EInt _ | IR.EBytes _ | IR.EBool _ | IR.EUnit _
      | IR.EOwnTxOutRef _ | IR.EOwnScriptHash _ | IR.EDatum _ | IR.ERedeemer _
      | IR.EScriptContext _ | IR.EScriptInfo _ | IR.EScriptSubject _ | IR.EScriptInfoArg _ | IR.ETxFee _ | IR.ETxId _
      | IR.ETxCerts _ | IR.ETxVotes _ | IR.ETxProposals _ | IR.ETxMintData _
      | IR.ETxInputs _ | IR.ETxRefInputs _ | IR.ETxOutputs _
      | IR.ETxWithdrawals _ | IR.ETxSignatories _ | IR.ETxRedeemers _
      | IR.ETxDatums _ | IR.EListNil _ | IR.EValidTime _ | IR.EEndpoint _ | IR.EReject _ ->
          false
      | IR.EProject (r, _, _) -> go false r
      | IR.ETxOutProj (p, r, _) ->
          go false r || List.exists (go false) (IR.txout_payloads p)
      | IR.ETxInProj (p, r, _) ->
          let extra =
            match p with IR.InTxOut q -> IR.txout_payloads q | _ -> []
          in
          go false r || List.exists (go false) extra
      | IR.ELet (y, _, b, body, _) ->
          go false b || go (y = x) body
      | IR.ECall (_, args, _) -> List.exists (go false) args
      | IR.EHalt (a, _) -> halt || go false a
      | IR.EUnop (_, a, _) -> go false a
      | IR.EBinop (_, a, b, _) -> go false a || go false b
      | IR.ETernop (_, a, b, c, _) -> go false a || go false b || go false c
      | IR.EIf (c, t, f, _) -> go false c || go false t || go false f
      | IR.EMakeRecord (_, fs, _) -> List.exists (go false) fs
      | IR.EMakeVariant (_, _, fs, _) -> List.exists (go false) fs
      | IR.EMatchVariant (s, arms, _) ->
          go false s
          || List.exists
               (fun a ->
                 go (List.mem x (List.map fst a.IR.binders)) a.IR.arm_body)
               arms
      | IR.EDispatch (arms, _) ->
          List.exists (fun (a : IR.dispatch_arm) -> go false a.IR.dispatch_body) arms
      | IR.EFence (_, d, _) -> go false d
      | IR.ETxDatumLookup (h, _) | IR.ETxRedeemerLookup (h, _)
      | IR.EMapKeys (h, _) | IR.EMapEntries (h, _) | IR.EWithdrawOf (h, _)
      | IR.EListLen (h, _) | IR.EDataKind (h, _) | IR.ERequire (h, _) ->
          go false h
      | IR.EMintQty (a, b, _) | IR.EListMem (a, b, _) ->
          go false a || go false b
      | IR.EFold (s, _) ->
          let user =
            match s.IR.fold_coll with IR.UserList r -> go false r | _ -> false
          in
          let sh = s.IR.fold_elem = x || s.IR.fold_acc = x || s.IR.fold_index = x in
          user || go false s.IR.fold_acc_init
          || (match s.IR.fold_pred with Some p -> go sh p | None -> false)
          || go sh s.IR.fold_body
      | IR.EFindUnique (s, _) ->
          let user =
            match s.IR.find_coll with IR.UserList r -> go false r | _ -> false
          in
          let sh = s.IR.find_elem = x || s.IR.find_index = x in
          user || go sh s.IR.find_pred || go sh s.IR.find_body
      | IR.EMapLookup (m, key, _) -> go false m || go false key
      | IR.EForRange (s, _) ->
          let sh = s.IR.for_acc = x || s.IR.for_index = x in
          go false s.IR.for_lo || go false s.IR.for_hi
          || go false s.IR.for_acc_init
          || (match s.IR.for_stop with Some p -> go sh p | None -> false)
          || go sh s.IR.for_body
      | IR.EMapFold (s, _) ->
          let sh =
            s.IR.map_fold_acc = x || s.IR.map_fold_key = x
            || s.IR.map_fold_value = x
          in
          go false s.IR.map_fold_map || go false s.IR.map_fold_acc_init
          || go sh s.IR.map_fold_body
      | IR.EValueQty (v, a, b, _) -> go false v || go false a || go false b
      | IR.EValueLovelace (v, _) -> go false v
      | IR.EListCons (a, b, _) | IR.EListAt (a, b, _) | IR.EMapAt (a, b, _) ->
          go false a || go false b
      | IR.EListRev (a, _) -> go false a
      | IR.EMatchList (s, _) ->
          let sh = s.IR.ml_head = x || s.IR.ml_tail = x in
          go false s.IR.ml_list || go false s.IR.ml_nil || go sh s.IR.ml_cons
      | IR.EFoldTree (s, _) ->
          go false s.IR.ft_root
          || List.exists
               (fun (a : IR.tree_arm) ->
                 let sh =
                   List.exists
                     (function
                       | IR.TfLeaf (v, _) | IR.TfChild v | IR.TfChildList v ->
                           v = x)
                     a.IR.ta_fields
                 in
                 go sh a.IR.ta_body)
               s.IR.ft_arms
  in
  go false e

let expr_mentions_var = expr_observes ~halt:false
let contains_halt = expr_observes ~halt:true ""

(** B8: split-cache fields live on the variable's own [env] entry
    (fourth component), so shadowing [x] automatically replaces its
    splits — no stale outer fields can leak to an inner binder. *)
let split_field env x i =
  match List.assoc_opt x env with
  | Some (_, _, _, splits) -> List.nth_opt splits i
  | None -> None

(** Partial mention count / substitution for single-use let inlining
    (unchecked builds only, see the [ELet] case in [lower_expr]).
    Returns [None] on any constructor shape not handled here, in
    which case the let is lowered unchanged. Binder shadowing stops
    the descent; [shadowed] tracks names bound between the let and
    the use site so a substituted bound cannot be captured. *)
let rec count_mentions_opt x e =
  let c = count_mentions_opt x in
  let rec sum = function
    | [] -> Some 0
    | e :: rest -> (
        match (c e, sum rest) with Some a, Some b -> Some (a + b) | _ -> None)
  in
  match e with
  | IR.EVar (y, _) -> Some (if y = x then 1 else 0)
  | IR.ELet (y, _, a, b, _) -> (
      match sum [a] with
      | None -> None
      | Some n ->
          if y = x then Some n else Option.map (( + ) n) (c b))
  | IR.ECall (_, args, _) -> sum args
  | IR.EUnop (_, a, _) -> c a
  | IR.EBinop (_, a, b, _) -> sum [a; b]
  | IR.ETernop (_, a, b, cc, _) -> sum [a; b; cc]
  | IR.EIf (a, b, cc, _) -> sum [a; b; cc]
  | IR.EMakeRecord (_, xs, _) -> sum xs
  | IR.EProject (a, _, _) -> c a
  | IR.EMakeVariant (_, _, xs, _) -> sum xs
  | IR.EListCons (a, b, _) -> sum [a; b]
  | IR.EListRev (a, _) -> c a
  | IR.EListAt (a, b, _) -> sum [a; b]
  | IR.EMapAt (a, b, _) -> sum [a; b]
  | IR.EMapKeys (a, _) -> c a
  | IR.EMapEntries (a, _) -> c a
  | IR.EWithdrawOf (a, _) -> c a
  | IR.EMintQty (a, b, _) -> sum [a; b]
  | IR.EListLen (a, _) -> c a
  | IR.EDataKind (a, _) -> c a
  | IR.EListMem (a, b, _) -> sum [a; b]
  | IR.EFence (_, a, _) -> c a
  | IR.ETxDatumLookup (a, _) -> c a
  | IR.ETxRedeemerLookup (a, _) -> c a
  | IR.EMapLookup (a, b, _) -> sum [a; b]
  | IR.EValueQty (a, b, cc, _) -> sum [a; b; cc]
  | IR.EValueLovelace (a, _) -> c a
  | IR.ERequire (a, _) -> c a
  | IR.EHalt (a, _) -> c a
  | IR.EInt _ | IR.EBytes _ | IR.EBool _ | IR.EUnit _ | IR.EOwnTxOutRef _
  | IR.EOwnScriptHash _ | IR.EDatum _ | IR.ERedeemer _ | IR.EScriptContext _
  | IR.EScriptInfo _ | IR.EScriptSubject _ | IR.EScriptInfoArg _
  | IR.ETxFee _ | IR.ETxId _ | IR.ETxCerts _ | IR.ETxVotes _
  | IR.ETxProposals _ | IR.ETxMintData _ | IR.ETxInputs _
  | IR.ETxRefInputs _ | IR.ETxOutputs _ | IR.ETxWithdrawals _
  | IR.ETxSignatories _ | IR.ETxRedeemers _ | IR.ETxDatums _
  | IR.EListNil _ | IR.EValidTime _ | IR.EEndpoint _ | IR.EReject _ -> Some 0
  | _ -> None

let rec subst_once_opt x bound bound_vars shadowed e =
  let s = subst_once_opt x bound bound_vars in
  let rec all = function
    | [] -> Some []
    | a :: rest -> (
        match (s shadowed a, all rest) with
        | Some a', Some rest' -> Some (a' :: rest')
        | _ -> None)
  in
  match e with
  | IR.EVar (y, _) ->
      if y <> x then Some e
      else if List.exists (fun f -> List.mem f shadowed) bound_vars then None
      else Some bound
  | IR.ELet (y, t, a, b, sp) -> (
      match s shadowed a with
      | None -> None
      | Some a' ->
          if y = x then Some (IR.ELet (y, t, a', b, sp))
          else
            Option.map
              (fun b' -> IR.ELet (y, t, a', b', sp))
              (s (y :: shadowed) b))
  | IR.ECall (f, args, sp) ->
      Option.map (fun args' -> IR.ECall (f, args', sp)) (all args)
  | IR.EUnop (op, a, sp) ->
      Option.map (fun a' -> IR.EUnop (op, a', sp)) (s shadowed a)
  | IR.EBinop (op, a, b, sp) -> (
      match (s shadowed a, s shadowed b) with
      | Some a', Some b' -> Some (IR.EBinop (op, a', b', sp))
      | _ -> None)
  | IR.ETernop (op, a, b, cc, sp) -> (
      match all [a; b; cc] with
      | Some [a'; b'; cc'] -> Some (IR.ETernop (op, a', b', cc', sp))
      | _ -> None)
  | IR.EIf (a, b, cc, sp) -> (
      match all [a; b; cc] with
      | Some [a'; b'; cc'] -> Some (IR.EIf (a', b', cc', sp))
      | _ -> None)
  | IR.EMakeRecord (t, xs, sp) ->
      Option.map (fun xs' -> IR.EMakeRecord (t, xs', sp)) (all xs)
  | IR.EProject (a, i, sp) ->
      Option.map (fun a' -> IR.EProject (a', i, sp)) (s shadowed a)
  | IR.EMakeVariant (t, tag, xs, sp) ->
      Option.map (fun xs' -> IR.EMakeVariant (t, tag, xs', sp)) (all xs)
  | IR.EListCons (a, b, sp) -> (
      match (s shadowed a, s shadowed b) with
      | Some a', Some b' -> Some (IR.EListCons (a', b', sp))
      | _ -> None)
  | IR.EListRev (a, sp) ->
      Option.map (fun a' -> IR.EListRev (a', sp)) (s shadowed a)
  | IR.EListAt (a, b, sp) -> (
      match (s shadowed a, s shadowed b) with
      | Some a', Some b' -> Some (IR.EListAt (a', b', sp))
      | _ -> None)
  | IR.EMapAt (a, b, sp) -> (
      match (s shadowed a, s shadowed b) with
      | Some a', Some b' -> Some (IR.EMapAt (a', b', sp))
      | _ -> None)
  | IR.EMapKeys (a, sp) ->
      Option.map (fun a' -> IR.EMapKeys (a', sp)) (s shadowed a)
  | IR.EMapEntries (a, sp) ->
      Option.map (fun a' -> IR.EMapEntries (a', sp)) (s shadowed a)
  | IR.EWithdrawOf (a, sp) ->
      Option.map (fun a' -> IR.EWithdrawOf (a', sp)) (s shadowed a)
  | IR.EMintQty (a, b, sp) -> (
      match (s shadowed a, s shadowed b) with
      | Some a', Some b' -> Some (IR.EMintQty (a', b', sp))
      | _ -> None)
  | IR.EListLen (a, sp) ->
      Option.map (fun a' -> IR.EListLen (a', sp)) (s shadowed a)
  | IR.EDataKind (a, sp) ->
      Option.map (fun a' -> IR.EDataKind (a', sp)) (s shadowed a)
  | IR.EListMem (a, b, sp) -> (
      match (s shadowed a, s shadowed b) with
      | Some a', Some b' -> Some (IR.EListMem (a', b', sp))
      | _ -> None)
  | IR.EFence (f, a, sp) ->
      Option.map (fun a' -> IR.EFence (f, a', sp)) (s shadowed a)
  | IR.ETxDatumLookup (a, sp) ->
      Option.map (fun a' -> IR.ETxDatumLookup (a', sp)) (s shadowed a)
  | IR.ETxRedeemerLookup (a, sp) ->
      Option.map (fun a' -> IR.ETxRedeemerLookup (a', sp)) (s shadowed a)
  | IR.EMapLookup (a, b, sp) -> (
      match (s shadowed a, s shadowed b) with
      | Some a', Some b' -> Some (IR.EMapLookup (a', b', sp))
      | _ -> None)
  | IR.EValueQty (a, b, cc, sp) -> (
      match all [a; b; cc] with
      | Some [a'; b'; cc'] -> Some (IR.EValueQty (a', b', cc', sp))
      | _ -> None)
  | IR.EValueLovelace (a, sp) ->
      Option.map (fun a' -> IR.EValueLovelace (a', sp)) (s shadowed a)
  | IR.ERequire (a, sp) ->
      Option.map (fun a' -> IR.ERequire (a', sp)) (s shadowed a)
  | IR.EHalt (a, sp) ->
      Option.map (fun a' -> IR.EHalt (a', sp)) (s shadowed a)
  | IR.EInt _ | IR.EBytes _ | IR.EBool _ | IR.EUnit _ | IR.EOwnTxOutRef _
  | IR.EOwnScriptHash _ | IR.EDatum _ | IR.ERedeemer _ | IR.EScriptContext _
  | IR.EScriptInfo _ | IR.EScriptSubject _ | IR.EScriptInfoArg _
  | IR.ETxFee _ | IR.ETxId _ | IR.ETxCerts _ | IR.ETxVotes _
  | IR.ETxProposals _ | IR.ETxMintData _ | IR.ETxInputs _
  | IR.ETxRefInputs _ | IR.ETxOutputs _ | IR.ETxWithdrawals _
  | IR.ETxSignatories _ | IR.ETxRedeemers _ | IR.ETxDatums _
  | IR.EListNil _ | IR.EValidTime _ | IR.EEndpoint _ | IR.EReject _ ->
      Some e
  | _ -> None

(** Free-variable names of a decode bound (the tiny forms inlined by
    [lower_expr]): the source variable of a projection/decode. *)
let bound_free_vars = function
  | IR.EProject (IR.EVar (rv, _), _, _) -> [rv]
  | IR.EProject (IR.EUnop (IR.DecodeData _, IR.EVar (rv, _), _), _, _) -> [rv]
  | IR.EUnop (_, IR.EVar (rv, _), _) -> [rv]
  | IR.EUnop (_, IR.EProject (IR.EVar (rv, _), _, _), _) -> [rv]
  | _ -> []

(* ------------------------------------------------------------------ *)
(* Pillar 1D: static representation computation.                      *)
(* ------------------------------------------------------------------ *)

let is_prim_ty = function
  | IR.TUnit | IR.TBool | IR.TInt | IR.TPosixTime | IR.TBytes | IR.THash28
  | IR.THash32 | IR.TAssetName | IR.TBlsG1 | IR.TBlsG2 | IR.TBlsMlResult ->
      true
  | _ -> false

(** Rep of a value freshly [decode_as]-ed from wire [Data]: primitives
    native, everything else shallow [Rep_data]. *)
let rep_of_decoded_ty ty =
  if is_prim_ty ty then Rep_native else Rep_data

let default_rep ty = rep_of_decoded_ty ty

(** Only returning branches constrain the join. When their representations
    differ the [Rep_sop] side coerces to [Rep_data]. *)
let unify_rep a b =
  match a, b with
  | Rep_never, r | r, Rep_never -> r
  | _ -> if a = b then a else Rep_data

(** Binder rep for a field extracted from a [Rep_sop] scrutinee. *)
let sop_binder_rep ty =
  if is_prim_ty ty then Rep_native
  else
    match ty with
    | IR.TRecord _ | IR.TVariant _ | IR.TOption _ -> Rep_sop
    | _ -> Rep_data

(** Pillar 1D SOP-construction condition: every field whose binder
    rep would be [Rep_sop]/[Rep_native] must be produced non-[Rep_data];
    fields whose binder rep is [Rep_data] (opaque/list/map/tuple) may
    hold wire [Data] inside the SOP [Constr]. *)
let sop_fields_ok tys reps =
  List.length tys = List.length reps
  && List.for_all2
       (fun ty r -> r <> Rep_data || sop_binder_rep ty = Rep_data)
       tys reps

(** Rep of a fold/find element variable for a collection. *)
let fold_elem_rep cx env coll =
  match coll with
  | IR.TxSignatories -> Rep_native
  | IR.UserList e -> (
      match tyof cx env e with
      | IR.TList t -> rep_of_decoded_ty t
      | IR.TMap _ -> Rep_data
      | IR.TOpaqueData -> Rep_data
      | _ -> Rep_data)
  | _ -> Rep_data

let txout_proj_rep = function
  | IR.OutPaymentPkh | IR.OutScriptHash | IR.OutPaysPkh _ | IR.OutPaysScript _
  | IR.OutLovelace | IR.OutAsset _ | IR.OutDatumHash | IR.OutHasInlineDatum ->
      Rep_native
  | IR.OutAddressData | IR.OutInlineDatum | IR.OutValueData -> Rep_data

(** Static [val_rep] of an expression in [env] (Pillar 1D). Purely a
    compile-time property of the lowering's own construction: [Rep_sop]
    is claimed only for values built by [EMakeRecord]/[EMakeVariant]
    (all fields non-[Rep_data]), SOP options from [EMapLookup] over a
    primitive element type, variables bound to such values, and joins
    whose producers are all [Rep_sop]. Everything wire-sourced stays
    [Rep_data], so [EDatum]/[ERedeemer]/[DecodeData] remain shallow. *)
let rec rep_of_expr cx env e =
  let tyof_e env x = tyof cx env x in
  let rec go env e =
    match e with
    | IR.EInt _ | IR.EBytes _ | IR.EBool _ | IR.EUnit _ -> Rep_native
    | IR.EVar (x, _) -> (
        match List.assoc_opt x env with
        | Some (_, r, _, _) -> r
        | None ->
            fail_l (IR.span_of_expr e) "CIR-E-LOWER"
              ("unbound variable '" ^ x ^ "' in rep analysis"))
    | IR.ELet (x, ty, b, body, _) ->
        go ((x, (ty, go env b, "", [])) :: env) body
    | IR.ECall (f, args, _) ->
        let arg_reps = List.map (go env) args in
        let shared =
          match plan_of cx f with Some p -> p.fp_shared | None -> false
        in
        if shared then
          (* Shared callees are emitted once behind a coercion at each
             call site, so the single unified return rep (computed with
             the unified parameter reps) is the contract. *)
          (match List.assoc_opt f cx.rep_returns with
           | Some r -> r
           | None -> default_rep (tyof_e env e))
        else (
          (* Inline callees are expanded at each site with the actual
             argument values: their result rep must be inferred from
             the actual argument reps here, never reused from a cache
             computed for the unified parameter reps (which may be
             [Rep_data] where this site passes [Rep_sop], or vice
             versa). The cycle guard falls back to the wire default
             for a (statically unreachable) inline recursion cycle. *)
          match IR.find_fn cx.prog f with
          | None -> default_rep (tyof_e env e)
          | Some decl ->
              if List.mem f cx.rep_inlining then
                default_rep (tyof_e env e)
              else (
                cx.rep_inlining <- f :: cx.rep_inlining;
                let env' =
                  List.fold_left2
                    (fun acc (pn, pt) pr -> (pn, (pt, pr, "", [])) :: acc)
                    cx.penv decl.IR.fn_params arg_reps
                in
                let r = go env' decl.IR.fn_body in
                cx.rep_inlining <- List.tl cx.rep_inlining;
                r))
    | IR.EUnop (op, _, _) -> (
        match op with
        | IR.EncodeData _ | IR.IData | IR.BData | IR.ListData | IR.MapData
        | IR.UnConstrFields | IR.UnListData | IR.UnMapData ->
            Rep_data
        | IR.DecodeData t -> rep_of_decoded_ty t
        | _ -> Rep_native)
    | IR.EBinop (op, _, _, _) -> (
        match op with IR.ConstrData -> Rep_data | _ -> Rep_native)
    | IR.ETernop (_, _, _, _, _) -> Rep_native
    | IR.EIf (_, t, f, _) -> unify_rep (go env t) (go env f)
    | IR.EMakeRecord (ty, fs, _) ->
        let tys =
          match ty with
          | IR.TRecord { fields = rfields; _ } -> List.map snd rfields
          | _ -> []
        in
        if sop_fields_ok tys (List.map (go env) fs) then Rep_sop
        else Rep_data
    | IR.EProject (r, i, _) -> (
        let rt = tyof_e env r in
        let ft =
          match rt with
          | IR.TRecord { fields = rfields; _ } -> (
              match List.nth_opt rfields i with
              | Some (_, t) -> t
              | None -> IR.TOpaqueData)
          | IR.TTuple ts -> (
              match List.nth_opt ts i with Some t -> t | None -> IR.TOpaqueData)
          | _ -> IR.TOpaqueData
        in
        if go env r = Rep_sop then sop_binder_rep ft
        else rep_of_decoded_ty ft)
    | IR.EMakeVariant (ty, tag, fs, _) ->
        let tys =
          match ty with
          | IR.TVariant { arms = varms; _ } -> (
              match
                List.find_opt
                  (fun (a : IR.variant_arm) -> a.arm_tag = tag) varms
              with
              | Some arm -> List.map snd arm.arm_fields
              | None -> [])
          | _ -> []
        in
        if sop_fields_ok tys (List.map (go env) fs) then Rep_sop
        else Rep_data
    | IR.EMatchVariant (s, arms, _) ->
        let sr = go env s in
        let binder_rep t =
          if sr = Rep_sop then sop_binder_rep t else rep_of_decoded_ty t
        in
        List.fold_left
          (fun acc (a : IR.match_arm) ->
            let env' =
              List.fold_left
                (fun acc2 (bn, bt) -> (bn, (bt, binder_rep bt, "", [])) :: acc2)
                env a.IR.binders
            in
            unify_rep acc (go env' a.IR.arm_body))
          (match arms with
          | [] -> Rep_native
          | a :: _ ->
              let env' =
                List.fold_left
                  (fun acc2 (bn, bt) -> (bn, (bt, binder_rep bt, "", [])) :: acc2)
                  env a.IR.binders
              in
              go env' a.IR.arm_body)
          (match arms with [] -> [] | _ :: rest -> rest)
    | IR.EDispatch (arms, _) ->
        List.fold_left
          (fun acc (a : IR.dispatch_arm) ->
            unify_rep acc (go env a.IR.dispatch_body))
          (match arms with
          | [] -> Rep_native
          | a :: _ -> go env a.IR.dispatch_body)
          (match arms with [] -> [] | _ :: rest -> rest)
    | IR.EOwnTxOutRef _ -> Rep_data
    | IR.EOwnScriptHash _ -> Rep_native
    | IR.EDatum (t, _) | IR.ERedeemer (t, _) -> rep_of_decoded_ty t
    | IR.EScriptContext _ | IR.EScriptInfo _ | IR.EScriptSubject _ | IR.EScriptInfoArg _ -> Rep_data
    | IR.ETxFee _ | IR.ETxId _ -> Rep_native
    | IR.ETxDatumLookup _ | IR.ETxRedeemerLookup _ -> Rep_data
    | IR.ETxCerts _ | IR.ETxVotes _ | IR.ETxProposals _ | IR.ETxMintData _ ->
        Rep_data
    | IR.EMapKeys _ | IR.EMapEntries _ -> Rep_data
    | IR.ETxInputs _ | IR.ETxRefInputs _ | IR.ETxOutputs _
    | IR.ETxWithdrawals _ | IR.ETxSignatories _ | IR.ETxRedeemers _
    | IR.ETxDatums _ | IR.EListNil _ | IR.EListCons _ | IR.EListRev _ ->
        Rep_data
    | IR.EListAt (xs, _, _) -> (
        match tyof_e env xs with
        | IR.TList t -> if is_prim_ty t then Rep_sop else Rep_data
        | _ -> Rep_data)
    | IR.EMapAt _ -> Rep_data
    | IR.EMatchList (s, _) ->
        let elem =
          match tyof_e env s.IR.ml_list with
          | IR.TList t -> t
          | _ -> IR.TOpaqueData
        in
        let env' =
          (s.IR.ml_head, (elem, rep_of_decoded_ty elem, "", []))
          :: (s.IR.ml_tail, (IR.TList elem, Rep_data, "", []))
          :: env
        in
        unify_rep (go env s.IR.ml_nil) (go env' s.IR.ml_cons)
    | IR.EFoldTree (s, _) -> fold_tree_rep cx env s
    | IR.EWithdrawOf _ | IR.EMintQty _ | IR.EValueQty _ | IR.EValueLovelace _
    | IR.EListLen _ | IR.EDataKind _ | IR.EListMem _ ->
        Rep_native
    | IR.EValidTime _ -> Rep_data
    | IR.EEndpoint _ | IR.EFence _ -> Rep_native
    | IR.ETxOutProj (p, _, _) -> txout_proj_rep p
    | IR.ETxInProj (p, _, _) -> (
        match p with
        | IR.InOutRef | IR.InOutput -> Rep_data
        | IR.InTxOut q -> txout_proj_rep q
        | IR.InOutRefTxId | IR.InOutRefIdx -> Rep_native)
    | IR.EFold (s, _) ->
        let init_rep = go env s.IR.fold_acc_init in
        let erep = fold_elem_rep cx env s.IR.fold_coll in
        let env' =
          (s.IR.fold_acc, (s.IR.fold_acc_ty, init_rep, "", []))
          :: (s.IR.fold_elem, (fold_elem_ty_of cx env s, erep, "", []))
          :: (s.IR.fold_index, (IR.TInt, Rep_native, "", []))
          :: env
        in
        unify_rep init_rep (go env' s.IR.fold_body)
    | IR.EFindUnique (s, _) ->
        let erep = fold_elem_rep cx env s.IR.find_coll in
        let env' =
          (s.IR.find_elem, (fold_elem_ty_of_find cx env s, erep, "", []))
          :: (s.IR.find_index, (IR.TInt, Rep_native, "", []))
          :: env
        in
        go env' s.IR.find_body
    | IR.EMapLookup (m, _, _) -> (
        match tyof_e env m with
        | IR.TMap { value; _ } ->
            if is_prim_ty value then Rep_sop else Rep_data
        | _ -> Rep_data)
    | IR.EForRange (s, _) ->
        let init_rep = go env s.IR.for_acc_init in
        let env' =
          (s.IR.for_acc, (s.IR.for_acc_ty, init_rep, "", []))
          :: (s.IR.for_index, (IR.TInt, Rep_native, "", []))
          :: env
        in
        unify_rep init_rep (go env' s.IR.for_body)
    | IR.EMapFold (s, _) ->
        let kt, vt =
          match tyof_e env s.IR.map_fold_map with
          | IR.TMap { key = kt; value = vt } -> (kt, vt)
          | _ -> (IR.TOpaqueData, IR.TOpaqueData)
        in
        let init_rep = go env s.IR.map_fold_acc_init in
        let env' =
          (s.IR.map_fold_acc, (s.IR.map_fold_acc_ty, init_rep, "", []))
          :: (s.IR.map_fold_key, (kt, rep_of_decoded_ty kt, "", []))
          :: (s.IR.map_fold_value, (vt, rep_of_decoded_ty vt, "", []))
          :: env
        in
        unify_rep init_rep (go env' s.IR.map_fold_body)
    | IR.ERequire _ -> Rep_native
    | IR.EHalt _ | IR.EReject _ -> Rep_never
  in
  go env e

and fold_elem_ty_of cx env s =
  fold_elem_ty_of_coll cx env s.IR.fold_coll

and fold_elem_ty_of_find cx env s =
  fold_elem_ty_of_coll cx env s.IR.find_coll

and fold_elem_ty_of_coll cx env coll =
  match coll with
  | IR.UserList e -> (
      match tyof cx env e with
      | IR.TList t -> t
      | IR.TMap { key; value } -> IR.TTuple [ key; value ]
      | IR.TOpaqueData -> IR.TOpaqueData
      | _ -> IR.TOpaqueData)
  | c -> IR.collection_elem_ty c

(** Result rep of an [EFoldTree]: the child binder rep is the fold
    result rep itself, so it is a fixpoint over the arm-body reps
    (leaves decode shallow, child lists are [Rep_data] lists). The
    iteration starts at [Rep_data] — the stable, always-sound
    starting point (arm results then coerce SOP→Data at the return)
    — and descends only to a verified fixpoint; failure to settle
    within the depth cap falls back to [Rep_data]. *)
and fold_tree_rep cx env s =
  let arm_env child_rep (a : IR.tree_arm) =
    List.fold_left
      (fun acc spec ->
        match spec with
        | IR.TfLeaf (v, ty) -> (v, (ty, rep_of_decoded_ty ty, "", [])) :: acc
        | IR.TfChild v -> (v, (s.IR.ft_result_ty, child_rep, "", [])) :: acc
        | IR.TfChildList v ->
            (v, (IR.TList s.IR.ft_result_ty, Rep_data, "", [])) :: acc)
      env a.IR.ta_fields
  in
  let joined child_rep =
    match s.IR.ft_arms with
    | [] -> Rep_data
    | a :: rest ->
        List.fold_left
          (fun acc (x : IR.tree_arm) ->
            unify_rep acc (rep_of_expr cx (arm_env child_rep x) x.IR.ta_body))
          (rep_of_expr cx (arm_env child_rep a) a.IR.ta_body)
          rest
  in
  let rec fix child_rep depth =
    let j = joined child_rep in
    if j = child_rep then j
    else if depth <= 0 then Rep_data
    else fix j (depth - 1)
  in
  fix Rep_data 4

(* ------------------------------------------------------------------ *)
(* Needs analysis (decode-once preamble).                             *)
(* ------------------------------------------------------------------ *)

let need_coll nd = function
  | IR.TxInputs -> nd.n_inputs <- true
  | IR.TxRefInputs -> nd.n_refinputs <- true
  | IR.TxOutputs -> nd.n_outputs <- true
  | IR.TxSignatories -> nd.n_signatories <- true
  | IR.TxMintFlattened ->
      nd.n_mint <- true;
      nd.n_mintflat <- true
  | IR.TxWithdrawals -> nd.n_wdrl <- true
  | IR.TxCerts -> nd.n_certs <- true
  | IR.TxVotes -> nd.n_votes <- true
  | IR.TxProposals -> nd.n_props <- true
  | IR.TxRedeemers -> nd.n_redeemers <- true
  | IR.TxDatums -> nd.n_datums <- true
  | IR.UserList _ -> ()

let rec mark_expr nd e =
  match e with
  | IR.EInt _ | IR.EBytes _ | IR.EBool _ | IR.EUnit _ | IR.EVar _ -> ()
  | IR.ELet (_, _, b, body, _) ->
      mark_expr nd b;
      mark_expr nd body
  | IR.ECall (_, args, _) -> List.iter (mark_expr nd) args
  | IR.EHalt (a, _) | IR.EUnop (_, a, _) -> mark_expr nd a
  | IR.EBinop (_, a, b, _) ->
      mark_expr nd a;
      mark_expr nd b
  | IR.ETernop (_, a, b, c, _) ->
      mark_expr nd a;
      mark_expr nd b;
      mark_expr nd c
  | IR.EIf (c, t, f, _) ->
      mark_expr nd c;
      mark_expr nd t;
      mark_expr nd f
  | IR.EMakeRecord (_, fs, _) -> List.iter (mark_expr nd) fs
  | IR.EProject (e, _, _) -> mark_expr nd e
  | IR.EMakeVariant (_, _, fs, _) -> List.iter (mark_expr nd) fs
  | IR.EMatchVariant (e, arms, _) ->
      mark_expr nd e;
      List.iter (fun a -> mark_expr nd a.IR.arm_body) arms
  | IR.EOwnTxOutRef _ ->
      nd.n_scriptinfo <- true;
      nd.n_ownref <- true
  | IR.EOwnScriptHash _ ->
      nd.n_scriptinfo <- true;
      nd.n_ownref <- true;
      nd.n_inputs <- true
  | IR.EDatum _ ->
      nd.n_scriptinfo <- true;
      nd.n_datum <- true
  | IR.ERedeemer _ -> nd.n_redeemer <- true
  | IR.EScriptContext _ -> ()
  | IR.EScriptInfo _ | IR.EScriptSubject _ | IR.EScriptInfoArg _ -> nd.n_scriptinfo <- true
  | IR.ETxFee _ -> nd.n_fee <- true
  | IR.ETxId _ -> nd.n_txid <- true
  | IR.ETxDatumLookup (h, _) ->
      nd.n_datums <- true;
      mark_expr nd h
  | IR.ETxRedeemerLookup (p, _) ->
      nd.n_redeemers <- true;
      mark_expr nd p
  | IR.ETxCerts _ -> nd.n_certs <- true
  | IR.ETxVotes _ -> nd.n_votes <- true
  | IR.ETxProposals _ -> nd.n_props <- true
  | IR.ETxMintData _ -> nd.n_mint <- true
  | IR.ETxInputs _ -> nd.n_inputs <- true
  | IR.ETxRefInputs _ -> nd.n_refinputs <- true
  | IR.ETxOutputs _ -> nd.n_outputs <- true
  | IR.ETxWithdrawals _ -> nd.n_wdrl <- true
  | IR.ETxSignatories _ -> nd.n_signatories <- true
  | IR.ETxRedeemers _ -> nd.n_redeemers <- true
  | IR.ETxDatums _ -> nd.n_datums <- true
  | IR.EListNil _ -> ()
  | IR.EListCons (a, b, _) | IR.EListAt (a, b, _) | IR.EMapAt (a, b, _) ->
      mark_expr nd a;
      mark_expr nd b
  | IR.EListRev (a, _) -> mark_expr nd a
  | IR.EMatchList (s, _) ->
      mark_expr nd s.IR.ml_list;
      mark_expr nd s.IR.ml_nil;
      mark_expr nd s.IR.ml_cons
  | IR.EFoldTree (s, _) ->
      mark_expr nd s.IR.ft_root;
      List.iter (fun (a : IR.tree_arm) -> mark_expr nd a.IR.ta_body) s.IR.ft_arms
  | IR.EMapKeys (m, _) | IR.EMapEntries (m, _) -> mark_expr nd m
  | IR.EWithdrawOf (c, _) ->
      nd.n_wdrl <- true;
      mark_expr nd c
  | IR.EMintQty (a, b, _) ->
      nd.n_mint <- true;
      mark_expr nd a;
      mark_expr nd b
  | IR.EListLen (e, _) -> mark_expr nd e
  | IR.EDataKind (e, _) -> mark_expr nd e
  | IR.EListMem (a, b, _) ->
      mark_expr nd a;
      mark_expr nd b
  | IR.EDispatch (arms, _) ->
      nd.n_scriptinfo <- true;
      List.iter (fun (a : IR.dispatch_arm) -> mark_expr nd a.IR.dispatch_body) arms
  | IR.EValidTime _ -> nd.n_range <- true
  | IR.EEndpoint (side, _) ->
      nd.n_range <- true;
      (match side with `Lower -> nd.n_lo <- true | `Upper -> nd.n_hi <- true)
  | IR.EFence (fence, d, _) ->
      nd.n_range <- true;
      (match fence with
      | IR.StartsAtOrAfter | IR.StartsAfter -> nd.n_lo <- true
      | IR.EndsBefore | IR.EndsAtOrBefore -> nd.n_hi <- true);
      mark_expr nd d
  | IR.ETxOutProj (p, e, _) -> (
      mark_expr nd e;
      List.iter (mark_expr nd) (IR.txout_payloads p))
  | IR.ETxInProj (p, e, _) -> (
      mark_expr nd e;
      match p with
      | IR.InTxOut q -> List.iter (mark_expr nd) (IR.txout_payloads q)
      | _ -> ())
  | IR.EFold (s, _) ->
      need_coll nd s.IR.fold_coll;
      (match s.IR.fold_coll with
      | IR.UserList e -> mark_expr nd e
      | _ -> ());
      mark_expr nd s.IR.fold_acc_init;
      (match s.IR.fold_pred with
      | Some p -> mark_expr nd p
      | None -> ());
      mark_expr nd s.IR.fold_body
  | IR.EFindUnique (s, _) ->
      need_coll nd s.IR.find_coll;
      (match s.IR.find_coll with
      | IR.UserList e -> mark_expr nd e
      | _ -> ());
      mark_expr nd s.IR.find_pred;
      mark_expr nd s.IR.find_body
  | IR.EMapLookup (m, key, _) ->
      mark_expr nd m;
      mark_expr nd key
  | IR.EForRange (s, _) ->
      mark_expr nd s.IR.for_lo;
      mark_expr nd s.IR.for_hi;
      mark_expr nd s.IR.for_acc_init;
      Option.iter (mark_expr nd) s.IR.for_stop;
      mark_expr nd s.IR.for_body
  | IR.EMapFold (s, _) ->
      mark_expr nd s.IR.map_fold_map;
      mark_expr nd s.IR.map_fold_acc_init;
      mark_expr nd s.IR.map_fold_body
  | IR.EValueQty (v, a, b, _) ->
      mark_expr nd v;
      mark_expr nd a;
      mark_expr nd b
  | IR.EValueLovelace (v, _) -> mark_expr nd v
  | IR.ERequire (e, _) -> mark_expr nd e
  | IR.EReject _ -> ()

let compute_needs prog =
  let nd = blank_needs () in
  (match prog.IR.purpose with
  | Some _ -> nd.n_scriptinfo <- true
  | None -> ());
  List.iter (fun f -> mark_expr nd f.IR.fn_body) prog.IR.fns;
  mark_expr nd prog.IR.body;
  nd

let needed_txinfo_fields prog =
  let nd = compute_needs prog in
  let acc = ref [] in
  let add b i = if b then acc := i :: !acc in
  add nd.n_inputs 0;
  add nd.n_refinputs 1;
  add nd.n_outputs 2;
  add nd.n_fee 3;
  add nd.n_mint 4;
  add nd.n_certs 5;
  add nd.n_wdrl 6;
  add nd.n_range 7;
  add nd.n_signatories 8;
  add nd.n_redeemers 9;
  add nd.n_datums 10;
  add nd.n_txid 11;
  add nd.n_votes 12;
  add nd.n_props 13;
  List.sort compare !acc

(* ------------------------------------------------------------------ *)
(* Pillar 1A: helper reachability / call-count / hidden-global scan.  *)
(* ------------------------------------------------------------------ *)

type scan = {
  sc_calls : string list;
  sc_globals : string list;
  sc_nodes : int;
}

let scan_expr ?purpose penv e =
  let coll_global = function
    | IR.TxInputs -> [ "cir_inputs" ]
    | IR.TxRefInputs -> [ "cir_refinputs" ]
    | IR.TxOutputs -> [ "cir_outputs" ]
    | IR.TxSignatories -> [ "cir_signatories" ]
    | IR.TxMintFlattened -> [ "cir_mint_flat" ]
    | IR.TxWithdrawals -> [ "cir_tx_6" ]
    | IR.TxCerts -> [ "cir_certs" ]
    | IR.TxVotes -> [ "cir_tx_12" ]
    | IR.TxProposals -> [ "cir_proposals" ]
    | IR.TxRedeemers -> [ "cir_tx_9" ]
    | IR.TxDatums -> [ "cir_tx_10" ]
    | IR.UserList _ -> []
  in
  let rec go e =
    let sub es =
      List.fold_left
        (fun acc x ->
          let s = go x in
          {
            sc_calls = s.sc_calls @ acc.sc_calls;
            sc_globals = s.sc_globals @ acc.sc_globals;
            sc_nodes = s.sc_nodes + acc.sc_nodes;
          })
        { sc_calls = []; sc_globals = []; sc_nodes = 0 }
        es
    in
    let one s g = { s with sc_globals = g @ s.sc_globals; sc_nodes = s.sc_nodes + 1 } in
    match e with
    | IR.EInt _ | IR.EBytes _ | IR.EBool _ | IR.EUnit _ -> one (sub []) []
    | IR.EVar (x, _) ->
        let g =
          match List.assoc_opt x penv with Some (_, _, cv, _) -> [ cv ] | None -> []
        in
        one (sub []) g
    | IR.ELet (_, _, b, body, _) -> one (sub [ b; body ]) []
    | IR.ECall (f, args, _) ->
        let s = sub args in
        { s with sc_calls = f :: s.sc_calls; sc_nodes = s.sc_nodes + 1 }
    | IR.EHalt (a, _) | IR.EUnop (_, a, _) -> one (sub [ a ]) []
    | IR.EBinop (_, a, b, _) -> one (sub [ a; b ]) []
    | IR.ETernop (_, a, b, c, _) -> one (sub [ a; b; c ]) []
    | IR.EIf (c, t, f, _) -> one (sub [ c; t; f ]) []
    | IR.EMakeRecord (_, fs, _) -> one (sub fs) []
    | IR.EProject (r, _, _) -> one (sub [ r ]) []
    | IR.EMakeVariant (_, _, fs, _) -> one (sub fs) []
    | IR.EMatchVariant (s, arms, _) ->
        one (sub (s :: List.map (fun a -> a.IR.arm_body) arms)) []
    | IR.EOwnTxOutRef _ -> one (sub []) [ "cir_ownref" ]
    | IR.EOwnScriptHash _ -> one (sub []) [ "cir_ownref"; "cir_inputs" ]
    | IR.EDatum _ -> one (sub []) [ "cir_datum_raw" ]
    | IR.ERedeemer _ -> one (sub []) [ "cir_redeemer_raw" ]
    | IR.EScriptSubject _ -> one (sub []) [ "cir_subject" ]
    | IR.EScriptInfoArg (IR.SISpendingDatum, _) when purpose = Some SC.Spending ->
        one (sub []) [ "cir_si_fields" ]
    | IR.EScriptContext _ -> one (sub []) [ "cir_ctx" ]
    | IR.EScriptInfo _ | IR.EScriptInfoArg _ -> one (sub []) [ "cir_scriptinfo" ]
    | IR.ETxFee _ -> one (sub []) [ "cir_tx_3" ]
    | IR.ETxId _ -> one (sub []) [ "cir_tx_11" ]
    | IR.ETxDatumLookup (h, _) -> one (sub [ h ]) [ "cir_tx_10" ]
    | IR.ETxRedeemerLookup (p, _) -> one (sub [ p ]) [ "cir_tx_9" ]
    | IR.ETxCerts _ -> one (sub []) [ "cir_tx_5" ]
    | IR.ETxVotes _ -> one (sub []) [ "cir_tx_12" ]
    | IR.ETxProposals _ -> one (sub []) [ "cir_tx_13" ]
    | IR.ETxMintData _ -> one (sub []) [ "cir_tx_4" ]
    | IR.ETxInputs _ -> one (sub []) [ "cir_tx_0" ]
    | IR.ETxRefInputs _ -> one (sub []) [ "cir_tx_1" ]
    | IR.ETxOutputs _ -> one (sub []) [ "cir_tx_2" ]
    | IR.ETxWithdrawals _ -> one (sub []) [ "cir_tx_6" ]
    | IR.ETxSignatories _ -> one (sub []) [ "cir_tx_8" ]
    | IR.ETxRedeemers _ -> one (sub []) [ "cir_tx_9" ]
    | IR.ETxDatums _ -> one (sub []) [ "cir_tx_10" ]
    | IR.EListNil _ -> one (sub []) []
    | IR.EListCons (a, b, _) | IR.EListAt (a, b, _) | IR.EMapAt (a, b, _) ->
        one (sub [ a; b ]) []
    | IR.EListRev (a, _) -> one (sub [ a ]) []
    | IR.EMatchList (s, _) ->
        one (sub [ s.IR.ml_list; s.IR.ml_nil; s.IR.ml_cons ]) []
    | IR.EFoldTree (s, _) ->
        one
          (sub (s.IR.ft_root :: List.map (fun (a : IR.tree_arm) -> a.IR.ta_body) s.IR.ft_arms))
          []
    | IR.EMapKeys (m, _) | IR.EMapEntries (m, _) -> one (sub [ m ]) []
    | IR.EWithdrawOf (c, _) -> one (sub [ c ]) [ "cir_tx_6" ]
    | IR.EMintQty (a, b, _) -> one (sub [ a; b ]) [ "cir_tx_4" ]
    | IR.EListLen (x, _) -> one (sub [ x ]) []
    | IR.EDataKind (x, _) -> one (sub [ x ]) []
    | IR.EListMem (a, b, _) -> one (sub [ a; b ]) []
    | IR.EDispatch (arms, _) ->
        let s =
          sub (List.map (fun (a : IR.dispatch_arm) -> a.IR.dispatch_body) arms)
        in
        (* B11: [cir_subject]/[cir_ownref]/[cir_datum_raw] are bound
           locally inside each arm by [bind_arm_fields]; bubbling them
           into a shared helper's hidden globals would pass unbound
           variables at call sites (notably under [prog.purpose = None]). *)
        let filtered =
          List.filter
            (fun g ->
              g <> "cir_subject" && g <> "cir_ownref" && g <> "cir_datum_raw")
            s.sc_globals
        in
        { s with sc_globals = "cir_scriptinfo" :: filtered; sc_nodes = s.sc_nodes + 1 }
    | IR.EEndpoint (side, _) ->
        one (sub [])
          (match side with
           | `Lower -> [ "cir_lo"; "cir_lo_fin" ]
           | `Upper -> [ "cir_hi"; "cir_hi_fin" ])
    | IR.EValidTime _ -> one (sub []) [ "cir_tx_7" ]
    | IR.EFence (fence, d, _) ->
        let g =
          match fence with
          | IR.StartsAtOrAfter | IR.StartsAfter -> [ "cir_lo"; "cir_lo_fin" ]
          | IR.EndsBefore | IR.EndsAtOrBefore -> [ "cir_hi"; "cir_hi_fin" ]
        in
        one (sub [ d ]) g
    | IR.ETxOutProj (p, x, _) -> one (sub (x :: IR.txout_payloads p)) []
    | IR.ETxInProj (p, x, _) -> (
        let extra =
          match p with
          | IR.InTxOut q -> IR.txout_payloads q
          | _ -> []
        in
        one (sub (x :: extra)) [])
    | IR.EFold (s, _) ->
        let user =
          match s.IR.fold_coll with IR.UserList x -> [ x ] | _ -> []
        in
        let pre = match s.IR.fold_pred with Some p -> [ p ] | None -> [] in
        one
          (sub (user @ s.IR.fold_acc_init :: pre @ [ s.IR.fold_body ]))
          (coll_global s.IR.fold_coll)
    | IR.EFindUnique (s, _) ->
        let user =
          match s.IR.find_coll with IR.UserList x -> [ x ] | _ -> []
        in
        one
          (sub (user @ [ s.IR.find_pred; s.IR.find_body ]))
          (coll_global s.IR.find_coll)
    | IR.EMapLookup (m, key, _) -> one (sub [ m; key ]) []
    | IR.EForRange (s, _) ->
        one (sub ([ s.IR.for_lo; s.IR.for_hi; s.IR.for_acc_init; s.IR.for_body ]
                  @ Option.to_list s.IR.for_stop)) []
    | IR.EMapFold (s, _) ->
        one (sub [ s.IR.map_fold_map; s.IR.map_fold_acc_init; s.IR.map_fold_body ]) []
    | IR.EValueQty (v, a, b, _) -> one (sub [ v; a; b ]) []
    | IR.EValueLovelace (v, _) -> one (sub [ v ]) []
    | IR.ERequire (x, _) -> one (sub [ x ]) []
    | IR.EReject _ -> one (sub []) []
  in
  go e

let dedup_stable xs =
  let seen = ref [] in
  List.filter
    (fun x ->
      if List.mem x !seen then false
      else (seen := x :: !seen; true))
    xs

(* Lexical walker threading [env] (for [rep_of_expr] at call sites)
   and visiting every [ECall] with its argument list. Used by the
   Pillar 1D parameter-rep unification in [analyze_fns]. *)
let rec walk_reps cx env e visit =
  let w env' x = walk_reps cx env' x visit in
  match e with
  | IR.EInt _ | IR.EBytes _ | IR.EBool _ | IR.EUnit _ | IR.EVar _
  | IR.EOwnTxOutRef _ | IR.EOwnScriptHash _ | IR.EDatum _ | IR.ERedeemer _
  | IR.EScriptContext _ | IR.EScriptInfo _ | IR.EScriptSubject _ | IR.EScriptInfoArg _ | IR.ETxFee _ | IR.ETxId _
  | IR.ETxCerts _ | IR.ETxVotes _ | IR.ETxProposals _ | IR.ETxMintData _
  | IR.ETxInputs _ | IR.ETxRefInputs _ | IR.ETxOutputs _
  | IR.ETxWithdrawals _ | IR.ETxSignatories _ | IR.ETxRedeemers _
  | IR.ETxDatums _ | IR.EListNil _ | IR.EValidTime _ | IR.EEndpoint _ | IR.EReject _ ->
      ()
  | IR.ELet (x, ty, b, body, _) ->
      w env b;
      w ((x, (ty, rep_of_expr cx env b, "", [])) :: env) body
  | IR.ECall (f, args, _) ->
      visit env f args;
      List.iter (w env) args
  | IR.EHalt (a, _) | IR.EUnop (_, a, _) -> w env a
  | IR.EBinop (_, a, b, _) -> w env a; w env b
  | IR.ETernop (_, a, b, c, _) -> w env a; w env b; w env c
  | IR.EIf (c, t, f, _) -> w env c; w env t; w env f
  | IR.EMakeRecord (_, fs, _) -> List.iter (w env) fs
  | IR.EProject (r, _, _) -> w env r
  | IR.EMakeVariant (_, _, fs, _) -> List.iter (w env) fs
  | IR.EMatchVariant (s, arms, _) ->
      w env s;
      let sr = rep_of_expr cx env s in
      List.iter
        (fun (a : IR.match_arm) ->
          let env' =
            List.fold_left
              (fun acc (bn, bt) ->
                ( bn,
                  ( bt,
                    (if sr = Rep_sop then sop_binder_rep bt
                     else rep_of_decoded_ty bt),
                    "",
                    [] ) )
                :: acc)
              env a.IR.binders
          in
          w env' a.IR.arm_body)
        arms
  | IR.EDispatch (arms, _) ->
      List.iter (fun (a : IR.dispatch_arm) -> w env a.IR.dispatch_body) arms
  | IR.ETxDatumLookup (h, _) | IR.ETxRedeemerLookup (h, _)
  | IR.EMapKeys (h, _) | IR.EMapEntries (h, _) | IR.EWithdrawOf (h, _)
  | IR.EListLen (h, _) | IR.EDataKind (h, _) | IR.ERequire (h, _) ->
      w env h
  | IR.EMintQty (a, b, _) | IR.EListMem (a, b, _) | IR.EMapLookup (a, b, _) ->
      w env a; w env b
  | IR.EFence (_, d, _) -> w env d
  | IR.ETxOutProj (p, r, _) ->
      w env r;
      List.iter (w env) (IR.txout_payloads p)
  | IR.ETxInProj (p, r, _) ->
      w env r;
      (match p with
      | IR.InTxOut q -> List.iter (w env) (IR.txout_payloads q)
      | _ -> ())
  | IR.EFold (s, _) ->
      (match s.IR.fold_coll with IR.UserList r -> w env r | _ -> ());
      w env s.IR.fold_acc_init;
      let init_rep = rep_of_expr cx env s.IR.fold_acc_init in
      let env'_init =
        (s.IR.fold_acc, (s.IR.fold_acc_ty, init_rep, "", []))
        :: (s.IR.fold_elem, (fold_elem_ty_of_coll cx env s.IR.fold_coll, fold_elem_rep cx env s.IR.fold_coll, "", []))
        :: (s.IR.fold_index, (IR.TInt, Rep_native, "", [])) :: env
      in
      (* B6: bind the accumulator to the unified acc_rep (as Phase 2
         lowering does), not init_rep0, or shared-call rep analysis
         drifts. *)
      let acc_rep =
        unify_rep init_rep (rep_of_expr cx env'_init s.IR.fold_body)
      in
      let env' =
        (s.IR.fold_acc, (s.IR.fold_acc_ty, acc_rep, "", [])) :: List.tl env'_init
      in
      (match s.IR.fold_pred with Some p -> w env' p | None -> ());
      w env' s.IR.fold_body
  | IR.EFindUnique (s, _) ->
      (match s.IR.find_coll with IR.UserList r -> w env r | _ -> ());
      let env' =
        (s.IR.find_elem, (fold_elem_ty_of_coll cx env s.IR.find_coll, fold_elem_rep cx env s.IR.find_coll, "", []))
        :: (s.IR.find_index, (IR.TInt, Rep_native, "", [])) :: env
      in
      w env' s.IR.find_pred;
      w env' s.IR.find_body
  | IR.EForRange (s, _) ->
      w env s.IR.for_lo;
      w env s.IR.for_hi;
      w env s.IR.for_acc_init;
      let init_rep = rep_of_expr cx env s.IR.for_acc_init in
      let env'_init =
        (s.IR.for_acc, (s.IR.for_acc_ty, init_rep, "", []))
        :: (s.IR.for_index, (IR.TInt, Rep_native, "", [])) :: env
      in
      let acc_rep =
        unify_rep init_rep (rep_of_expr cx env'_init s.IR.for_body)
      in
      let env' =
        (s.IR.for_acc, (s.IR.for_acc_ty, acc_rep, "", [])) :: List.tl env'_init
      in
      Option.iter (w env') s.IR.for_stop;
      w env' s.IR.for_body
  | IR.EMapFold (s, _) ->
      w env s.IR.map_fold_map;
      w env s.IR.map_fold_acc_init;
      let kt, vt =
        match tyof cx env s.IR.map_fold_map with
        | IR.TMap { key = kt; value = vt } -> (kt, vt)
        | _ -> (IR.TOpaqueData, IR.TOpaqueData)
      in
      let init_rep = rep_of_expr cx env s.IR.map_fold_acc_init in
      let env'_init =
        (s.IR.map_fold_acc, (s.IR.map_fold_acc_ty, init_rep, "", []))
        :: (s.IR.map_fold_key, (kt, rep_of_decoded_ty kt, "", []))
        :: (s.IR.map_fold_value, (vt, rep_of_decoded_ty vt, "", []))
        :: env
      in
      let acc_rep =
        unify_rep init_rep (rep_of_expr cx env'_init s.IR.map_fold_body)
      in
      let env' =
        (s.IR.map_fold_acc, (s.IR.map_fold_acc_ty, acc_rep, "", []))
        :: List.tl env'_init
      in
      w env' s.IR.map_fold_body
  | IR.EValueQty (v, a, b, _) -> w env v; w env a; w env b
  | IR.EValueLovelace (v, _) -> w env v
  | IR.EListCons (a, b, _) | IR.EListAt (a, b, _) | IR.EMapAt (a, b, _) ->
      w env a; w env b
  | IR.EListRev (a, _) -> w env a
  | IR.EMatchList (s, _) ->
      w env s.IR.ml_list;
      w env s.IR.ml_nil;
      let elem =
        match tyof cx env s.IR.ml_list with
        | IR.TList t -> t
        | _ -> IR.TOpaqueData
      in
      let env' =
        (s.IR.ml_head, (elem, rep_of_decoded_ty elem, "", []))
        :: (s.IR.ml_tail, (IR.TList elem, Rep_data, "", []))
        :: env
      in
      w env' s.IR.ml_cons
  | IR.EFoldTree (s, _) ->
      w env s.IR.ft_root;
      let result_rep = fold_tree_rep cx env s in
      List.iter
        (fun (a : IR.tree_arm) ->
          let env' =
            List.fold_left
              (fun acc spec ->
                match spec with
                | IR.TfLeaf (v, ty) ->
                    (v, (ty, rep_of_decoded_ty ty, "", [])) :: acc
                | IR.TfChild v ->
                    (v, (s.IR.ft_result_ty, result_rep, "", [])) :: acc
                | IR.TfChildList v ->
                    (v, (IR.TList s.IR.ft_result_ty, Rep_data, "", [])) :: acc)
              env a.IR.ta_fields
          in
          w env' a.IR.ta_body)
        s.IR.ft_arms

(** Pillar 1A analysis: reachable helpers only ([calls = 0] dropped),
    transitive call counts, IR size, topo order (callees first), and
    the transitive hidden-global closure per helper. Shared iff
    [calls >= 2 || ir_size > 16]. *)
let analyze_fns cx prog penv =
  let scans = Hashtbl.create 16 in
  List.iter
    (fun f -> Hashtbl.replace scans f.IR.fn_name (scan_expr ?purpose:prog.IR.purpose penv f.IR.fn_body))
    prog.IR.fns;
  let body_scan = scan_expr ?purpose:prog.IR.purpose penv prog.IR.body in
  (* Reachable fixpoint from the main body. *)
  let reachable = Hashtbl.create 16 in
  let queue = Queue.create () in
  List.iter (fun f -> Queue.add f queue) body_scan.sc_calls;
  while not (Queue.is_empty queue) do
    let f = Queue.pop queue in
    if not (Hashtbl.mem reachable f) then (
      Hashtbl.add reachable f ();
      match Hashtbl.find_opt scans f with
      | Some s -> List.iter (fun g -> Queue.add g queue) s.sc_calls
      | None -> ())
  done;
  let calls_tbl = Hashtbl.create 16 in
  let bump f =
    let n = match Hashtbl.find_opt calls_tbl f with Some n -> n | None -> 0 in
    Hashtbl.replace calls_tbl f (n + 1)
  in
  List.iter bump body_scan.sc_calls;
  Hashtbl.iter
    (fun f _ ->
      match Hashtbl.find_opt scans f with
      | Some s -> List.iter bump s.sc_calls
      | None -> ())
    reachable;
  let calls_of f =
    match Hashtbl.find_opt calls_tbl f with Some n -> n | None -> 0
  in
  let size_of f =
    match Hashtbl.find_opt scans f with
    | Some s -> s.sc_nodes
    | None -> 0
  in
  let hidden_memo = Hashtbl.create 16 in
  let rec hidden_of seen f =
    match Hashtbl.find_opt hidden_memo f with
    | Some h -> h
    | None ->
        if List.mem f seen then []
        else
          let s =
            match Hashtbl.find_opt scans f with
            | Some s -> s
            | None -> { sc_calls = []; sc_globals = []; sc_nodes = 0 }
          in
          let from_callees =
            List.concat_map (hidden_of (f :: seen)) s.sc_calls
          in
          let h = dedup_stable (s.sc_globals @ from_callees) in
          Hashtbl.replace hidden_memo f h;
          h
  in
  (* Topo order over reachable helpers: post-order DFS (callee first). *)
  let order = ref [] in
  let visited = Hashtbl.create 16 in
  let rec visit f =
    if Hashtbl.mem visited f then ()
    else (
      Hashtbl.add visited f ();
      (match Hashtbl.find_opt scans f with
      | Some s -> List.iter visit s.sc_calls
      | None -> ());
      order := f :: !order)
  in
  List.iter visit body_scan.sc_calls;
  let order = List.rev !order in
  let sanitize =
    String.map (fun c ->
        if (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
           || (c >= '0' && c <= '9') || c = '_'
        then c
        else '_')
  in
  (* A helper on a call cycle must be shared: inlining it would
     expand forever. Self-recursive helpers bind through [fix] in
     [bind_shared_fns]. *)
  let cyclic_of f =
    let seen = Hashtbl.create 8 in
    let rec dfs x =
      if String.equal x f then true
      else if Hashtbl.mem seen x then false
      else begin
        Hashtbl.add seen x ();
        match Hashtbl.find_opt scans x with
        | Some s -> List.exists dfs s.sc_calls
        | None -> false
      end
    in
    match Hashtbl.find_opt scans f with
    | Some s -> List.exists dfs s.sc_calls
    | None -> false
  in
  let skeleton =
    List.filter_map
      (fun f ->
        if not (Hashtbl.mem reachable f) then None
        else
          match IR.find_fn prog f with
          | None -> None
          | Some decl ->
              let shared =
                calls_of f >= 2 || size_of f > 16 || cyclic_of f
              in
              Some
                {
                  fp_decl = decl;
                  fp_shared = shared;
                  fp_cv =
                    (if shared then Some (fresh cx ("fn_" ^ sanitize f))
                     else None);
                  fp_hidden = hidden_of [] f;
                  fp_param_reps =
                    List.map (fun (_, t) -> default_rep t) decl.IR.fn_params;
                  fp_return_rep = None;
                })
      order
  in
  cx.fns <- skeleton;
  (* Pillar 1D pass 1 (caller-first): unify parameter reps over all
     call sites. [Rep_sop] survives only when every site passes
     [Rep_sop]; anything else unifies to [Rep_data]. *)
  let param_tbl : (string, val_rep option array) Hashtbl.t = Hashtbl.create 16 in
  List.iter
    (fun (pl : fn_plan) ->
      Hashtbl.replace param_tbl pl.fp_decl.IR.fn_name
        (Array.make (List.length pl.fp_decl.IR.fn_params) None))
    skeleton;
  let unify_param env f args =
    match Hashtbl.find_opt param_tbl f with
    | None -> ()
    | Some arr ->
        List.iteri
          (fun i a ->
            if i < Array.length arr then (
              let r = rep_of_expr cx env a in
              arr.(i) <-
                Some
                  (match arr.(i) with
                  | None -> r
                  | Some prev -> unify_rep prev r)))
          args
  in
  let env_of_params (pl : fn_plan) =
    let arr =
      match Hashtbl.find_opt param_tbl pl.fp_decl.IR.fn_name with
      | Some a -> a
      | None -> [||]
    in
    List.fold_left
      (fun acc ((pn, pt), i) ->
        let r =
          if i < Array.length arr then
            match arr.(i) with Some r -> r | None -> default_rep pt
          else default_rep pt
        in
        (pn, (pt, r, "", [])) :: acc)
      penv
      (List.mapi (fun i p -> (p, i)) pl.fp_decl.IR.fn_params)
  in
  cx.rep_phase <- 0;
  (* Iterate to a fixpoint: a cyclic helper's self-calls unify its
     parameter reps from its own body env, which a single pass in
     caller order can miss. Unification is monotone (Rep_sop ->
     Rep_data), so the snapshot comparison terminates. *)
  let param_snapshot () =
    List.map
      (fun (pl : fn_plan) ->
        match Hashtbl.find_opt param_tbl pl.fp_decl.IR.fn_name with
        | Some a -> Array.to_list a
        | None -> [])
      skeleton
  in
  let rec fixpass1 rounds =
    let before = param_snapshot () in
    walk_reps cx penv prog.IR.body unify_param;
    List.iter
      (fun (pl : fn_plan) ->
        if Hashtbl.mem reachable pl.fp_decl.IR.fn_name then
          walk_reps cx (env_of_params pl) pl.fp_decl.IR.fn_body unify_param)
      (List.rev skeleton);
    if param_snapshot () <> before && rounds > 0 then fixpass1 (rounds - 1)
  in
  let any_cyclic =
    List.exists (fun (pl : fn_plan) -> cyclic_of pl.fp_decl.IR.fn_name) skeleton
  in
  fixpass1 (if any_cyclic then List.length skeleton + 2 else 0);
  (* Pillar 1D pass 2 (callee-first): return reps. Iterated for the
     same reason: a cyclic helper's return rep reads its own
     [rep_returns] entry through its self-calls. *)
  cx.rep_phase <- 1;
  let returns : (string, val_rep) Hashtbl.t = Hashtbl.create 16 in
  let rec fixpass2 rounds =
    let changed = ref false in
    List.iter
      (fun (pl : fn_plan) ->
        let r = rep_of_expr cx (env_of_params pl) pl.fp_decl.IR.fn_body in
        match Hashtbl.find_opt returns pl.fp_decl.IR.fn_name with
        | Some old when old = r -> ()
        | _ ->
            changed := true;
            Hashtbl.replace returns pl.fp_decl.IR.fn_name r;
            cx.rep_returns <-
              (pl.fp_decl.IR.fn_name, r)
              :: List.remove_assoc pl.fp_decl.IR.fn_name cx.rep_returns)
      skeleton;
    if !changed && rounds > 0 then fixpass2 (rounds - 1)
  in
  fixpass2 (if any_cyclic then List.length skeleton + 2 else 0);
  cx.rep_phase <- 2;
  List.map
    (fun (pl : fn_plan) ->
      let arr =
        match Hashtbl.find_opt param_tbl pl.fp_decl.IR.fn_name with
        | Some a -> a
        | None -> [||]
      in
      {
        pl with
        fp_param_reps =
          List.mapi
            (fun i (_, t) ->
              if i < Array.length arr then
                match arr.(i) with Some r -> r | None -> default_rep t
              else default_rep t)
            pl.fp_decl.IR.fn_params;
        fp_return_rep =
          Some
            (match Hashtbl.find_opt returns pl.fp_decl.IR.fn_name with
            | Some r -> r
            | None -> Rep_native);
      })
    skeleton

let fold_uses_index s =
  expr_mentions_var s.IR.fold_index s.IR.fold_body
  || Option.fold ~none:false ~some:(expr_mentions_var s.IR.fold_index) s.IR.fold_pred

(** Demand counts for the shared runtime prelude: a combinator is
    bound once when its use sites number >= 2, or >= 1 inside a loop
    body (weight 2). Sites are counted in the main body and each
    helper body once (shared bodies are emitted once). *)
let compute_rt_needs prog =
  let scoped = ref false and positional = ref false in
  let mint_guarded = ref 0 in
  let mint_fold = ref true in
  let asset = ref 0 and lookup = ref 0 and pays = ref 0 in
  let bump r in_loop = r := !r + (if in_loop then 2 else 1) in
  let rec go in_loop e =
    let w es = List.iter (go in_loop) es in
    match e with
    | IR.EInt _ | IR.EBytes _ | IR.EBool _ | IR.EUnit _ | IR.EVar _
    | IR.EOwnTxOutRef _ | IR.EOwnScriptHash _ | IR.EDatum _ | IR.ERedeemer _
    | IR.EScriptContext _ | IR.EScriptInfo _ | IR.EScriptSubject _ | IR.EScriptInfoArg _ | IR.ETxFee _ | IR.ETxId _
    | IR.ETxCerts _ | IR.ETxVotes _ | IR.ETxProposals _ | IR.ETxMintData _
    | IR.ETxInputs _ | IR.ETxRefInputs _ | IR.ETxOutputs _
    | IR.ETxWithdrawals _ | IR.ETxSignatories _ | IR.ETxRedeemers _
    | IR.ETxDatums _ | IR.EListNil _ | IR.EValidTime _ | IR.EEndpoint _ | IR.EReject _ ->
        ()
    | IR.ELet (_, _, b, body, _) -> w [ b; body ]
    | IR.ECall (_, args, _) -> w args
    | IR.EHalt (a, _) | IR.EUnop (_, a, _) -> w [ a ]
    | IR.EBinop (_, a, b, _) -> w [ a; b ]
    | IR.ETernop (_, a, b, c, _) -> w [ a; b; c ]
    | IR.EIf (c, t, f, _) -> w [ c; t; f ]
    | IR.EMakeRecord (_, fs, _) -> w fs
    | IR.EProject (r, _, _) -> w [ r ]
    | IR.EMakeVariant (_, _, fs, _) -> w fs
    | IR.EMatchVariant (s, arms, _) ->
        w (s :: List.map (fun a -> a.IR.arm_body) arms)
    | IR.EDispatch (arms, _) ->
        List.iter (fun (a : IR.dispatch_arm) -> go in_loop a.IR.dispatch_body) arms
    | IR.EFence (_, d, _) -> w [ d ]
    | IR.ETxOutProj (p, x, _) -> (
        (match p with
        | IR.OutPaysPkh _ | IR.OutPaysScript _ -> bump pays in_loop
        | _ -> ());
        w (x :: IR.txout_payloads p))
    | IR.ETxInProj (p, x, _) -> (
        (match p with
        | IR.InTxOut (IR.OutPaysPkh _ | IR.OutPaysScript _) -> bump pays in_loop
        | _ -> ());
        let extra =
          match p with IR.InTxOut q -> IR.txout_payloads q | _ -> []
        in
        w (x :: extra))
    | IR.ETxDatumLookup (h, _) -> bump lookup in_loop; w [ h ]
    | IR.ETxRedeemerLookup (p, _) -> bump lookup in_loop; w [ p ]
    | IR.EMapKeys (m, _) | IR.EMapEntries (m, _) -> w [ m ]
    | IR.EWithdrawOf (c, _) -> w [ c ]
    | IR.EMintQty (a, b, _) -> bump asset in_loop; w [ a; b ]
    | IR.EListLen (x, _) -> w [ x ]
    | IR.EDataKind (x, _) -> w [ x ]
    | IR.EListMem (a, b, _) -> w [ a; b ]
    | IR.EFold (s, _) ->
        (match s.IR.fold_coll with
         | IR.TxMintFlattened ->
             (match Cardano_ir_scans.mint_policy ~mentions:expr_mentions_var s with
              | Some _ -> scoped := true; incr mint_guarded
              | None -> if fold_uses_index s then positional := true)
         | IR.UserList x -> go in_loop x
         | _ -> ());
        go in_loop s.IR.fold_acc_init;
        (match s.IR.fold_pred with Some p -> go true p | None -> ());
        go true s.IR.fold_body
    | IR.EFindUnique (s, _) ->
        (match s.IR.find_coll with
         | IR.TxMintFlattened -> mint_fold := false
         | IR.UserList x -> go in_loop x
         | _ -> ());
        go true s.IR.find_pred;
        go true s.IR.find_body
    | IR.EMapLookup (m, key, _) -> bump lookup in_loop; w [ m; key ]
    | IR.EForRange (s, _) ->
        w [ s.IR.for_lo; s.IR.for_hi; s.IR.for_acc_init ];
        Option.iter (go true) s.IR.for_stop;
        go true s.IR.for_body
    | IR.EMapFold (s, _) ->
        w [ s.IR.map_fold_map; s.IR.map_fold_acc_init ];
        go true s.IR.map_fold_body
    | IR.EValueQty (v, a, b, _) -> bump asset in_loop; w [ v; a; b ]
    | IR.EValueLovelace (v, _) -> bump asset in_loop; w [ v ]
    | IR.ERequire (x, _) -> w [ x ]
    | IR.EListCons (a, b, _) | IR.EListAt (a, b, _) | IR.EMapAt (a, b, _) ->
        w [ a; b ]
    | IR.EListRev (a, _) -> w [ a ]
    | IR.EMatchList (s, _) ->
        w [ s.IR.ml_list; s.IR.ml_nil; s.IR.ml_cons ]
    | IR.EFoldTree (s, _) ->
        go in_loop s.IR.ft_root;
        List.iter (fun (a : IR.tree_arm) -> go true a.IR.ta_body) s.IR.ft_arms
  in
  go false prog.IR.body;
  List.iter (fun f -> go false f.IR.fn_body) prog.IR.fns;
  (!asset >= 2, !lookup >= 2, !pays >= 2, !mint_fold, !scoped && not !positional,
   !mint_guarded >= 2)

(* ------------------------------------------------------------------ *)
(* Pillar 1C: per-arm ledger needs, branch sinking, TxInfo fields.    *)
(* ------------------------------------------------------------------ *)

let clone_needs nd =
  let c = blank_needs () in
  c.n_inputs <- nd.n_inputs;
  c.n_refinputs <- nd.n_refinputs;
  c.n_outputs <- nd.n_outputs;
  c.n_signatories <- nd.n_signatories;
  c.n_range <- nd.n_range;
  c.n_lo <- nd.n_lo;
  c.n_hi <- nd.n_hi;
  c.n_mint <- nd.n_mint;
  c.n_mintflat <- nd.n_mintflat;
  c.n_certs <- nd.n_certs;
  c.n_wdrl <- nd.n_wdrl;
  c.n_votes <- nd.n_votes;
  c.n_props <- nd.n_props;
  c.n_fee <- nd.n_fee;
  c.n_txid <- nd.n_txid;
  c.n_datums <- nd.n_datums;
  c.n_redeemers <- nd.n_redeemers;
  c.n_redeemer <- nd.n_redeemer;
  c.n_scriptinfo <- nd.n_scriptinfo;
  c.n_ownref <- nd.n_ownref;
  c.n_datum <- nd.n_datum;
  c

(** Sinkable ledger flags, with get/set by key. *)
let sinkable_keys =
  [ "inputs"; "refinputs"; "outputs"; "signatories"; "lo"; "hi"; "mintflat"; "datum" ]

let needs_flag nd = function
  | "inputs" -> nd.n_inputs
  | "refinputs" -> nd.n_refinputs
  | "outputs" -> nd.n_outputs
  | "signatories" -> nd.n_signatories
  | "lo" -> nd.n_lo
  | "hi" -> nd.n_hi
  | "mintflat" -> nd.n_mintflat
  | "datum" -> nd.n_datum
  | _ -> false

let set_needs_flag nd key v =
  match key with
  | "inputs" -> nd.n_inputs <- v
  | "refinputs" -> nd.n_refinputs <- v
  | "outputs" -> nd.n_outputs <- v
  | "signatories" -> nd.n_signatories <- v
  | "lo" -> nd.n_lo <- v
  | "hi" -> nd.n_hi <- v
  | "mintflat" -> nd.n_mintflat <- v
  | "datum" -> nd.n_datum <- v
  | _ -> ()

(** Transitive global-variable names read by [e] (through helper
    calls), mapped to ledger [needs] flags. *)
let arm_needs_of prog e =
  let nd = blank_needs () in
  let apply_global g =
    match g with
    | "cir_inputs" -> nd.n_inputs <- true
    | "cir_refinputs" -> nd.n_refinputs <- true
    | "cir_outputs" -> nd.n_outputs <- true
    | "cir_signatories" -> nd.n_signatories <- true
    | "cir_certs" -> nd.n_certs <- true
    | "cir_proposals" -> nd.n_props <- true
    | "cir_mint_flat" ->
        nd.n_mintflat <- true;
        nd.n_mint <- true
    | "cir_tx_0" -> nd.n_inputs <- true
    | "cir_tx_1" -> nd.n_refinputs <- true
    | "cir_tx_2" -> nd.n_outputs <- true
    | "cir_tx_3" -> nd.n_fee <- true
    | "cir_tx_4" -> nd.n_mint <- true
    | "cir_tx_5" -> nd.n_certs <- true
    | "cir_tx_6" -> nd.n_wdrl <- true
    | "cir_tx_7" -> nd.n_range <- true
    | "cir_tx_8" -> nd.n_signatories <- true
    | "cir_tx_9" -> nd.n_redeemers <- true
    | "cir_tx_10" -> nd.n_datums <- true
    | "cir_tx_11" -> nd.n_txid <- true
    | "cir_tx_12" -> nd.n_votes <- true
    | "cir_tx_13" -> nd.n_props <- true
    | "cir_lo" | "cir_lo_fin" -> nd.n_lo <- true
    | "cir_hi" | "cir_hi_fin" -> nd.n_hi <- true
    | "cir_datum_raw" -> nd.n_datum <- true
    | "cir_ownref" -> nd.n_ownref <- true
    | "cir_redeemer_raw" -> nd.n_redeemer <- true
    | "cir_si_fields" | "cir_scriptinfo" | "cir_subject" -> nd.n_scriptinfo <- true
    | _ -> ()
  in
  let seen = Hashtbl.create 8 in
  let rec go_expr x =
    let s = scan_expr [] x in
    List.iter apply_global s.sc_globals;
    List.iter go_fn s.sc_calls
  and go_fn f =
    if not (Hashtbl.mem seen f) then (
      Hashtbl.add seen f ();
      match IR.find_fn prog f with
      | Some d -> go_expr d.IR.fn_body
      | None -> ())
  in
  go_expr e;
  nd

(** TxInfo field indices to project for a [needs] record (ascending). *)
let fields_of_needs nd =
  let acc = ref [] in
  let add b i = if b then acc := i :: !acc in
  add nd.n_inputs 0;
  add nd.n_refinputs 1;
  add nd.n_outputs 2;
  add nd.n_fee 3;
  add nd.n_mint 4;
  add nd.n_certs 5;
  add nd.n_wdrl 6;
  add (nd.n_range || nd.n_lo || nd.n_hi) 7;
  add nd.n_signatories 8;
  add nd.n_redeemers 9;
  add nd.n_datums 10;
  add nd.n_txid 11;
  add nd.n_votes 12;
  add nd.n_props 13;
  List.sort compare !acc

(** Compute the Pillar 1C sink plan. Returns the global [needs] (sunk
    flags cleared) and records the target arms in [cx]. A flag sinks
    iff it is needed globally, not needed by every top-level arm, and
    not needed by the peeled [ELet] prefix evaluated before the arms. *)
let compute_sink_plan cx prog nd_all =
  let rec peel bounds e =
    match e with
    | IR.ELet (_, _, b, body, _) -> peel (b :: bounds) body
    | _ -> (List.rev bounds, e)
  in
  let bounds, final = peel [] prog.IR.body in
  let arms_bodies =
    match final with
    | IR.EMatchVariant (_, arms, _) ->
        Some (List.map (fun a -> a.IR.arm_body) arms)
    | IR.EDispatch (arms, _) ->
        Some (List.map (fun (a : IR.dispatch_arm) -> a.IR.dispatch_body) arms)
    | _ -> None
  in
  match arms_bodies with
  | None -> nd_all
  | Some bodies ->
      let is_dispatch =
        match final with IR.EDispatch _ -> true | _ -> false
      in
      let arm_nds = List.map (arm_needs_of prog) bodies in
      let prefix_nd = blank_needs () in
      (* B7: the [EMatchVariant] scrutinee is lowered before any arm, so
         ledger views it reads must not sink. *)
      let prefix_exprs =
        bounds
        @ (match final with
           | IR.EMatchVariant (scrut, _, _) -> [ scrut ]
           | _ -> [])
      in
      List.iter
        (fun b ->
          let pnd = arm_needs_of prog b in
          List.iter
            (fun key ->
              if needs_flag pnd key then set_needs_flag prefix_nd key true)
            sinkable_keys)
        prefix_exprs;
      (* The fused unchecked mint walk binds [cir_mint_pairs] (and
         [cir_mint_by_policy] under the lookup cache) only inside
         [bind_mint_flat]. A helper whose body folds the flattened
         mint lowers to those names, but a shared helper's lambda is
         defined outside the arms, so a sunk (per-arm) mintflat bind
         would leave them free. Anchor mintflat at the global
         preamble — the common dominator of every helper — whenever
         the fused walk is active and any helper reads the mint. *)
      let helper_uses_mintflat =
        List.exists
          (fun (p : fn_plan) -> List.mem "cir_mint_flat" p.fp_hidden)
          cx.fns
      in
      let fused_mint_helper =
        cx.mint_fold && cx.mint_groups && cx.elide_ledger_arity
        && not cx.debug_labels && helper_uses_mintflat
      in
      let sunk = blank_needs () in
      List.iter
        (fun key ->
          let global = needs_flag nd_all key in
          let all_arms =
            List.for_all (fun a -> needs_flag a key) arm_nds
          in
          let in_prefix = needs_flag prefix_nd key in
          let eligible =
            global && (not all_arms) && (not in_prefix)
            && (key <> "datum" || not is_dispatch)
            && (key <> "mintflat" || not fused_mint_helper)
          in
          if eligible then set_needs_flag sunk key true)
        sinkable_keys;
      (match final with
      | IR.EMatchVariant (_, arms, _) -> cx.sink_match_arms <- Some arms
      | IR.EDispatch (arms, _) -> cx.sink_dispatch_arms <- Some arms
      | _ -> ());
      cx.sink_needs <- arm_nds;
      cx.sunk <- sunk;
      let global = clone_needs nd_all in
      List.iter
        (fun key ->
          if needs_flag sunk key then set_needs_flag global key false)
        sinkable_keys;
      (* [n_range] stays: sunk fence sides still read [cir_tx_7]. *)
      global

(* ------------------------------------------------------------------ *)
(* Small CPS builders (no expression recursion here).                 *)
(* ------------------------------------------------------------------ *)

type lower_fn = ctx -> env -> IR.expr -> C.cont -> C.term
type ltv_fn = ctx -> env -> IR.expr -> (string -> C.term) -> C.term

(** [bind_prim cx sp op args x next]: [letcont k [x] (next x) (op args → k)]. *)
let bind_prim cx sp op (args : C.term list) x next =
  let k = fresh cx "k" in
  B.letcont sp k [ x ] (next x) (B.prim sp op args k)

(** Kind test: [chooseData d] must select branch [want]
    (0 constr, 1 map, 2 list, 3 int, 4 bytes); else [TError].

    Outside debug and audit builds the guard is skipped and
    [next ()] runs directly — every call site except the three
    validated-not-unwrapped ones ([decode_as] [TList]/[TMap] and the
    [UnListData] unop, which use [probe_kind]) immediately unwraps
    with a partial builtin ([unIData]/[unBData]/[unListData]/
    [unMapData]/[unConstrData]) that already fails closed on the
    wrong constructor, so the [chooseData] test is redundant. Under
    [debug_labels] the guard stays, keeping discriminating-reject
    trace labels exact. *)
let guard_kind cx sp (d : C.term) want err_msg next =
  if cx.elide_field_kinds && not cx.debug_labels then next ()
  else
    let k = fresh cx "kok" in
    let ok = fresh cx "ok" in
    let branch i = B.bool sp (i = want) in
    B.letcont sp k [ ok ]
      (B.if_ sp (B.var sp ok) (next ()) (cerr cx sp err_msg))
      (B.prim sp C.PChooseData
         [ d; branch 0; branch 1; branch 2; branch 3; branch 4; branch 5 ]
         k)

let expect_kind cx sp d want err_msg next =
  if cx.debug_labels || cx.guard_unwraps then guard_kind cx sp d want err_msg next else next ()

(** Validated-not-unwrapped kind probe (Pillar 1B): one discarded
    unwrap builtin replaces the 7-argument [chooseData] guard when
    neither debugging nor auditing. The partial unwrap fails closed. *)
let probe_kind cx sp (d : C.term) op want err_msg next =
  if cx.elide_field_kinds && not cx.debug_labels then next ()
  else if not (cx.debug_labels || cx.guard_unwraps) then
    bind_prim cx sp op [ d ] (fresh cx "probe") (fun _ -> next ())
  else expect_kind cx sp d want err_msg next

(** Split a [Data] constr: check the tag equals [want], bind [fields]. *)
let split_constr ?(ledger = false) cx sp (d : C.term) want err_msg next =
  let k_pair = fresh cx "kpair" in
  let pair = if ledger then user_var cx sp "ledger_pair" else fresh cx "pair" in
  let k_tag = fresh cx "ktag" in
  let tagv = fresh cx "tag" in
  let k_fields = fresh cx "kflds" in
  let fields = fresh cx "fields" in
  let checked fields_body =
    (* The first projection of unConstrData is an integer. Only
       construct dense branch tables for small tags. Earlier indices
       explicitly fail and all higher indices trap in the evaluator. *)
    if cx.compact_guards && want >= 0 && want <= 5 then
      B.case_ sp (B.var sp tagv)
        (List.init want (fun _ -> cerr cx sp err_msg) @ [fields_body])
    else bind_prim cx sp C.PEq [ B.var sp tagv; B.int sp want ] (fresh cx "eq")
      (fun eq -> B.if_ sp (B.var sp eq) fields_body (cerr cx sp err_msg))
  in
  let opened () =
    B.letcont sp k_pair [ pair ]
      (B.letcont sp k_tag [ tagv ]
         (checked (B.letcont sp k_fields [ fields ] (next fields)
                     (B.prim sp C.PSndPair [ B.var sp pair ] k_fields)))
         (B.prim sp C.PFstPair [ B.var sp pair ] k_tag))
      (B.prim sp C.PUnConstrData [ d ] k_pair)
  in
  if cx.guard_unwraps then guard_kind cx sp d 0 err_msg opened else opened ()

(* A list Case selects branch 0 on cons and branch 1 on nil. The cons
   branch aborts before either argument can reach the accepting body. *)
let require_empty cx sp cur msg next =
  if cx.compact_guards then B.case_ sp (B.var sp cur) [cerr cx sp msg; next]
  else bind_prim cx sp C.PNullList [ B.var sp cur ] (fresh cx "isnull")
    (fun z -> B.if_ sp (B.var sp z) next (cerr cx sp msg))

(** Raw (unlocated) CPS lambda scaffolding — see [bind_shared_fns]. *)
let lam_wrap params body =
  List.fold_right
    (fun param b ->
      C.TApp (C.TValue (C.VBuiltin "lambda"), [ C.TVar param; b ]))
    params body

(** Take the first [n] cells. Audit builds emit a missing-field error
    branch. The compact form fails closed on an unmatched empty list.
    Exact arity also requires the final tail to be empty. *)

let take_fields ?(arity_error = "cir: exact arity mismatch (non-null tail)") cx sp lst n exact next =
  let rec go cur i acc =
    if i = n then
      if exact then
        require_empty cx sp cur arity_error (next (List.rev acc))
      else next (List.rev acc)
    else if not cx.debug_labels || cx.guard_unwraps then
      let hd = fresh cx "hd" in
      let tl = fresh cx "tl" in
      let cons = lam_wrap [hd; tl] (go tl (i + 1) (hd :: acc)) in
      let arms = if cx.guard_unwraps then
          [cons; cerr cx sp "cir: missing field"] else [cons] in
      B.case_ sp (B.var sp cur) arms
    else
      bind_prim cx sp C.PHeadList [ B.var sp cur ] (fresh cx "hd")
        (fun hd ->
          if i = n - 1 && not exact then go cur (i + 1) (hd :: acc)
          else
            bind_prim cx sp C.PTailList [ B.var sp cur ] (fresh cx "tl")
              (fun tl -> go tl (i + 1) (hd :: acc)))
  in
  go lst 0 []

(** Bind the [idx]-th (0-based) head cell of [lst]: an [idx]-long
    [tailList] chain and one [headList] (fails closed on a short list; the
    optimizer folds the chain into [dropList]). [next] gets the cell var. *)
let nth_field cx sp lst idx next =
  let rec go cur i =
    if i = idx then
      bind_prim cx sp C.PHeadList [ B.var sp cur ] (fresh cx "hd") next
    else if not cx.debug_labels then
      let hd = fresh cx "hd" in
      let tl = fresh cx "tl" in
      ignore hd;
      B.case_ sp (B.var sp cur) [ lam_wrap [ hd; tl ] (go tl (i + 1)) ]
    else
      bind_prim cx sp C.PTailList [ B.var sp cur ] (fresh cx "tl")
        (fun tl -> go tl (i + 1))
  in
  go lst 0

(** Arity check on list var [lst]: exact [= n] walks [n] tails and asserts
    [nullList] once; open [>= n] probes [headList] of the [(n-1)]-th tail
    (fails closed without a length loop). *)
let check_arity cx sp lst n exact err_msg next =
  if exact && cx.guard_unwraps then take_fields cx sp lst n true (fun _ -> next ())
  else if exact then
    let rec go cur i =
      if i = n then
        require_empty cx sp cur err_msg (next ())
      else
        bind_prim cx sp C.PTailList [ B.var sp cur ] (fresh cx "tl")
          (fun tl -> go tl (i + 1))
    in
    go lst 0
  else if n = 0 then next ()
  else nth_field cx sp lst (n - 1) (fun _probe -> next ())

(** Bool: list var [lst] has exactly [n] cells. Every step is guarded by
    [nullList], so a short list is [false] (never a builtin failure). The
    verdict goes to continuation [jk]. *)
let len_is cx sp lst n jk =
  let rec go cur i =
    bind_prim cx sp C.PNullList [ B.var sp cur ] (fresh cx "isnull")
      (fun z ->
        if i = n then B.cont_app sp jk [ B.var sp z ]
        else
          B.if_ sp (B.var sp z)
            (B.cont_app sp jk [ B.bool sp false ])
            (bind_prim cx sp C.PTailList [ B.var sp cur ] (fresh cx "tl")
               (fun tl -> go tl (i + 1))))
  in
  go lst 0

(** Ledger [Constr] fields without a tag check (unchecked builds whose
    policy elides ledger arity: the ledger supplies these shapes). *)
let ledger_fields cx sp d next =
  bind_prim cx sp C.PUnConstrData [ d ] (fresh cx "pair") (fun pair ->
      bind_prim cx sp C.PSndPair [ B.var sp pair ] (fresh cx "fields") next)

(** Record fields: the constructor tag is always checked, including
    in unchecked builds. A user record's tag is a business-level
    discriminator (e.g. a merkleized [Constr 1] input against a
    [Constr 0] record type), so eliding it would turn a semantic
    rejection into acceptance; only the exact-arity tail check at the
    [take_fields] call sites is elided unchecked. Ledger shapes keep
    their tag-free [ledger_fields] path via [split_ledger]. *)
let record_fields cx sp dv ctag msg next =
  split_constr cx sp dv ctag msg next

(** Raw [unConstrData] split without a tag check: [next tagv fields]. *)
let with_constr_parts cx sp (dv : C.term) next =
  let k_pair = fresh cx "kpair" in
  let pair = fresh cx "pair" in
  let k_tag = fresh cx "ktag" in
  let tagv = fresh cx "tag" in
  let k_fields = fresh cx "kflds" in
  let fields = fresh cx "fields" in
  expect_kind cx sp dv 0 "cir: expected constructor Data" (fun () ->
    B.letcont sp k_pair [ pair ]
    (B.letcont sp k_tag [ tagv ]
       (B.letcont sp k_fields [ fields ] (next tagv fields)
          (B.prim sp C.PSndPair [ B.var sp pair ] k_fields))
       (B.prim sp C.PFstPair [ B.var sp pair ] k_tag))
    (B.prim sp C.PUnConstrData [ dv ] k_pair))

(** Build a [List Data] value from cell terms, targeting [k]. *)
let rec list_of_terms cx sp (cells : C.term list) k =
  match cells with
  | [] -> B.prim sp C.PMkNilData [ B.unit sp ] k
  | t :: rest ->
      let k_tl = fresh cx "ktl" in
      let tl = fresh cx "tl" in
      let k_c = fresh cx "kcs" in
      let cell = fresh cx "cell" in
      B.letcont sp k_tl [ tl ]
        (B.letcont sp k_c [ cell ]
           (B.cont_app sp k [ B.var sp cell ])
           (B.prim sp C.PMkCons [ t; B.var sp tl ] k_c))
        (list_of_terms cx sp rest k_tl)

(** Build [Constr tag fields] Data, targeting [k]. *)
let constr_data cx sp tag (fields : C.term list) k =
  let k_l = fresh cx "kl" in
  let l = fresh cx "l" in
  let r = fresh cx "r" in
  B.letcont sp k_l [ l ]
    (bind_prim cx sp C.PConstrData [ B.int sp tag; B.var sp l ] r
       (fun _ -> B.cont_app sp k [ B.var sp r ]))
    (list_of_terms cx sp fields k_l)

(** Unwrap a [B] Data cell to bytes, enforcing FAM-2 lengths when strict.
    [len_check] is [Some (true, n)] for exact [= n] and [Some (false, n)]
    for upper bound [<= n]. *)
let decode_bytes cx sp (dv : C.term) len_check k =
  expect_kind cx sp dv 4 "cir: expected bytes Data" (fun () ->
      bind_prim cx sp C.PUnBData [ dv ] (fresh cx "bs") (fun bs ->
          match len_check with
          | None -> B.cont_app sp k [ B.var sp bs ]
          | Some _ when not cx.strict_lengths || cx.elide_widths ->
              B.cont_app sp k [ B.var sp bs ]
          | Some (want_eq, n) ->
              bind_prim cx sp C.PLengthOfByteString [ B.var sp bs ]
                (fresh cx "len") (fun len ->
                  if want_eq then
                    bind_prim cx sp C.PEq
                      [ B.var sp len; B.int sp n ]
                      (fresh cx "ok") (fun ok ->
                        B.if_ sp (B.var sp ok)
                          (B.cont_app sp k [ B.var sp bs ])
                          (cerr cx sp "cir: byte length check failed"))
                  else
                    bind_prim cx sp C.PLt
                      [ B.int sp n; B.var sp len ]
                      (fresh cx "toolong") (fun toolong ->
                        B.if_ sp (B.var sp toolong)
                          (cerr cx sp "cir: asset name too long")
                          (B.cont_app sp k [ B.var sp bs ])))))

(** Check the tag before any field projection. Small tags use a strict
    case returning unit, with the success continuation outside the case.
    Both missing and surplus fields still reach an explicit rejection.
    The labelled and sparse forms keep the boolean join. *)
let check_tag_arity cx sp cases tagv fields err_msg next =
  let max_tag = List.fold_left (fun m (t, _) -> max m t) 0 cases in
  let dense = not cx.debug_labels && max_tag < 32
              && List.for_all (fun (t, _) -> t >= 0) cases in
  if dense && cx.compact_guards then
    let reject () = cerr cx sp err_msg in
    let rec exact cur n =
      let arms =
        if n = 0 then [reject (); B.unit sp] else
        let h = fresh cx "hd" in
        let t = fresh cx "tl" in
        [lam_wrap [h; t] (exact t (n - 1)); reject ()]
      in B.case_ sp (B.var sp cur) arms
    in
    let guard = B.case_ sp (B.var sp tagv)
      (List.init (max_tag + 1) (fun tag ->
         match List.assoc_opt tag cases with
         | None -> reject ()
         | Some n -> exact fields n))
    in
    B.let_ sp (fresh cx "checked") guard (next ())
  else
  let kok = fresh_join cx in
  let ok = fresh cx "ok" in
  B.letcont sp kok [ ok ]
    (B.if_ sp (B.var sp ok) (next ()) (cerr cx sp err_msg))
    (if dense then
       (* Pillar 1E: one PV11 [Case] over the tag integer; gap tags
          jump to the false join, out-of-range tags trap in Case.
          Negative/large tags fall back to the PEq chain (B9). *)
       B.case_ sp (B.var sp tagv)
         (List.init (max_tag + 1) (fun i ->
              match List.find_opt (fun (t, _) -> t = i) cases with
              | None -> B.cont_app sp kok [ B.bool sp false ]
              | Some (_, n) -> len_is cx sp fields n kok))
     else
     let rec go = function
       | [] -> B.cont_app sp kok [ B.bool sp false ]
       | (tag, n) :: rest ->
           bind_prim cx sp C.PEq
             [ B.var sp tagv; B.int sp tag ]
             (fresh cx "ism")
             (fun is_m ->
               B.if_ sp (B.var sp is_m)
                 (len_is cx sp fields n kok)
                 (go rest))
     in
     go cases)

(** Decode the [Data] in variable [d] as [ty], targeting [k].
    Data-represented types validate their shape and pass the value
    through; primitives unwrap to native values. Shape checks are shallow
    (nested fields are checked when projected or matched). *)
let decode_as cx sp ty d k =
  let dv = B.var sp d in
  match ty with
  | IR.TUnit ->
      split_constr cx sp dv 0 "cir: bad unit" (fun fields ->
          take_fields cx sp fields 0 (not cx.elide_user_arity) (fun _ ->
              B.cont_app sp k [ B.unit sp ]))
  | IR.TBool ->
      with_constr_parts cx sp dv (fun tagv fields ->
          if not cx.debug_labels then
            (* Pillar 1E: [Case] over the bool tag (0=false, 1=true);
               out-of-range tags trap in Case (fail closed). Both
               branches jump to [k], so route them through a join
               (Note 1: covers every [decode_as TBool] call site). *)
            join cx sp k (fun jk ->
                let branch b =
                  if cx.elide_user_arity then B.cont_app sp jk [ B.bool sp b ]
                  else
                  bind_prim cx sp C.PNullList [ B.var sp fields ]
                    (fresh cx "isnull") (fun z ->
                      B.if_ sp (B.var sp z)
                        (B.cont_app sp jk [ B.bool sp b ])
                        (cerr cx sp "cir: bad bool arity"))
                in
                B.case_ sp (B.var sp tagv) [ branch false; branch true ])
          else
          bind_prim cx sp C.PNullList [ B.var sp fields ] (fresh cx "isnull")
            (fun z ->
              B.if_ sp (B.var sp z)
                (join cx sp k (fun jk ->
                     bind_prim cx sp C.PEq
                       [ B.var sp tagv; B.int sp 1 ]
                       (fresh cx "istrue") (fun is_true ->
                         B.if_ sp (B.var sp is_true)
                           (B.cont_app sp jk [ B.bool sp true ])
                           (bind_prim cx sp C.PEq
                              [ B.var sp tagv; B.int sp 0 ]
                              (fresh cx "isfalse") (fun is_false ->
                                B.if_ sp (B.var sp is_false)
                                  (B.cont_app sp jk [ B.bool sp false ])
                                  (cerr cx sp "cir: bad bool tag"))))))
                (cerr cx sp "cir: bad bool arity")))
  | IR.TInt | IR.TPosixTime ->
      expect_kind cx sp dv 3 "cir: expected integer Data" (fun () ->
          bind_prim cx sp C.PUnIData [ dv ] (fresh cx "n") (fun n ->
              B.cont_app sp k [ B.var sp n ]))
  | IR.TBytes -> decode_bytes cx sp dv None k
  | IR.THash28 -> decode_bytes cx sp dv (Some (true, 28)) k
  | IR.THash32 -> decode_bytes cx sp dv (Some (true, 32)) k
  | IR.TAssetName -> decode_bytes cx sp dv (Some (false, 32)) k
  | IR.TOption { some_tag; none_tag; _ } ->
      if cx.elide_user_arity then B.cont_app sp k [ dv ]
      else
      with_constr_parts cx sp dv (fun tagv fields ->
          check_tag_arity cx sp
            [ (some_tag, 1); (none_tag, 0) ]
            tagv fields "cir: bad option shape" (fun () ->
              B.cont_app sp k [ dv ]))
  | IR.TList _ ->
      probe_kind cx sp dv C.PUnListData 2 "cir: expected list Data" (fun () ->
          B.cont_app sp k [ dv ])
  | IR.TMap _ ->
      probe_kind cx sp dv C.PUnMapData 1 "cir: expected map Data" (fun () ->
          B.cont_app sp k [ dv ])
  | IR.TTuple ts ->
      if cx.elide_user_arity then B.cont_app sp k [ dv ]
      else
      expect_kind cx sp dv 2 "cir: expected tuple Data" (fun () ->
          bind_prim cx sp C.PUnListData [ dv ] (fresh cx "xs") (fun xs ->
              check_arity cx sp xs (List.length ts) true
                "cir: bad tuple arity" (fun () -> B.cont_app sp k [ dv ])))
  | IR.TRecord { constr_tag = ctag; fields = rfields; arity = rarr; _ } ->
      (* Unchecked builds elide only the exact-arity tail check: the
         constructor tag stays checked (see [record_fields]). *)
      split_constr cx sp dv ctag "cir: bad record tag" (fun fields ->
          if cx.elide_user_arity then B.cont_app sp k [ dv ]
          else
          check_arity cx sp fields (List.length rfields)
            (rarr = IR.Exact_arity)
            "cir: bad record arity" (fun () ->
              B.cont_app sp k [ dv ]))
  | IR.TVariant { arms = varms; _ } ->
      if cx.elide_user_arity then B.cont_app sp k [ dv ]
      else
      with_constr_parts cx sp dv (fun tagv fields ->
          check_tag_arity cx sp
            (List.map
               (fun (a : IR.variant_arm) ->
                 (a.arm_tag, List.length a.arm_fields))
               varms)
            tagv fields "cir: bad variant shape" (fun () ->
              B.cont_app sp k [ dv ]))
  | IR.TOpaqueData -> B.cont_app sp k [ dv ]
  | IR.TBlsG1 | IR.TBlsG2 | IR.TBlsMlResult ->
      fail_l sp "CIR-E-LOWER"
        "BLS values have no Data decoding (validate rejects Data \
         conversions over them)"

(** Encode the value in variable [v] (of type [ty]) to canonical Plutus
    [Data], targeting [k]. Data-represented values pass through. *)
and encode_as cx sp ty v k =
  match ty with
  | IR.TUnit -> constr_data cx sp 0 [] k
  | IR.TBool ->
      join cx sp k (fun jk ->
          B.if_ sp (B.var sp v)
            (constr_data cx sp 1 [] jk)
            (constr_data cx sp 0 [] jk))
  | IR.TInt | IR.TPosixTime ->
      bind_prim cx sp C.PIData [ B.var sp v ] (fresh cx "d") (fun d ->
          B.cont_app sp k [ B.var sp d ])
  | IR.TBytes | IR.THash28 | IR.THash32 | IR.TAssetName ->
      bind_prim cx sp C.PBData [ B.var sp v ] (fresh cx "d") (fun d ->
          B.cont_app sp k [ B.var sp d ])
  | IR.TOption _ | IR.TList _ | IR.TMap _ | IR.TTuple _ | IR.TRecord _
  | IR.TVariant _ | IR.TOpaqueData ->
      B.cont_app sp k [ B.var sp v ]
  | IR.TBlsG1 | IR.TBlsG2 | IR.TBlsMlResult ->
      fail_l sp "CIR-E-LOWER"
        "BLS values have no Data encoding (validate rejects Data \
         conversions over them)"

(** Encode a list of SOP field variables (types [tys]) to Data cells
    and build [ConstrData tag], targeting [k]. Field reps are the SOP
    invariant reps: primitive fields native, data-shaped fields SOP. *)
let rec encode_sop_fields cx sp tag tys fvs k =
  let rec go tys fvs acc =
    match (tys, fvs) with
    | [], [] -> constr_data cx sp tag (List.rev acc) k
    | ty :: trest, fv :: frest ->
        let k2 = fresh cx "kenc" in
        let dv = fresh cx "dv" in
        let frep = if is_prim_ty ty then Rep_native else Rep_sop in
        B.letcont sp k2 [ dv ]
          (go trest frest (B.var sp dv :: acc))
          (encode_as_rep cx sp ty frep fv k2)
    | _ -> fail_l sp "CIR-E-LOWER" "SOP field drift"
  in
  go tys fvs []

(** Encode the SOP value in variable [rep]s source [v] … (see
    [encode_as_rep]). Branches are [(case_idx, data_tag, field_tys)]
    over a PV11 [Case]: [case_idx] is the SOP [Constr] index this
    lowering assigns (record tag / variant spec position / option
    tag), [data_tag] the canonical [Data] tag to emit. Gap indices
    (unreachable for constructed SOP values) fail closed. *)
and encode_sop cx sp v branches k =
  let go k =
    let max_idx =
      List.fold_left (fun m (i, _, _) -> max m i) 0 branches
    in
    let branch_of i =
      match List.find_opt (fun (ci, _, _) -> ci = i) branches with
      | None -> cerr cx sp "cir: bad SOP tag"
      | Some (_, dtag, tys) ->
          let fvs = List.map (fun _ -> fresh cx "sf") tys in
          lam_wrap fvs (encode_sop_fields cx sp dtag tys fvs k)
    in
    B.case_ sp (B.var sp v)
      (List.init (max_idx + 1) branch_of)
  in
  (* Note 1: multi-arm SOP encodes jump to [k] from every branch;
     route them through a join so nested multi-arm fields (e.g. in
     a TRecord) cannot duplicate the continuation. *)
  if List.length branches > 1 then join cx sp k go else go k

(** Rep-aware encode (Pillar 1D): [Rep_sop] values encode to canonical
    [Data] (the [Constr] wrapper plus per-field encodings); [Rep_data]
    and [Rep_native] values follow the plain [encode_as] path. *)
and encode_as_rep cx sp ty rep v k =
  match rep with
  | Rep_sop -> (
      match ty with
      | IR.TRecord { constr_tag = ctag; fields = rfields; _ } ->
          encode_sop cx sp v [ (0, ctag, List.map snd rfields) ] k
      | IR.TVariant { arms = varms; _ } ->
          encode_sop cx sp v
            (List.mapi
               (fun pos (a : IR.variant_arm) ->
                 (pos, a.arm_tag, List.map snd a.arm_fields))
               varms)
            k
      | IR.TOption { some_tag = stag; none_tag = ntag; elem; _ } ->
          (* SOP options are built at indices 0/1 (see EMapLookup). *)
          encode_sop cx sp v [ (0, stag, [ elem ]); (1, ntag, []) ] k
      | _ -> encode_as cx sp ty v k)
  | _ -> encode_as cx sp ty v k

(** Rep-aware decode (Pillar 1D): a [Rep_sop] source first coerces to
    [Data], then takes the ordinary shallow [decode_as] path. *)
let decode_as_rep cx sp src_ty dst_ty rep v k =
  match rep with
  | Rep_sop ->
      let kd = fresh cx "kd" in
      let dv = fresh cx "dv" in
      B.letcont sp kd [ dv ]
        (decode_as cx sp dst_ty dv k)
        (encode_as_rep cx sp src_ty Rep_sop v kd)
  | _ -> decode_as cx sp dst_ty v k

(* ------------------------------------------------------------------ *)
(* Expression lowering: calls, control, pure operators.               *)
(* ------------------------------------------------------------------ *)

(* Inline a helper call. All arguments are lowered to fresh temporaries
    FIRST, in order; only then are the helper parameters bound (to fresh
    CPS names). The helper body sees its parameters and the script
    parameters only, so a caller variable can neither be captured by an
    earlier parameter binding nor leak into the body. Helpers are acyclic
    (validated), so inlining terminates. *)
(* Bind every shared helper (callees first, topo order) as a CPS
    lambda around [rest]: [(lam fn_cv ... rest) (lam p1 ... body)].
    The lambda takes its declared parameters, then the hidden globals
    it transitively reads ([fp_hidden]: arm-bound [cir_subject] /
    [cir_ownref] / [cir_datum_raw], ledger views, decoded script
    parameters), so one lambda serves every call site and every
    [EDispatch] arm with zero free variables. The body returns through
    an identity continuation ([letcont kret [r] = halt r]), i.e.
    direct style; call sites bind the application to a fresh variable. *)
let bind_shared_fns ~report_sizes (lower : lower_fn) cx sp0 rest =
  let shared = List.filter (fun (p : fn_plan) -> p.fp_shared) cx.fns in
  List.fold_right
    (fun (p : fn_plan) rest ->
      match p.fp_cv with
      | None -> rest
      | Some fn_cv ->
          let decl = p.fp_decl in
          let param_cvs =
            List.map (fun (name, _) -> user_var cx decl.IR.fn_span name) decl.IR.fn_params
          in
          let env_body =
            List.fold_left
              (fun acc (((name, ty), pr), cv) ->
                (name, (ty, pr, cv, [])) :: acc)
              cx.penv
              (List.combine
                 (List.combine decl.IR.fn_params p.fp_param_reps)
                 param_cvs)
          in
          let kret = fresh cx "kret" in
          let r = fresh cx "r" in
          let body =
            B.letcont sp0 kret [ r ] (B.halt sp0 (B.var sp0 r))
              (lower cx env_body decl.IR.fn_body kret)
          in
          if report_sizes then
            Printf.eprintf "cabol-perform-size para=%s shared=true source=cir pasted=%d\n%!"
              decl.IR.fn_name (Cabol_cps.Cps_sweep.cps_node_count body);
          let params = param_cvs @ p.fp_hidden in
          (* B10: a 0-param/0-hidden shared helper would otherwise be a
             bare body evaluated strictly at validator entry; wrap it
             in a dummy unit lambda so it stays lazy. *)
          let params =
            if params = [] then [ fresh cx "u" ] else params
          in
          (* Raw (unlocated) lambda scaffolding, like [fix_app]: the CPS
             validator recognizes only the bare
             [TApp (TValue (VBuiltin "lambda"), [TVar p; body])] pattern
             and treats [p] as a binder; located wrappers would make
             every parameter a free-variable error. *)
          let lam =
            List.fold_right
              (fun param b ->
                C.TApp
                  ( C.TValue (C.VBuiltin "lambda"),
                    [ C.TVar param; b ] ))
              params body
          in
          (* Self-recursive helpers bind through [fix]: the self
             binder is named [fn_cv] itself, so the shared-call
             lowering inside the body (which references [fn_cv])
             resolves to the fix self-parameter. *)
          let lam =
            if List.mem decl.IR.fn_name (IR.calls_in_expr decl.IR.fn_body) then
              C.TApp
                ( C.TValue (C.VBuiltin "fix"),
                  [ C.TApp
                      ( C.TValue (C.VBuiltin "lambda"),
                        [ C.TVar fn_cv; lam ] ) ] )
            else lam
          in
          B.let_ sp0 fn_cv lam rest)
    shared rest

let lower_call (lower : lower_fn) (ltv : ltv_fn) cx env sp f args k =
  match IR.find_fn cx.prog f with
  | None -> fail_l sp "CIR-E-LOWER" ("unknown helper '" ^ f ^ "'")
  | Some decl -> (
      let rec eval_args args acc next =
        match args with
        | [] -> next (List.rev acc)
        | a :: rest ->
            ltv cx env a (fun av -> eval_args rest (av :: acc) next)
      in
      match plan_of cx f with
      | Some
          ({ fp_shared = true; fp_cv = Some fn_cv; fp_hidden; fp_param_reps; _ }
            : fn_plan) ->
          eval_args args [] (fun avs ->
              (* Coerce [Rep_sop] arguments to [Rep_data] where the
                 unified parameter rep is [Rep_data] (Pillar 1D). *)
              let arg_reps0 = List.map (rep_of_expr cx env) args in
              let rec coerce idx avs reps next =
                match avs with
                | [] -> next []
                | av :: rest ->
                    let pr = List.nth fp_param_reps idx in
                    let ar = List.hd reps in
                    let aty = snd (List.nth decl.IR.fn_params idx) in
                    coerce (idx + 1) rest (List.tl reps) (fun rest_vars ->
                        match (pr, ar) with
                        | Rep_data, Rep_sop ->
                            let kd = fresh cx "karg" in
                            let dv = fresh cx "darg" in
                            B.letcont sp kd [ dv ]
                              (next (dv :: rest_vars))
                              (encode_as_rep cx sp aty Rep_sop av kd)
                        | Rep_sop, Rep_data ->
                            fail_l sp "CIR-E-LOWER"
                              "rep drift at shared call"
                        | _ -> next (av :: rest_vars))
              in
              coerce 0 avs arg_reps0 (fun avs2 ->
                  let res = fresh cx "callres" in
                  let all_args =
                    List.map (fun av -> B.var sp av) avs2
                    @ List.map (fun hv -> B.var sp hv) fp_hidden
                    @ (if avs2 = [] && fp_hidden = [] then [ B.unit sp ] else [])
                  in
                  B.let_ sp res (B.app sp (B.var sp fn_cv) all_args)
                    (B.cont_app sp k [ B.var sp res ])))
      | _ ->
          eval_args args [] (fun avs ->
              let arg_reps = List.map (rep_of_expr cx env) args in
              let rec bind ps avs reps env_acc =
                match (ps, avs, reps) with
                | [], [], [] -> lower cx env_acc decl.IR.fn_body k
                | (p, pt) :: ps', av :: avs', pr :: reps' ->
                    let cv = user_var cx decl.IR.fn_span p in
                    B.let_ sp cv (B.var sp av)
                      (bind ps' avs' reps' ((p, (pt, pr, cv, [])) :: env_acc))
                | _ ->
                    fail_l sp "CIR-E-LOWER" "helper arity drift after validate"
              in
              bind decl.IR.fn_params avs arg_reps cx.penv))

let lower_if (lower : lower_fn) (ltv : ltv_fn) cx env sp c t f k =
  ltv cx env c (fun cv ->
      join cx sp k (fun jk ->
          let rt = rep_of_expr cx env t in
          let rf = rep_of_expr cx env f in
          let result = unify_rep rt rf in
          let ty = tyof cx env t in
          let branch rep b =
            if rep = Rep_sop && result = Rep_data then
              let kd = fresh cx "kjoin" in
              let vv = fresh cx "jv" in
              B.letcont sp kd [ vv ]
                (encode_as_rep cx sp ty Rep_sop vv jk)
                (lower cx env b kd)
            else lower cx env b jk
          in
          B.if_ sp (B.var sp cv) (branch rt t) (branch rf f)))

(** Equality targeting [k]: type-directed (Data → equalsData,
    bytes → equalsByteString, int → PEq, BLS points → their ledger
    equality builtins, bool via case split). *)
let lower_eq cx sp ta ra av tb rb bv k =
  let a_term = B.var sp av in
  let b_term = B.var sp bv in
  if ta = IR.TBlsG1 && tb = IR.TBlsG1 then
    bind_prim cx sp C.PBls12_381_G1_equal [ a_term; b_term ]
      (fresh cx "eq") (fun eq -> B.cont_app sp k [ B.var sp eq ])
  else if ta = IR.TBlsG2 && tb = IR.TBlsG2 then
    bind_prim cx sp C.PBls12_381_G2_equal [ a_term; b_term ]
      (fresh cx "eq") (fun eq -> B.cont_app sp k [ B.var sp eq ])
  else if IR.is_data_ty ta && IR.is_data_ty tb then
    (* Pillar 1D: encode any [Rep_sop] side to [Data] first (once). *)
    (match (ra, rb) with
    | Rep_sop, Rep_data ->
        let kd = fresh cx "keqa" in
        let dv = fresh cx "eqa" in
        B.letcont sp kd [ dv ]
          (bind_prim cx sp C.PEqualsData [ B.var sp dv; b_term ]
             (fresh cx "eq") (fun eq -> B.cont_app sp k [ B.var sp eq ]))
          (encode_as_rep cx sp ta Rep_sop av kd)
    | Rep_data, Rep_sop ->
        let kd = fresh cx "keqb" in
        let dv = fresh cx "eqb" in
        B.letcont sp kd [ dv ]
          (bind_prim cx sp C.PEqualsData [ a_term; B.var sp dv ]
             (fresh cx "eq") (fun eq -> B.cont_app sp k [ B.var sp eq ]))
          (encode_as_rep cx sp tb Rep_sop bv kd)
    | Rep_sop, Rep_sop ->
        let kd1 = fresh cx "keqa" in
        let d1 = fresh cx "eqa" in
        let kd2 = fresh cx "keqb" in
        let d2 = fresh cx "eqb" in
        B.letcont sp kd1 [ d1 ]
          (B.letcont sp kd2 [ d2 ]
             (bind_prim cx sp C.PEqualsData [ B.var sp d1; B.var sp d2 ]
                (fresh cx "eq") (fun eq -> B.cont_app sp k [ B.var sp eq ]))
             (encode_as_rep cx sp tb Rep_sop bv kd2))
          (encode_as_rep cx sp ta Rep_sop av kd1)
    | _ ->
        bind_prim cx sp C.PEqualsData [ a_term; b_term ] (fresh cx "eq")
          (fun eq -> B.cont_app sp k [ B.var sp eq ]))
  else if IR.is_bytes_like ta && IR.is_bytes_like tb then
    bind_prim cx sp C.PEqualsByteString [ a_term; b_term ] (fresh cx "eq")
      (fun eq -> B.cont_app sp k [ B.var sp eq ])
  else if IR.is_int_like ta && IR.is_int_like tb then
    bind_prim cx sp C.PEq [ a_term; b_term ] (fresh cx "eq") (fun eq ->
        B.cont_app sp k [ B.var sp eq ])
  else if ta = IR.TBool && tb = IR.TBool then
    (* [a = b] is [if a then b else not b]: Bool branches only (Bools are
       not integers, so [EqualsInteger] would fail at runtime). *)
    join cx sp k (fun jk ->
        B.if_ sp a_term
          (B.cont_app sp jk [ b_term ])
          (B.if_ sp b_term
             (B.cont_app sp jk [ B.bool sp false ])
             (B.cont_app sp jk [ B.bool sp true ])))
  else if ta = IR.TUnit && tb = IR.TUnit then
    B.cont_app sp k [ B.bool sp true ]
  else fail_l sp "CIR-E-LOWER" "equality over mismatched representations"

(** Z-combinator application: [fix (lambda self. lambda x1. ... body)]. *)
let fix_app self params body =
  let lam v b = C.TApp (C.TValue (C.VBuiltin "lambda"), [ C.TVar v; b ]) in
  let rec wrap vs b =
    match vs with
    | [] -> b
    | v :: rest -> lam v (wrap rest b)
  in
  C.TApp (C.TValue (C.VBuiltin "fix"), [ wrap (self :: params) body ])

(** [MapData] over a [TList (TTuple [Data; Data])] value: split each
    [k; v] entry list and cons a real pair onto a pair-list base, then
    wrap with [MapData]. Reverse entry order (see [EMapKeys]). *)
let lower_map_data _lower ltv cx env sp arg k =
  ltv cx env arg (fun av ->
      expect_kind cx sp (B.var sp av) 2 "cir: MapData needs a list"
        (fun () ->
          bind_prim cx sp C.PUnListData [ B.var sp av ] (fresh cx "xs")
            (fun xs ->
              let self = fresh cx "self" in
              let xsv = fresh cx "lxs" in
              let accv = fresh cx "acc" in
              let walk =
                (if not cx.debug_labels then
      let hdv = fresh cx "hd" in
      let tlv = fresh cx "tl" in
      B.case_ sp (B.var sp xsv)
        [ lam_wrap [ hdv; tlv ] (expect_kind cx sp (B.var sp hdv) 2
                                 "cir: bad MapData entry" (fun () ->
                                   bind_prim cx sp C.PUnListData
                                     [ B.var sp hdv ] (fresh cx "kv")
                                     (fun kv ->
                                       take_fields cx sp kv 2 true
                                         (fun taken ->
                                           match taken with
                                           | [ kvk; kvv ] ->
                                               bind_prim cx sp
                                                 C.PMkPairData
                                                 [
                                                   B.var sp kvk;
                                                   B.var sp kvv;
                                                 ]
                                                 (fresh cx "pr")
                                                 (fun pr ->
                                                   bind_prim cx sp
                                                     C.PMkCons
                                                     [
                                                       B.var sp pr;
                                                       B.var sp accv;
                                                     ]
                                                     (fresh cx "acc2")
                                                     (fun acc2 ->
                                                       C.TApp
                                                         ( C.TVar self,
                                                           [
                                                             B.var sp tlv;
                                                             B.var sp acc2;
                                                           ] )))
                                           | _ ->
                                               fail_l sp "CIR-E-LOWER"
                                                 "MapData entry drift")))); (bind_prim cx sp C.PMapData [ B.var sp accv ]
                         (fresh cx "m") (fun m ->
                           B.cont_app sp k [ B.var sp m ])) ]
    else
    bind_prim cx sp C.PNullList [ B.var sp xsv ]
                  (fresh cx "isnil") (fun isnil ->
                    B.if_ sp (B.var sp isnil)
                      (bind_prim cx sp C.PMapData [ B.var sp accv ]
                         (fresh cx "m") (fun m ->
                           B.cont_app sp k [ B.var sp m ]))
                      (bind_prim cx sp C.PHeadList [ B.var sp xsv ]
                         (fresh cx "hd") (fun hdv ->
                           bind_prim cx sp C.PTailList [ B.var sp xsv ]
                             (fresh cx "tl") (fun tlv ->
                               expect_kind cx sp (B.var sp hdv) 2
                                 "cir: bad MapData entry" (fun () ->
                                   bind_prim cx sp C.PUnListData
                                     [ B.var sp hdv ] (fresh cx "kv")
                                     (fun kv ->
                                       take_fields cx sp kv 2 true
                                         (fun taken ->
                                           match taken with
                                           | [ kvk; kvv ] ->
                                               bind_prim cx sp
                                                 C.PMkPairData
                                                 [
                                                   B.var sp kvk;
                                                   B.var sp kvv;
                                                 ]
                                                 (fresh cx "pr")
                                                 (fun pr ->
                                                   bind_prim cx sp
                                                     C.PMkCons
                                                     [
                                                       B.var sp pr;
                                                       B.var sp accv;
                                                     ]
                                                     (fresh cx "acc2")
                                                     (fun acc2 ->
                                                       C.TApp
                                                         ( C.TVar self,
                                                           [
                                                             B.var sp tlv;
                                                             B.var sp acc2;
                                                           ] )))
                                           | _ ->
                                               fail_l sp "CIR-E-LOWER"
                                                 "MapData entry drift"))))))))
              in
              let loop_fn = fix_app self [ xsv; accv ] walk in
              let loopv = fresh cx "loop" in
              bind_prim cx sp C.PMkNilPairData [ B.unit sp ]
                (fresh cx "nil") (fun nil ->
                  B.let_ sp loopv loop_fn
                    (C.TApp
                       (C.TVar loopv, [ B.var sp xs; B.var sp nil ]))))))

(** Walk an unmapped ([PUnMapData]) pair list, consing one [List Data]
    element per pair onto a Data-list accumulator: [mk_elem pk pv next]
    builds the element for the pair's key/value vars and continues with
    its variable. The result targets [k]; the order is reverse map
    order (see [EMapKeys]). *)
let walk_pairs_cons cx sp pairs_var mk_elem k =
  let self = fresh cx "self" in
  let xsv = fresh cx "lxs" in
  let accv = fresh cx "acc" in
  let walk =
    (if not cx.debug_labels then
      let hdv = fresh cx "hd" in
      let tlv = fresh cx "tl" in
      B.case_ sp (B.var sp xsv)
        [ lam_wrap [ hdv; tlv ] (bind_prim cx sp C.PFstPair [ B.var sp hdv ]
                     (fresh cx "pk") (fun pk ->
                       bind_prim cx sp C.PSndPair [ B.var sp hdv ]
                         (fresh cx "pv") (fun pv ->
                           mk_elem pk pv (fun elem ->
                               bind_prim cx sp C.PMkCons
                                 [ B.var sp elem; B.var sp accv ]
                                 (fresh cx "acc2") (fun acc2 ->
                                   C.TApp
                                     ( C.TVar self,
                                       [ B.var sp tlv; B.var sp acc2 ] )))))); (bind_prim cx sp C.PListData [ B.var sp accv ] (fresh cx "d")
             (fun d -> B.cont_app sp k [ B.var sp d ])) ]
    else
    bind_prim cx sp C.PNullList [ B.var sp xsv ] (fresh cx "isnil")
      (fun isnil ->
        B.if_ sp (B.var sp isnil)
          (bind_prim cx sp C.PListData [ B.var sp accv ] (fresh cx "d")
             (fun d -> B.cont_app sp k [ B.var sp d ]))
          (bind_prim cx sp C.PHeadList [ B.var sp xsv ] (fresh cx "hd")
             (fun hdv ->
               bind_prim cx sp C.PTailList [ B.var sp xsv ]
                 (fresh cx "tl") (fun tlv ->
                   bind_prim cx sp C.PFstPair [ B.var sp hdv ]
                     (fresh cx "pk") (fun pk ->
                       bind_prim cx sp C.PSndPair [ B.var sp hdv ]
                         (fresh cx "pv") (fun pv ->
                           mk_elem pk pv (fun elem ->
                               bind_prim cx sp C.PMkCons
                                 [ B.var sp elem; B.var sp accv ]
                                 (fresh cx "acc2") (fun acc2 ->
                                   C.TApp
                                     ( C.TVar self,
                                       [ B.var sp tlv; B.var sp acc2 ] ))))))))))
  in
  let loop_fn = fix_app self [ xsv; accv ] walk in
  let loopv = fresh cx "loop" in
  bind_prim cx sp C.PMkNilData [ B.unit sp ] (fresh cx "nil") (fun nil ->
      B.let_ sp loopv loop_fn
        (C.TApp (C.TVar loopv, [ B.var sp pairs_var; B.var sp nil ])))

(** [UnMapData]: the pair list as [TList (TTuple [Data; Data])] entry
    lists ([[k; v]] per pair). *)
let lower_unmap_data _lower ltv cx env sp arg k =
  ltv cx env arg (fun av ->
      expect_kind cx sp (B.var sp av) 1 "cir: expected map Data"
        (fun () ->
          bind_prim cx sp C.PUnMapData [ B.var sp av ] (fresh cx "pairs")
            (fun pairs ->
              walk_pairs_cons cx sp pairs
                (fun pk pv next ->
                  let ke = fresh cx "ke" in
                  let cell = fresh cx "cell" in
                  let te = fresh cx "te" in
                  B.letcont sp ke [ cell ]
                    (bind_prim cx sp C.PListData [ B.var sp cell ]
                       te (fun _ -> next te))
                    (list_of_terms cx sp
                       [ B.var sp pk; B.var sp pv ]
                       ke))
                k)))

let lower_unop (lower : lower_fn) (ltv : ltv_fn) cx env sp op a k =
  match op with
  | IR.Neg ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PSub [ B.int sp 0; B.var sp av ] (fresh cx "n")
            (fun n -> B.cont_app sp k [ B.var sp n ]))
  | IR.Not ->
      ltv cx env a (fun av ->
          join cx sp k (fun jk ->
              B.if_ sp (B.var sp av)
                (B.cont_app sp jk [ B.bool sp false ])
                (B.cont_app sp jk [ B.bool sp true ])))
  | IR.ByteLength ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PLengthOfByteString [ B.var sp av ]
            (fresh cx "n") (fun n -> B.cont_app sp k [ B.var sp n ]))
  | IR.ComplementBytes ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PComplementByteString [ B.var sp av ]
            (fresh cx "c") (fun c -> B.cont_app sp k [ B.var sp c ]))
  | IR.EncodeUtf8 | IR.DecodeUtf8 ->
      (* IR carries strings as UTF-8 bytes. Validate at the UPLC
         boundary and return bytes even for a decoded string. *)
      ltv cx env a (fun av ->
          bind_prim cx sp C.PDecodeUtf8 [ B.var sp av ] (fresh cx "s") (fun s ->
            bind_prim cx sp C.PEncodeUtf8 [ B.var sp s ]
              (fresh cx "bs") (fun bs -> B.cont_app sp k [ B.var sp bs ])))
  | IR.MkNilPairData ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PMkNilPairData [ B.var sp av ]
            (fresh cx "nil") (fun nil -> B.cont_app sp k [ B.var sp nil ]))
  | IR.Sha2_256 ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PSha256 [ B.var sp av ] (fresh cx "h")
            (fun h -> B.cont_app sp k [ B.var sp h ]))
  | IR.Sha3_256 ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PSha3_256 [ B.var sp av ] (fresh cx "h")
            (fun h -> B.cont_app sp k [ B.var sp h ]))
  | IR.Blake2b_256 ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PBlake2b_256 [ B.var sp av ] (fresh cx "h")
            (fun h -> B.cont_app sp k [ B.var sp h ]))
  | IR.Blake2b_224 ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PBlake2b_224 [ B.var sp av ] (fresh cx "h")
            (fun h -> B.cont_app sp k [ B.var sp h ]))
  | IR.Keccak_256 ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PKeccak_256 [ B.var sp av ] (fresh cx "h")
            (fun h -> B.cont_app sp k [ B.var sp h ]))
  | IR.Ripemd160 ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PRipemd_160 [ B.var sp av ] (fresh cx "h")
            (fun h -> B.cont_app sp k [ B.var sp h ]))
  | IR.CountSetBits ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PCountSetBits [ B.var sp av ] (fresh cx "n")
            (fun n -> B.cont_app sp k [ B.var sp n ]))
  | IR.FindFirstSetBit ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PFindFirstSetBit [ B.var sp av ] (fresh cx "n")
            (fun n -> B.cont_app sp k [ B.var sp n ]))
  | IR.TraceValue label ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PTrace [ B.string sp label; B.var sp av ]
            (fresh cx "trace") (fun _ -> B.cont_app sp k [ B.unit sp ]))
  | IR.IData ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PIData [ B.var sp av ] (fresh cx "d") (fun d ->
              B.cont_app sp k [ B.var sp d ]))
  | IR.BData ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PBData [ B.var sp av ] (fresh cx "d") (fun d ->
              B.cont_app sp k [ B.var sp d ]))
  | IR.ListData when (match a with IR.EListNil _ | IR.EListCons _ -> true | _ -> false) ->
      (* Both constructors already produce checked, wrapped lists. *)
      lower cx env a k
  | IR.ListData ->
      ltv cx env a (fun av ->
          expect_kind cx sp (B.var sp av) 2 "cir: ListData needs a list"
            (fun () ->
              bind_prim cx sp C.PUnListData [ B.var sp av ]
                (fresh cx "xs") (fun xs ->
                  bind_prim cx sp C.PListData [ B.var sp xs ]
                    (fresh cx "d") (fun d ->
                      B.cont_app sp k [ B.var sp d ]))))
  | IR.MapData when (match a with IR.EListNil _ -> true | _ -> false) ->
      bind_prim cx sp C.PMkNilPairData [B.unit sp] (fresh cx "nil")
        (fun nil -> B.prim sp C.PMapData [B.var sp nil] k)
  | IR.MapData when
      (match a with IR.EUnop (IR.MkNilPairData, _, _) -> true | _ -> false) ->
      (* [MapData (MkNilPairData ())]: the builtin yields the native
         pair list [PMapData] consumes directly, not the Data-list
         [lower_map_data] walks (feeding it there traps in
         [UnListData]). Evaluate the unit operand for its effects,
         then build the empty map directly, as for [EListNil]. *)
      let inner =
        match a with
        | IR.EUnop (_, inner, _) -> inner
        | _ -> assert false
      in
      ltv cx env inner (fun _ ->
          bind_prim cx sp C.PMkNilPairData [ B.unit sp ] (fresh cx "nil")
            (fun nil -> B.prim sp C.PMapData [ B.var sp nil ] k))
  | IR.MapData -> lower_map_data lower ltv cx env sp a k
  | IR.UnConstrTag ->
      ltv cx env a (fun av ->
          if rep_of_expr cx env a = Rep_sop then
            (* SOP tag: branch index over the variant/record tags. *)
            let tags =
              match tyof cx env a with
              | IR.TRecord { constr_tag = ctag; _ } -> [ (0, ctag) ]
              | IR.TVariant { arms = varms; _ } ->
                  List.mapi
                    (fun pos (x : IR.variant_arm) -> (pos, x.arm_tag)) varms
              | IR.TOption { some_tag = st; none_tag = nt; _ } ->
                  [ (0, st); (1, nt) ]
              | _ -> fail_l sp "CIR-E-LOWER" "UnConstrTag needs a constr type"
            in
            let max_idx = List.fold_left (fun m (i, _) -> max m i) 0 tags in
            B.case_ sp (B.var sp av)
              (List.init (max_idx + 1) (fun i ->
                   match List.find_opt (fun (ci, _) -> ci = i) tags with
                   | Some (_, dtag) -> B.cont_app sp k [ B.int sp dtag ]
                   | None -> cerr cx sp "cir: bad SOP tag"))
          else
            with_constr_parts cx sp (B.var sp av) (fun tagv _ ->
                B.cont_app sp k [ B.var sp tagv ]))
  | IR.UnConstrFields ->
      ltv cx env a (fun av ->
          if rep_of_expr cx env a = Rep_sop then
            let branches =
              match tyof cx env a with
              | IR.TRecord { constr_tag = _ctag; fields = rfields; _ } ->
                  [ (0, List.map snd rfields) ]
              | IR.TVariant { arms = varms; _ } ->
                  List.mapi
                    (fun pos (x : IR.variant_arm) ->
                      (pos, List.map snd x.arm_fields))
                    varms
              | IR.TOption { some_tag = _st; none_tag = _nt; elem; _ } ->
                  [ (0, [ elem ]); (1, []) ]
              | _ ->
                  fail_l sp "CIR-E-LOWER" "UnConstrFields needs a constr type"
            in
            let max_tag =
              List.fold_left (fun m (t, _) -> max m t) 0 branches
            in
            B.case_ sp (B.var sp av)
              (List.init (max_tag + 1) (fun i ->
                   match List.find_opt (fun (t, _) -> t = i) branches with
                   | None -> cerr cx sp "cir: bad SOP tag"
                   | Some (_, tys) ->
                       let fvs = List.map (fun _ -> fresh cx "sf") tys in
                       let rec go tys fvs acc =
                         match (tys, fvs) with
                         | [], [] -> list_of_terms cx sp (List.rev acc) k
                         | ty :: trest, fv :: frest ->
                             let k2 = fresh cx "kenc" in
                             let dv = fresh cx "dv" in
                             let frep =
                               if is_prim_ty ty then Rep_native else Rep_sop
                             in
                             B.letcont sp k2 [ dv ]
                               (go trest frest (B.var sp dv :: acc))
                               (encode_as_rep cx sp ty frep fv k2)
                         | _ ->
                             fail_l sp "CIR-E-LOWER" "SOP field drift"
                       in
                       lam_wrap fvs (go tys fvs [])))
          else
            with_constr_parts cx sp (B.var sp av) (fun _ fields ->
                bind_prim cx sp C.PListData [ B.var sp fields ]
                  (fresh cx "d") (fun d -> B.cont_app sp k [ B.var sp d ])))
  | IR.UnIData ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PUnIData [ B.var sp av ] (fresh cx "n")
            (fun n -> B.cont_app sp k [ B.var sp n ]))
  | IR.UnBData ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PUnBData [ B.var sp av ] (fresh cx "bs")
            (fun bs -> B.cont_app sp k [ B.var sp bs ]))
  | IR.UnListData ->
      ltv cx env a (fun av ->
          probe_kind cx sp (B.var sp av) C.PUnListData 2
            "cir: UnListData needs a list"
            (fun () -> B.cont_app sp k [ B.var sp av ]))
  | IR.UnMapData -> lower_unmap_data lower ltv cx env sp a k
  | IR.BlsG1Neg ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PBls12_381_G1_neg [ B.var sp av ]
            (fresh cx "p") (fun p -> B.cont_app sp k [ B.var sp p ]))
  | IR.BlsG1Compress ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PBls12_381_G1_compress [ B.var sp av ]
            (fresh cx "bs") (fun bs -> B.cont_app sp k [ B.var sp bs ]))
  | IR.BlsG1Uncompress ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PBls12_381_G1_uncompress [ B.var sp av ]
            (fresh cx "p") (fun p -> B.cont_app sp k [ B.var sp p ]))
  | IR.BlsG2Neg ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PBls12_381_G2_neg [ B.var sp av ]
            (fresh cx "p") (fun p -> B.cont_app sp k [ B.var sp p ]))
  | IR.BlsG2Compress ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PBls12_381_G2_compress [ B.var sp av ]
            (fresh cx "bs") (fun bs -> B.cont_app sp k [ B.var sp bs ]))
  | IR.BlsG2Uncompress ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PBls12_381_G2_uncompress [ B.var sp av ]
            (fresh cx "p") (fun p -> B.cont_app sp k [ B.var sp p ]))
  | IR.EncodeData ty ->
      ltv cx env a (fun av ->
          encode_as_rep cx sp ty (rep_of_expr cx env a) av k)
  | IR.DecodeData (IR.TMap { key = IR.TOpaqueData; value = IR.TOpaqueData })
    when cx.guard_unwraps && not cx.debug_labels && tyof cx env a = IR.TOpaqueData ->
      (* An explicit conversion from opaque Data to a raw map is the
         partial unMapData primitive. Preserve its fault on a non-map,
         even under audit guards for declarative schema decoding. *)
      ltv cx env a (fun av ->
          bind_prim cx sp C.PUnMapData [ B.var sp av ] (fresh cx "probe")
            (fun _ -> B.cont_app sp k [ B.var sp av ]))
  | IR.DecodeData ty ->
      ltv cx env a (fun av ->
          decode_as_rep cx sp (tyof cx env a) ty (rep_of_expr cx env a) av k)
  | IR.SerialiseData ->
      ltv cx env a (fun av ->
          if rep_of_expr cx env a = Rep_sop then
            let kd = fresh cx "ksr" in
            let dv = fresh cx "sr" in
            let ty = tyof cx env a in
            B.letcont sp kd [ dv ]
              (bind_prim cx sp C.PSerialiseData [ B.var sp dv ]
                 (fresh cx "s") (fun s -> B.cont_app sp k [ B.var sp s ]))
              (encode_as_rep cx sp ty Rep_sop av kd)
          else
            bind_prim cx sp C.PSerialiseData [ B.var sp av ] (fresh cx "s")
              (fun s -> B.cont_app sp k [ B.var sp s ]))

(** Comparisons are single native builtins ([lessThanInteger] /
    [lessThanEqualsInteger]); no branching, one use of [k]. *)
let lower_cmp cx sp ~bytes op a_term b_term k =
  let lt, lte =
    if bytes then (C.PLessThanByteString, C.PLessThanEqualsByteString)
    else (C.PLt, C.PLte)
  in
  let prim, args =
    match op with
    | `Lt -> (lt, [ a_term; b_term ])
    | `Lte -> (lte, [ a_term; b_term ])
    | `Gt -> (lt, [ b_term; a_term ])
    | `Gte -> (lte, [ b_term; a_term ])
  in
  bind_prim cx sp prim args (fresh cx "c") (fun c ->
      B.cont_app sp k [ B.var sp c ])

(** Cached wire cell of a bytes-like record/tuple field. The cell is
    still [Data]; decoding it would be [unBData] plus [equalsByteString].
    Comparing the two cells with [equalsData] is the same result on
    well-formed byte cells and is smaller. Only used when field-kind
    probes are already elided: a non-byte cell then compares unequal
    instead of failing [unBData]. *)
let rec bytes_data_cell cx env e =
  match e with
  | IR.EVar (x, _) -> (
      match List.assoc_opt x env with
      | Some (_, Rep_data, cv, _) when IR.is_bytes_like (tyof cx env e) ->
          Some cv
      (* A native bytes binder decoded from a known wire cell carries
         that cell as its sole split (see the [ELet] binder in
         [lower_expr] and [bind_decoded_fields]). *)
      | Some (_, _, _, [cell]) when IR.is_bytes_like (tyof cx env e) ->
          Some cell
      | _ -> None)
  | IR.EScriptSubject _ ->
      (* The preamble binds [cir_subject] to the ScriptInfo payload
         head field cell. Callers guard by the operand's bytes-like
         type (the subject's own [tyof] is [TOpaqueData]). *)
      Some "cir_subject"
  | IR.EUnop (IR.UnBData, inner, _) -> bytes_data_cell cx env inner
  | IR.EUnop (IR.DecodeData ty, inner, _)
    when IR.is_bytes_like ty ->
      bytes_data_cell cx env inner
  | IR.EProject
      ( IR.EUnop
          ( IR.DecodeData
              (IR.TRecord { constr_tag = 0; fields = [_; _; _]; _ }),
            IR.EVar (x, _),
            _ ),
        i,
        _ ) -> (
      (* A mint element decoded inline: its cells are the element
         variable's split fields (see [known_record]). *)
      match split_field env x i with
      | Some cell when IR.is_bytes_like (tyof cx env e) -> Some cell
      | _ -> None)
  | IR.EProject (IR.EVar (x, _), i, _) -> (
      match split_field env x i with
      | None -> None
      | Some cell ->
          let ft =
            match List.assoc_opt x env with
            | Some (IR.TRecord { fields; _ }, _, _, _) -> (
                match List.nth_opt fields i with
                | Some (_, t) -> t
                | None -> IR.TOpaqueData)
            | Some (IR.TTuple ts, _, _, _) -> (
                match List.nth_opt ts i with
                | Some t -> t
                | None -> IR.TOpaqueData)
            | _ -> IR.TOpaqueData
          in
          (* Opaque-typed fold elements carry no declared field type;
             the operand's own bytes-like type is the same guard. *)
          if IR.is_bytes_like ft then Some cell
          else if ft = IR.TOpaqueData && IR.is_bytes_like (tyof cx env e) then
            Some cell
          else None)
  | _ -> None

let lower_binop (lower : lower_fn) (ltv : ltv_fn) cx env sp op a b k =
  match op with
  | IR.And ->
      ltv cx env a (fun av ->
          join cx sp k (fun jk ->
              B.if_ sp (B.var sp av)
                (lower cx env b jk)
                (B.cont_app sp jk [ B.bool sp false ])))
  | IR.Or ->
      ltv cx env a (fun av ->
          join cx sp k (fun jk ->
              B.if_ sp (B.var sp av)
                (B.cont_app sp jk [ B.bool sp true ])
                (lower cx env b jk)))
  | IR.Eq ->
      let cells =
        if cx.elide_field_kinds && not cx.debug_labels then
          (bytes_data_cell cx env a, bytes_data_cell cx env b)
        else (None, None)
      in
      (match cells with
       | Some ca, Some cb ->
           bind_prim cx sp C.PEqualsData [ B.var sp ca; B.var sp cb ]
             (fresh cx "eq") (fun eq -> B.cont_app sp k [ B.var sp eq ])
       (* One-sided cell: the other operand is evaluated only after
          the (already-bound) cell side, preserving strict order;
          its bytes value is wrapped once with [bData]. *)
       | Some ca, None when IR.is_bytes_like (tyof cx env b) ->
           ltv cx env b (fun bv ->
               bind_prim cx sp C.PBData [ B.var sp bv ] (fresh cx "bd")
                 (fun bd ->
                   bind_prim cx sp C.PEqualsData
                     [ B.var sp ca; B.var sp bd ]
                     (fresh cx "eq")
                     (fun eq -> B.cont_app sp k [ B.var sp eq ])))
       | None, Some cb when IR.is_bytes_like (tyof cx env a) ->
           ltv cx env a (fun av ->
               bind_prim cx sp C.PBData [ B.var sp av ] (fresh cx "ad")
                 (fun ad ->
                   bind_prim cx sp C.PEqualsData
                     [ B.var sp ad; B.var sp cb ]
                     (fresh cx "eq")
                     (fun eq -> B.cont_app sp k [ B.var sp eq ])))
       | _ ->
           let ta = tyof cx env a in
           let tb = tyof cx env b in
           ltv cx env a (fun av ->
               ltv cx env b (fun bv ->
                   lower_eq cx sp ta (rep_of_expr cx env a) av tb
                     (rep_of_expr cx env b) bv k)))
  | IR.Neq ->
      let ta = tyof cx env a in
      let tb = tyof cx env b in
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              join cx sp k (fun jk ->
                  let k_eq = fresh cx "keq" in
                  let eqv = fresh cx "eq" in
                  B.letcont sp k_eq [ eqv ]
                    (B.if_ sp (B.var sp eqv)
                       (B.cont_app sp jk [ B.bool sp false ])
                       (B.cont_app sp jk [ B.bool sp true ]))
                    (lower_eq cx sp ta (rep_of_expr cx env a) av tb
                       (rep_of_expr cx env b) bv k_eq))))
  | IR.Lt | IR.Lte | IR.Gt | IR.Gte ->
      let cmp =
        match op with
        | IR.Lt -> `Lt
        | IR.Lte -> `Lte
        | IR.Gt -> `Gt
        | _ -> `Gte
      in
      let bytes =
        IR.is_bytes_like (tyof cx env a) && IR.is_bytes_like (tyof cx env b)
      in
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              lower_cmp cx sp ~bytes cmp (B.var sp av) (B.var sp bv) k))
  | IR.Add | IR.Sub | IR.Mul | IR.Div | IR.Quot | IR.Rem | IR.Mod ->
      let prim =
        match op with
        | IR.Add -> C.PAdd
        | IR.Sub -> C.PSub
        | IR.Mul -> C.PMul
        | IR.Div -> C.PDiv
        | IR.Quot -> C.PQuotient
        | IR.Rem -> C.PRemainder
        | _ -> C.PMod
      in
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp prim [ B.var sp av; B.var sp bv ]
                (fresh cx "n") (fun n -> B.cont_app sp k [ B.var sp n ])))
  | IR.AppendBytes ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp C.PAppendByteString
                [ B.var sp av; B.var sp bv ]
                (fresh cx "bs") (fun bs -> B.cont_app sp k [ B.var sp bs ])))
  | IR.AppendString | IR.EqualsString ->
      let decode x next =
        bind_prim cx sp C.PDecodeUtf8 [ B.var sp x ] (fresh cx "s") next
      in
      ltv cx env a (fun av ->
        ltv cx env b (fun bv ->
          decode av (fun sa ->
            decode bv (fun sb ->
              let args = [ B.var sp sa; B.var sp sb ] in
              let return v = B.cont_app sp k [ B.var sp v ] in
              if op = IR.EqualsString then
                bind_prim cx sp C.PEqualsString args (fresh cx "ok") return
              else
                bind_prim cx sp C.PAppendString args (fresh cx "s") (fun s ->
                  bind_prim cx sp C.PEncodeUtf8 [ B.var sp s ] (fresh cx "bs") return)))))
  | IR.ChooseUnit ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp C.PChooseUnit
                [ B.var sp av; B.var sp bv ]
                (fresh cx "v") (fun v -> B.cont_app sp k [ B.var sp v ])))
  | IR.ConsByte ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp C.PConsByteString
                [ B.var sp av; B.var sp bv ]
                (fresh cx "bs") (fun bs -> B.cont_app sp k [ B.var sp bs ])))
  | IR.ReplicateByte ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp C.PReplicateByte
                [ B.var sp av; B.var sp bv ]
                (fresh cx "bs") (fun bs -> B.cont_app sp k [ B.var sp bs ])))
  | IR.IndexByte ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp C.PIndexByteString
                [ B.var sp av; B.var sp bv ]
                (fresh cx "n") (fun n -> B.cont_app sp k [ B.var sp n ])))
  | IR.BitAnd | IR.BitOr | IR.BitXor ->
      (* Plutus V3 bitwise builtins take a leading fill-direction flag:
         [true] extends the result to the longer input (the shorter is
         right-padded with the identity: [0xff] for AND, [0x00] for
         OR/XOR), so equal-length operands — the normal case — are
         unaffected. ([pluc]-verified: [and True #ff00f0 #0f = #0f00f0].) *)
      let prim =
        match op with
        | IR.BitAnd -> C.PAndByteString
        | IR.BitOr -> C.POrByteString
        | _ -> C.PXorByteString
      in
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp prim
                [ B.bool sp true; B.var sp av; B.var sp bv ]
                (fresh cx "bs") (fun bs -> B.cont_app sp k [ B.var sp bs ])))
  | IR.ShiftBytes ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp C.PShiftByteString
                [ B.var sp av; B.var sp bv ]
                (fresh cx "bs") (fun bs -> B.cont_app sp k [ B.var sp bs ])))
  | IR.RotateBytes ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp C.PRotateByteString
                [ B.var sp av; B.var sp bv ]
                (fresh cx "bs") (fun bs -> B.cont_app sp k [ B.var sp bs ])))
  | IR.ReadBit ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp C.PTestBitByteString
                [ B.var sp av; B.var sp bv ]
                (fresh cx "ok") (fun ok -> B.cont_app sp k [ B.var sp ok ])))
  | IR.ByteStringToInteger ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp C.PByteStringToInteger
                [ B.var sp av; B.var sp bv ]
                (fresh cx "n") (fun n -> B.cont_app sp k [ B.var sp n ])))
  | IR.ConstrData ->
      (* The consumer's unListData is itself the kind check. Leave
         labelled diagnostics alone, and evaluate tag before fields. *)
      let b = match b with
        | IR.EUnop (IR.UnListData, d, _) when not cx.debug_labels -> d
        | _ -> b
      in
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              expect_kind cx sp (B.var sp bv) 2 "cir: ConstrData needs a list"
                (fun () ->
                  bind_prim cx sp C.PUnListData [ B.var sp bv ]
                    (fresh cx "xs") (fun xs ->
                      bind_prim cx sp C.PConstrData
                        [ B.var sp av; B.var sp xs ]
                        (fresh cx "d") (fun d ->
                          B.cont_app sp k [ B.var sp d ])))))
  | IR.BlsG1Add ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp C.PBls12_381_G1_add
                [ B.var sp av; B.var sp bv ]
                (fresh cx "p") (fun p -> B.cont_app sp k [ B.var sp p ])))
  | IR.BlsG1Equal ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp C.PBls12_381_G1_equal
                [ B.var sp av; B.var sp bv ]
                (fresh cx "ok") (fun ok -> B.cont_app sp k [ B.var sp ok ])))
  | IR.BlsG1ScalarMul ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp C.PBls12_381_G1_scalarMul
                [ B.var sp av; B.var sp bv ]
                (fresh cx "p") (fun p -> B.cont_app sp k [ B.var sp p ])))
  | IR.BlsG1HashToGroup ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp C.PBls12_381_G1_hashToGroup
                [ B.var sp av; B.var sp bv ]
                (fresh cx "p") (fun p -> B.cont_app sp k [ B.var sp p ])))
  | IR.BlsG2Add ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp C.PBls12_381_G2_add
                [ B.var sp av; B.var sp bv ]
                (fresh cx "p") (fun p -> B.cont_app sp k [ B.var sp p ])))
  | IR.BlsG2Equal ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp C.PBls12_381_G2_equal
                [ B.var sp av; B.var sp bv ]
                (fresh cx "ok") (fun ok -> B.cont_app sp k [ B.var sp ok ])))
  | IR.BlsG2ScalarMul ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp C.PBls12_381_G2_scalarMul
                [ B.var sp av; B.var sp bv ]
                (fresh cx "p") (fun p -> B.cont_app sp k [ B.var sp p ])))
  | IR.BlsG2HashToGroup ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp C.PBls12_381_G2_hashToGroup
                [ B.var sp av; B.var sp bv ]
                (fresh cx "p") (fun p -> B.cont_app sp k [ B.var sp p ])))
  | IR.BlsMillerLoop ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp C.PBls12_381_millerLoop
                [ B.var sp av; B.var sp bv ]
                (fresh cx "r") (fun r -> B.cont_app sp k [ B.var sp r ])))
  | IR.BlsMulMlResult ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp C.PBls12_381_mulMlResult
                [ B.var sp av; B.var sp bv ]
                (fresh cx "r") (fun r -> B.cont_app sp k [ B.var sp r ])))
  | IR.BlsFinalVerify ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp C.PBls12_381_finalVerify
                [ B.var sp av; B.var sp bv ]
                (fresh cx "ok") (fun ok -> B.cont_app sp k [ B.var sp ok ])))

(** [WriteBits (bs, indices, flag)]: the ledger [writeBits] takes a native
    [List Integer], not [Data], so the [TList TInt] index list is
    converted elementwise ([unIData], consed onto an empty integer-list
    base). Setting the same flag at several indices commutes, so the
    cons-reversed order is unobservable. *)
let lower_write_bits _lower ltv cx env sp bs indices flag k =
  ltv cx env bs (fun bsv ->
      ltv cx env indices (fun iv ->
          ltv cx env flag (fun fv ->
              expect_kind cx sp (B.var sp iv) 2 "cir: WriteBits needs a list"
                (fun () ->
                  bind_prim cx sp C.PUnListData [ B.var sp iv ]
                    (fresh cx "xs") (fun xs ->
                      let self = fresh cx "self" in
                      let xsv = fresh cx "lxs" in
                      let accv = fresh cx "acc" in
                      let walk =
                        (if not cx.debug_labels then
      let hdv = fresh cx "hd" in
      let tlv = fresh cx "tl" in
      B.case_ sp (B.var sp xsv)
        [ lam_wrap [ hdv; tlv ] (bind_prim cx sp C.PUnIData
                                         [ B.var sp hdv ] (fresh cx "i")
                                         (fun i ->
                                           bind_prim cx sp C.PMkCons
                                             [ B.var sp i; B.var sp accv ]
                                             (fresh cx "acc2") (fun acc2 ->
                                               C.TApp
                                                 ( C.TVar self,
                                                   [
                                                     B.var sp tlv;
                                                     B.var sp acc2;
                                                   ] )))); (bind_prim cx sp C.PWriteBitByteString
                                 [
                                   B.var sp bsv;
                                   B.var sp accv;
                                   B.var sp fv;
                                 ]
                                 (fresh cx "bs2") (fun bs2 ->
                                   B.cont_app sp k [ B.var sp bs2 ])) ]
    else
    bind_prim cx sp C.PNullList [ B.var sp xsv ]
                          (fresh cx "isnil") (fun isnil ->
                            B.if_ sp (B.var sp isnil)
                              (bind_prim cx sp C.PWriteBitByteString
                                 [
                                   B.var sp bsv;
                                   B.var sp accv;
                                   B.var sp fv;
                                 ]
                                 (fresh cx "bs2") (fun bs2 ->
                                   B.cont_app sp k [ B.var sp bs2 ]))
                              (bind_prim cx sp C.PHeadList
                                 [ B.var sp xsv ] (fresh cx "hd")
                                 (fun hdv ->
                                   bind_prim cx sp C.PTailList
                                     [ B.var sp xsv ] (fresh cx "tl")
                                     (fun tlv ->
                                       bind_prim cx sp C.PUnIData
                                         [ B.var sp hdv ] (fresh cx "i")
                                         (fun i ->
                                           bind_prim cx sp C.PMkCons
                                             [ B.var sp i; B.var sp accv ]
                                             (fresh cx "acc2") (fun acc2 ->
                                               C.TApp
                                                 ( C.TVar self,
                                                   [
                                                     B.var sp tlv;
                                                     B.var sp acc2;
                                                   ] ))))))))
                      in
                      let loop_fn = fix_app self [ xsv; accv ] walk in
                      let loopv = fresh cx "loop" in
                      bind_prim cx sp C.PMkNilIntegerList [ B.unit sp ]
                        (fresh cx "nil") (fun nil ->
                          B.let_ sp loopv loop_fn
                            (C.TApp
                               ( C.TVar loopv,
                                 [ B.var sp xs; B.var sp nil ]))))))))

let lower_ternop (lower : lower_fn) (ltv : ltv_fn) cx env sp op a b c k =
  ignore lower;
  match op with
  | IR.MulDiv ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              ltv cx env c (fun cv ->
                  bind_prim cx sp C.PMul
                    [ B.var sp av; B.var sp bv ]
                    (fresh cx "p") (fun p ->
                      bind_prim cx sp C.PDiv
                        [ B.var sp p; B.var sp cv ]
                        (fresh cx "q") (fun q ->
                          B.cont_app sp k [ B.var sp q ])))))
  | IR.SliceBytes ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              ltv cx env c (fun cv ->
                  bind_prim cx sp C.PSliceByteString
                    [ B.var sp av; B.var sp bv; B.var sp cv ]
                    (fresh cx "bs") (fun bs ->
                      B.cont_app sp k [ B.var sp bs ]))))
  | IR.VerifyEd25519 | IR.VerifyEcdsaSecp256k1 | IR.VerifySchnorrSecp256k1
    ->
      let prim =
        match op with
        | IR.VerifyEd25519 -> C.PVerifyEd25519Signature
        | IR.VerifyEcdsaSecp256k1 -> C.PVerifyEcdsaSecp256k1Signature
        | _ -> C.PVerifySchnorrSecp256k1Signature
      in
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              ltv cx env c (fun cv ->
                  bind_prim cx sp prim
                    [ B.var sp av; B.var sp bv; B.var sp cv ]
                    (fresh cx "ok") (fun ok ->
                      B.cont_app sp k [ B.var sp ok ]))))
  | IR.IntegerToByteString ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              ltv cx env c (fun cv ->
                  bind_prim cx sp C.PIntegerToByteString
                    [ B.var sp av; B.var sp bv; B.var sp cv ]
                    (fresh cx "bs") (fun bs ->
                      B.cont_app sp k [ B.var sp bs ]))))
  | IR.WriteBits -> lower_write_bits lower ltv cx env sp a b c k
  | IR.ExpModInteger ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              ltv cx env c (fun cv ->
                  bind_prim cx sp C.PExpModInteger
                    [ B.var sp av; B.var sp bv; B.var sp cv ]
                    (fresh cx "n") (fun n ->
                      B.cont_app sp k [ B.var sp n ]))))

(* ------------------------------------------------------------------ *)
(* Expression lowering: records and variants.                         *)
(* ------------------------------------------------------------------ *)

(** Decode each arm field and bind it to a fresh CPS name (the source
    binder name stays in the environment and the source map only). *)
let rec bind_decoded_fields cx sp fvs tys binders env next =
  match (fvs, tys, binders) with
  | [], [], [] -> next env
  | fv :: fs, (_, ft) :: ts, (bn, _bt) :: bs ->
      let kd = fresh cx "kd" in
      let dv = fresh cx "dv" in
      let cv = user_var cx sp bn in
      let inner =
        bind_decoded_fields cx sp fs ts bs
          ((bn, (ft, rep_of_decoded_ty ft, cv,
                 if cx.elide_field_kinds && IR.is_bytes_like ft then [fv]
                 else [])) :: env) next
      in
      (* Unchecked builds may drop a bytes decode whose native binder
         no remaining use reads (every use went through the cached
         cell): the [unBData] trap on a malformed cell is part of
         the elided field-kind checking. *)
      let module Opt = Cabol_cps.Optimize in
      if cx.elide_field_kinds && IR.is_bytes_like ft
         && not (Opt.SSet.mem cv (Opt.free_vars_cps inner)) then inner
      else
        B.letcont sp kd [ dv ]
          (B.let_ sp cv (B.var sp dv) inner)
          (decode_as cx sp ft fv kd)
  | _ -> fail_l sp "CIR-E-LOWER" "arm binder drift after validate"

let lower_make_record (lower : lower_fn) (ltv : ltv_fn) cx env sp ty fields
    k =
  ignore lower;
  match ty with
  | IR.TRecord ({ constr_tag = ctag; fields = rfields; _ } as _r) ->
      let field_reps = List.map (rep_of_expr cx env) fields in
      if sop_fields_ok (List.map snd rfields) field_reps then
        (* Pillar 1D: native SOP record — zero Data encoding. *)
        let rec go exprs acc next =
          match exprs with
          | [] -> next (List.rev acc)
          | e :: es ->
              ltv cx env e (fun ev -> go es (ev :: acc) next)
        in
        go fields []
          (fun cells ->
            B.cont_app sp k
              [ B.constr sp 0 (List.map (B.var sp) cells) ])
      else
        let rec go tys exprs reps acc next =
          match (tys, exprs, reps) with
          | [], [], [] -> next (List.rev acc)
          | (_, ft) :: ts, e :: es, fr :: reps' ->
              ltv cx env e (fun ev ->
                  let ke = fresh cx "ke" in
                  let ed = fresh cx "ed" in
                  B.letcont sp ke [ ed ]
                    (go ts es reps' (B.var sp ed :: acc) next)
                    (encode_as_rep cx sp ft fr ev ke))
          | _ -> fail_l sp "CIR-E-LOWER" "record arity drift after validate"
        in
        go rfields fields field_reps []
          (fun cells -> constr_data cx sp ctag cells k)
  | _ -> fail_l sp "CIR-E-LOWER" "EMakeRecord needs a record type"

(* Only a mint step gives an opaque binder three known raw fields.
   Its Data constructor has tag zero and exactly three fields. The
   selected field still passes through its ordinary decoder. *)
let known_record env = function
  | IR.EUnop (IR.DecodeData (IR.TRecord { constr_tag = 0;
      fields = [_; _; _]; _ }), IR.EVar (x, _), _) ->
      (match List.assoc_opt x env with
       | Some (IR.TOpaqueData, _, v, ([_; _; _] as cells)) -> Some (v, cells)
       | _ -> None)
  | _ -> None

let lower_project (lower : lower_fn) (ltv : ltv_fn) cx env sp r i k =
  ignore lower;
  let rt = tyof cx env r in
  let field_ty =
    match rt with
    | IR.TRecord { constr_tag = ctag; fields = rfields; _ } -> (
        match List.nth_opt rfields i with
        | Some (_, t) -> (t, Some ctag)
        | None -> fail_l sp "CIR-E-LOWER" "project index drift")
    | IR.TTuple ts -> (
        match List.nth_opt ts i with
        | Some t -> (t, None)
        | None -> fail_l sp "CIR-E-LOWER" "tuple index drift")
    | _ -> fail_l sp "CIR-E-LOWER" "EProject needs a record or tuple"
  in
  let ft, tag_opt = field_ty in
  let decode_field fv =
    let kd = fresh cx "kd" in
    let dv = fresh cx "dv" in
    B.letcont sp kd [ dv ]
      (decode_as cx sp ft dv k)
      (B.cont_app sp kd [ B.var sp fv ])
  in
  (* Pillar 1D: project a native SOP record with one [Case]. *)
  let sop_case =
    if rep_of_expr cx env r = Rep_sop then
      match rt with
      | IR.TRecord { fields = rfields; _ } ->
          Some (List.length rfields)
      | _ -> None
    else None
  in
  let cached =
    match r with
    | IR.EVar (x, _) -> split_field env x i
    | _ -> Option.bind (known_record env r) (fun (_, cells) -> List.nth_opt cells i)
  in
  match sop_case, cached with
  | Some _, Some fv -> B.cont_app sp k [ B.var sp fv ]
  | Some nf, None ->
      ltv cx env r (fun rv ->
          let fvs = List.init nf (fun _ -> fresh cx "sf") in
          let fv_i = List.nth fvs i in
          (* B9: SOP records always carry tag 0 — one-branch Case. *)
          B.case_ sp (B.var sp rv)
            [ lam_wrap fvs (B.cont_app sp k [ B.var sp fv_i ]) ])
  | None, Some fv -> decode_field fv
  | None, None ->
  ltv cx env r (fun rv ->
      match tag_opt with
      | Some tag ->
          split_constr cx sp (B.var sp rv) tag "cir: bad record project"
            (fun fields -> nth_field cx sp fields i decode_field)
      | None ->
          expect_kind cx sp (B.var sp rv) 2 "cir: bad tuple project"
            (fun () ->
              bind_prim cx sp C.PUnListData [ B.var sp rv ] (fresh cx "xs")
                (fun xs -> nth_field cx sp xs i decode_field)))

let lower_make_variant (lower : lower_fn) (ltv : ltv_fn) cx env sp ty tag
    args k =
  ignore lower;
  match ty with
  | IR.TVariant ({ arms = varms; _ } as _v) -> (
      match
        List.find_opt (fun (a : IR.variant_arm) -> a.arm_tag = tag) varms
      with
      | None -> fail_l sp "CIR-E-LOWER" "variant tag drift after validate"
      | Some arm ->
          let arg_reps = List.map (rep_of_expr cx env) args in
          if sop_fields_ok (List.map snd arm.IR.arm_fields) arg_reps then
            (* Pillar 1D: native SOP variant at the arm's spec index. *)
            let arm_idx =
              findi_opt
                (fun _ (x : IR.variant_arm) -> x.arm_tag = tag) varms
            in
            let idx =
              match arm_idx with
              | Some i -> i
              | None -> fail_l sp "CIR-E-LOWER" "variant tag drift"
            in
            let rec go exprs acc next =
              match exprs with
              | [] -> next (List.rev acc)
              | e :: es -> ltv cx env e (fun ev -> go es (ev :: acc) next)
            in
            go args []
              (fun cells ->
                B.cont_app sp k
                  [ B.constr sp idx (List.map (B.var sp) cells) ])
          else
            let rec go tys exprs reps acc next =
              match (tys, exprs, reps) with
              | [], [], [] -> next (List.rev acc)
              | (_, ft) :: ts, e :: es, fr :: reps' ->
                  ltv cx env e (fun ev ->
                      let ke = fresh cx "ke" in
                      let ed = fresh cx "ed" in
                      B.letcont sp ke [ ed ]
                        (go ts es reps' (B.var sp ed :: acc) next)
                        (encode_as_rep cx sp ft fr ev ke))
              | _ ->
                  fail_l sp "CIR-E-LOWER"
                    "variant arity drift after validate"
            in
            go arm.IR.arm_fields args arg_reps []
              (fun cells -> constr_data cx sp tag cells k))
  | _ -> fail_l sp "CIR-E-LOWER" "EMakeVariant needs a variant type"

(** Shared-runtime ops for this lowering context (Wave 4d-1): the
    kernel in [V3_cps_rt_core] instantiated with the located builder. *)
let rt_ops cx sp =
  V3_cps_rt.make_ops ~fresh:(fresh cx) ~span:sp
    ~debug_labels:cx.debug_labels ~lam_wrap ~fix_app

(** Single-pass association lookup over an unMapData pair list.
    [found_k] receives the value Data variable; [absent] runs on miss.
    Canonical implementation: [V3_cps_rt_core.lookup_map] via the
    [V3_cps_rt] facade. *)
let lookup_map ?equal cx sp pairs_var key_term found_k absent =
  let split_pair pair key value body =
    B.case_ sp (B.var sp pair) [lam_wrap [key; value] body]
  in
  V3_cps_rt.lookup_map ?equal ~split_pair (rt_ops cx sp)
    ~names:(V3_cps_rt.lookup_names ~fresh:(fresh cx))
    ~found_var:(fun () -> fresh cx "vl")
    ~pairs:pairs_var ~key:key_term found_k absent

(* The search key is encoded as BData. A
   malformed entry of another Data kind must still compare unequal,
   allowing the search to continue to a later matching key. *)
(** Whether [key] is a variable or literal: evaluating it cannot fail
    or diverge, so re-evaluating it per entry (as the unchecked
    [equalsData] key test below does) is sound. *)
let key_is_total = function
  | C.TVar _ | C.TValue _ -> true
  | C.TLocated (_, t) -> (match t with C.TVar _ | C.TValue _ -> true | _ -> false)
  | _ -> false

let lookup_bytes_key cx sp pairs key found absent =
  (* Unchecked ([field_kinds] off): compare whole cells with
     [equalsData] against one [bData] wrap of the key. A non-bytes
     cell compares unequal and the search continues, exactly the
     checked [chooseData] verdict, without the kind dispatch or the
     per-entry [unBData]. The key is re-evaluated per entry, so only
     var/literal keys qualify. *)
  if cx.elide_field_kinds && not cx.debug_labels && key_is_total key then
    let equal hk next =
      bind_prim cx sp C.PBData [ key ] (fresh cx "keyd") (fun keyd ->
          bind_prim cx sp C.PEqualsData [ B.var sp hk; B.var sp keyd ]
            (fresh cx "eq") next)
    in
    lookup_map ~equal cx sp pairs key found absent
  else
  let equal hk next =
    let no = B.bool sp false in
    bind_prim cx sp C.PChooseData
      [B.var sp hk; no; no; no; no; B.bool sp true; no]
      (fresh cx "bytes") (fun bytes ->
        let eq = fresh cx "eq" and k = fresh cx "keq" in
        B.letcont sp k [eq] (next eq)
          (B.if_ sp (B.var sp bytes)
             (bind_prim cx sp C.PUnBData [B.var sp hk] (fresh cx "key")
                (fun v -> B.prim sp C.PEqualsByteString
                   [B.var sp v; key] k))
             (B.cont_app sp k [no])))
  in
  lookup_map ~equal cx sp pairs key found absent

(** Map lookup by an already-[Data] key cell (unchecked builds whose
    key operand is a cached wire cell): compare entry keys with
    [equalsData] directly, no [bData] wrap and no [unBData] decode of
    the key. Same verdicts as [lookup_bytes_key] on byte cells. *)
let lookup_data_key cx sp pairs cell found absent =
  let equal hk next =
    bind_prim cx sp C.PEqualsData [ B.var sp hk; B.var sp cell ]
      (fresh cx "eq") next
  in
  lookup_map ~equal cx sp pairs (B.var sp cell) found absent

let lower_match (lower : lower_fn) (ltv : ltv_fn) cx env sp s arms k0 =
  let st = tyof cx env s in
  let scrut_rep = rep_of_expr cx env s in
  let binder_rep_of bt =
    if scrut_rep = Rep_sop then sop_binder_rep bt
    else rep_of_decoded_ty bt
  in
  let arm_rep (a : IR.match_arm) =
    let env' =
      List.fold_left
        (fun acc (bn, bt) -> (bn, (bt, binder_rep_of bt, "", [])) :: acc)
        env a.IR.binders
    in
    rep_of_expr cx env' a.IR.arm_body
  in
  let match_rep =
    match arms with
    | [] -> Rep_native
    | a :: rest ->
        List.fold_left (fun acc x -> unify_rep acc (arm_rep x)) (arm_rep a) rest
  in
  (* Lower arm [a] in [env'], coercing a [Rep_sop] result to [Rep_data]
     when the joined match result is [Rep_data] (Pillar 1D). *)
  let arm_term env' (a : IR.match_arm) k =
    if arm_rep a = Rep_sop && match_rep = Rep_data then
      let kd = fresh cx "kmjoin" in
      let vv = fresh cx "mjv" in
      let res_ty = tyof cx env' a.IR.arm_body in
      B.letcont sp kd [ vv ]
        (encode_as_rep cx sp res_ty Rep_sop vv k)
        (lower cx env' a.IR.arm_body kd)
    else lower cx env' a.IR.arm_body k
  in
  (* Fused [EMatchVariant (EListAt ..)] over the canonical option tags:
     drop+case the list once and bind the head cell (decoded as the
     element type, exactly as the two-step lowering did through the
     intermediate [ConstrData] option), routing negative/out-of-range
     to the None arm through one shared join. No shape check is
     dropped: [decode_as] still validates the element. *)
  let fused =
    match (s, st) with
    (* The lookup constructs its own Some/None tags. Pass the first
       matching raw value straight to the ordinary arm decoder. Preserve
       strict map/key evaluation and any checks sunk into either arm. *)
    | IR.EMapLookup (m, key, at),
      IR.TOption { some_tag = 0; none_tag = 1; elem; _ }
      when not cx.debug_labels && List.length arms = 2
           && IR.is_bytes_like (tyof cx env key) ->
        let find tag = List.find_opt (fun (a : IR.match_arm) -> a.arm_tag = tag) arms in
        (match find 0, find 1 with
         | Some ({binders = [(_, bt)]; _} as hit), Some ({binders = []; _} as miss)
           when bt = elem ->
             Some (ltv cx env m (fun mv ->
               let key_cell =
                 if cx.elide_field_kinds && not cx.debug_labels then
                   bytes_data_cell cx env key
                 else None
               in
               let with_pairs lookup =
                 expect_kind cx at (B.var at mv) 1 "cir: expected map Data" (fun () ->
                   bind_prim cx at C.PUnMapData [B.var at mv] (fresh cx "pairs")
                     (fun pairs ->
                       let with_jk jk =
                         let arm env' (a : IR.match_arm) =
                           sunk_wrap_term cx sp (sink_match_nd cx arms a.arm_body)
                             (arm_term env' a jk)
                         in
                         lookup pairs
                           (fun raw ->
                             bind_decoded_fields cx sp [raw] ["value", elem]
                               hit.binders env (fun env' -> arm env' hit))
                           (fun () -> arm env miss)
                       in
                       (* [k0] is already a continuation variable:
                          the identity join letcont would only add
                          a lam around the arms. *)
                       with_jk k0))
               in
               (match key_cell with
                | Some cell ->
                    with_pairs (fun pairs ->
                        lookup_data_key cx at pairs cell)
                | None ->
                    ltv cx env key (fun kv ->
                        with_pairs (fun pairs ->
                            lookup_bytes_key cx at pairs (B.var at kv))))))
         | _ -> None)
    | IR.EListAt (xs, idx, at_sp),
      IR.TOption { some_tag = 0; none_tag = 1; elem = ety; _ }
      when List.length arms = 2 -> (
        let find_arm tag =
          List.find_opt (fun (a : IR.match_arm) -> a.IR.arm_tag = tag) arms
        in
        match (find_arm 0, find_arm 1) with
        | Some a_some, Some a_none -> (
            match a_some.IR.binders with
            | [ (_, bt) ] when bt = ety && List.length a_none.IR.binders = 0 ->
                let some_binder = List.hd a_some.IR.binders in
                let lit_nonneg, lit_zero =
                  match idx with
                  | IR.EInt (n, _) ->
                      (Z.compare n Z.zero >= 0, Z.compare n Z.zero = 0)
                  | _ -> (false, false)
                in
                Some
                  (ltv cx env xs (fun xv ->
                       ltv cx env idx (fun iv ->
                           join cx sp k0 (fun jk ->
                               let kn = fresh_join cx in
                               let ndummy = fresh cx "none" in
                               let case_on drv =
                                 let hdv = fresh cx "hd" in
                                 let tlv = fresh cx "tl" in
                                 B.case_ at_sp (B.var at_sp drv)
                                   [
                                     lam_wrap [ hdv; tlv ]
                                       (bind_decoded_fields cx sp [ hdv ]
                                          [ ("some_elem", ety) ]
                                          [ some_binder ] env (fun env' ->
                                            sunk_wrap_term cx sp
                                              (sink_match_nd cx arms
                                                 a_some.IR.arm_body)
                                              (arm_term env' a_some jk)));
                                     B.cont_app at_sp kn [ B.unit at_sp ];
                                   ]
                               in
                               let drop_case () =
                                 expect_kind cx at_sp (B.var at_sp xv) 2
                                   "cir: EListAt needs a list"
                                   (fun () ->
                                      bind_prim cx sp C.PUnListData
                                        [ B.var at_sp xv ]
                                        (fresh cx "xs") (fun xsv ->
                                          if lit_zero then case_on xsv
                                          else
                                            bind_prim cx sp C.PDropList
                                              [
                                                B.var at_sp iv;
                                                B.var at_sp xsv;
                                              ]
                                              (fresh cx "dr")
                                              (fun drv -> case_on drv)))
                               in
                               B.letcont sp kn [ ndummy ]
                                 (sunk_wrap_term cx sp
                                    (sink_match_nd cx arms a_none.IR.arm_body)
                                    (arm_term env a_none jk))
                                 (if lit_nonneg then drop_case ()
                                  else
                                    bind_prim cx sp C.PLt
                                      [ B.var at_sp iv; B.int at_sp 0 ]
                                      (fresh cx "neg")
                                      (fun neg ->
                                        B.if_ at_sp (B.var at_sp neg)
                                          (B.cont_app at_sp kn
                                             [ B.unit at_sp ])
                                          (drop_case ())))))))
            | _ -> None)
        | _ -> None)
    | _ -> None
  in
  (match fused with
   | Some t -> t
   | None ->
  ltv cx env s (fun sv ->
      join cx sp k0 (fun k ->
      if scrut_rep = Rep_sop then
        (* Pillar 1D: native [Case] dispatch over the SOP scrutinee. *)
        (match st with
        | IR.TVariant { arms = varms; _ } ->
            B.case_ sp (B.var sp sv)
              (List.init (List.length varms) (fun j ->
                   let spec = List.nth varms j in
                   match
                     List.find_opt
                       (fun (a : IR.match_arm) -> a.IR.arm_tag = spec.arm_tag)
                       arms
                   with
                   | None -> cerr cx sp "cir: match failure"
                   | Some a ->
                       let cvs =
                         List.map
                           (fun (bn, _) -> user_var cx sp bn) a.IR.binders
                       in
                       let env' =
                         List.fold_left2
                           (fun acc (bn, bt) cv ->
                             (bn, (bt, binder_rep_of bt, cv, [])) :: acc)
                           env a.IR.binders cvs
                       in
                       lam_wrap cvs
                         (sunk_wrap_term cx sp
                            (sink_match_nd cx arms a.IR.arm_body)
                            (arm_term env' a k))))
        | IR.TOption { some_tag = _stag; none_tag = _ntag; elem = _; _ } ->
            let arm_of tag =
              List.find_opt (fun (a : IR.match_arm) -> a.IR.arm_tag = tag) arms
            in
            (* SOP options are built at indices 0 (some) / 1 (none);
               match arms by their spec tags below. *)
            let some_arm =
              match arm_of _stag with
              | Some a -> Some a
              | None -> List.nth_opt arms 0
            in
            let none_arm =
              match arm_of _ntag with
              | Some a -> Some a
              | None -> List.nth_opt arms 1
            in
            let some_branch =
              match some_arm with
              | None -> cerr cx sp "cir: match failure"
              | Some a ->
                  let cv =
                    match a.IR.binders with
                    | [ (bn, _) ] -> user_var cx sp bn
                    | _ -> fail_l sp "CIR-E-LOWER" "option Some binder drift"
                  in
                  let bt =
                    match a.IR.binders with
                    | [ (_, bt) ] -> bt
                    | _ -> IR.TOpaqueData
                  in
                  let bn2 =
                    match a.IR.binders with
                    | [ (bn, _) ] -> bn
                    | _ -> ""
                  in
                  let env' = (bn2, (bt, binder_rep_of bt, cv, [])) :: env in
                  lam_wrap [ cv ]
                    (sunk_wrap_term cx sp
                       (sink_match_nd cx arms a.IR.arm_body)
                       (arm_term env' a k))
            in
            let none_branch =
              match none_arm with
              | None -> cerr cx sp "cir: match failure"
              | Some a ->
                  sunk_wrap_term cx sp
                    (sink_match_nd cx arms a.IR.arm_body)
                    (arm_term env a k)
            in
            B.case_ sp (B.var sp sv) [ some_branch; none_branch ]
        | _ -> fail_l sp "CIR-E-LOWER" "match drift after validate")
      else
        with_constr_parts cx sp (B.var sp sv) (fun tagv fields ->
          match st with
          | IR.TVariant ({ arms = varms; _ } as _v) ->
              let specs =
                List.map
                  (fun (a : IR.match_arm) ->
                    let fcount =
                      match
                        List.find_opt
                          (fun (spec : IR.variant_arm) ->
                            spec.arm_tag = a.IR.arm_tag)
                          varms
                      with
                      | Some spec -> List.length spec.IR.arm_fields
                      | None ->
                          fail_l sp "CIR-E-LOWER" "match tag drift"
                    in
                    (a.IR.arm_tag, fcount, a))
                  arms
              in
              let arm_branch (wtag, fcount, arm) =
                ignore wtag;
                take_fields cx sp fields fcount false (fun taken ->
                    bind_decoded_fields cx sp taken
                      (List.map (fun (n, t) -> (n, t)) arm.IR.binders)
                      arm.IR.binders env (fun env' ->
                        sunk_wrap_term cx sp
                          (sink_match_nd cx arms arm.IR.arm_body)
                          (arm_term env' arm k)))
              in
              let max_tag =
                List.fold_left (fun m (t, _, _) -> max m t) 0 specs
              in
              if
                not cx.debug_labels
                && List.for_all (fun (t, _, _) -> t >= 0) specs
                && max_tag < 32
              then
                (* Pillar 1E: one PV11 [Case] over the tag integer;
                   gap tags fail closed, out-of-range tags trap. *)
                B.case_ sp (B.var sp tagv)
                  (List.init (max_tag + 1) (fun i ->
                       match List.find_opt (fun (t, _, _) -> t = i) specs with
                       | None -> cerr cx sp "cir: match failure"
                       | Some spec_i -> arm_branch spec_i))
              else
                let rec go_specs = function
                  | [] -> cerr cx sp "cir: match failure"
                  | (wtag, fcount, arm) :: rest ->
                      bind_prim cx sp C.PEq
                        [ B.var sp tagv; B.int sp wtag ]
                        (fresh cx "ism") (fun is_m ->
                          B.if_ sp (B.var sp is_m)
                            (arm_branch (wtag, fcount, arm))
                            (go_specs rest))
                in
                go_specs specs
          | IR.TOption { some_tag = stag; none_tag = ntag; elem = ety; _ } ->
              let arm_some =
                match
                  List.find_opt
                    (fun (a : IR.match_arm) -> a.IR.arm_tag = stag)
                    arms
                with
                | Some a -> a
                | None -> fail_l sp "CIR-E-LOWER" "option Some arm drift"
              in
              let arm_none =
                match
                  List.find_opt
                    (fun (a : IR.match_arm) -> a.IR.arm_tag = ntag)
                    arms
                with
                | Some a -> a
                | None -> fail_l sp "CIR-E-LOWER" "option None arm drift"
              in
              bind_prim cx sp C.PEq
                [ B.var sp tagv; B.int sp stag ]
                (fresh cx "issome") (fun is_some ->
                  B.if_ sp (B.var sp is_some)
                    (take_fields cx sp fields 1 false (fun taken ->
                         let some_binder =
                           match arm_some.IR.binders with
                           | [ b ] -> b
                           | _ ->
                               fail_l sp "CIR-E-LOWER"
                                 "option Some binder drift"
                         in
                         bind_decoded_fields cx sp taken
                           [ ("some_elem", ety) ]
                           [ some_binder ] env (fun env' ->
                             sunk_wrap_term cx sp
                               (sink_match_nd cx arms arm_some.IR.arm_body)
                               (arm_term env' arm_some k))))
                    (bind_prim cx sp C.PEq
                       [ B.var sp tagv; B.int sp ntag ]
                       (fresh cx "isnone") (fun is_none ->
                         B.if_ sp (B.var sp is_none)
                           (take_fields cx sp fields 0 true (fun _ ->
                                sunk_wrap_term cx sp
                                  (sink_match_nd cx arms arm_none.IR.arm_body)
                                  (arm_term env arm_none k)))
                           (cerr cx sp "cir: bad option tag"))))
          | _ -> fail_l sp "CIR-E-LOWER" "match drift after validate"))))


(* ------------------------------------------------------------------ *)
(* Expression lowering: single-pass tail-recursive folds.              *)
(* ------------------------------------------------------------------ *)

(** How a collection's list cells become the element variable. *)
type elem_shape =
  | Cell  (** the raw [Data] cell is the element *)
  | Bytes_cell  (** [TxSignatories]: [unBData] *)
  | Pair_cell  (** map pair → [List [key; value]] [Data] tuple *)
  | Decoded of IR.ty  (** [UserList (TList t)]: fail-closed [decode_as t] *)

let elem_shape cx env coll =
  match coll with
  | IR.TxSignatories -> Bytes_cell
  | IR.TxWithdrawals | IR.TxVotes | IR.TxRedeemers | IR.TxDatums ->
      Pair_cell
  | IR.UserList e -> (
      match tyof cx env e with
      | IR.TMap _ -> Pair_cell
      | IR.TList IR.TOpaqueData | IR.TOpaqueData -> Cell
      | IR.TList t -> Decoded t
      | _ -> fail_l (IR.span_of_expr e) "CIR-E-LOWER" "UserList element drift")
  | _ -> Cell

(** Materialize a collection to a [List Data] (or pair-list) variable, then
    continue. [next] receives the bound list variable name. *)
let with_fold_list (lower : lower_fn) (ltv : ltv_fn) cx env sp coll next =
  ignore lower;
  let unmap mapv =
    expect_kind cx sp (B.var sp mapv) 1 "cir: expected map field" (fun () ->
        bind_prim cx sp C.PUnMapData [ B.var sp mapv ] (fresh cx "pairs")
          (fun pairs -> next pairs))
  in
  match coll with
  | IR.TxInputs -> next "cir_inputs"
  | IR.TxRefInputs -> next "cir_refinputs"
  | IR.TxOutputs -> next "cir_outputs"
  | IR.TxSignatories -> next "cir_signatories"
  | IR.TxCerts -> next "cir_certs"
  | IR.TxProposals -> next "cir_proposals"
  | IR.TxMintFlattened -> next "cir_mint_flat"
  | IR.TxWithdrawals -> unmap "cir_tx_6"
  | IR.TxVotes -> unmap "cir_tx_12"
  | IR.TxRedeemers -> unmap "cir_tx_9"
  | IR.TxDatums -> unmap "cir_tx_10"
  | IR.UserList e ->
      let is_map = (match tyof cx env e with IR.TMap _ -> true | _ -> false) in
      ltv cx env e (fun dv ->
          if is_map then unmap dv
          else
            expect_kind cx sp (B.var sp dv) 2 "cir: UserList is not a list"
              (fun () ->
                bind_prim cx sp C.PUnListData [ B.var sp dv ]
                  (fresh cx "xs") (fun xs -> next xs)))

(** Bind the loop head cell [hdv] as the element variable [evv]. *)
let bind_fold_elem cx sp shape hdv evv next =
  match shape with
  | Cell -> B.let_ sp evv (B.var sp hdv) (next ())
  | Bytes_cell ->
      bind_prim cx sp C.PUnBData [ B.var sp hdv ] evv (fun _ -> next ())
  | Pair_cell ->
      bind_prim cx sp C.PFstPair [ B.var sp hdv ] (fresh cx "pk") (fun pk ->
          bind_prim cx sp C.PSndPair [ B.var sp hdv ] (fresh cx "pv")
            (fun pv ->
              let kl = fresh cx "kl" in
              let l = fresh cx "l" in
              B.letcont sp kl [ l ]
                (bind_prim cx sp C.PListData [ B.var sp l ] evv (fun _ ->
                     next ()))
                (list_of_terms cx sp [ B.var sp pk; B.var sp pv ] kl)))
  | Decoded t ->
      let kd = fresh cx "kd" in
      let dv = fresh cx "dv" in
      B.letcont sp kd [ dv ]
        (B.let_ sp evv (B.var sp dv) (next ()))
        (decode_as cx sp t hdv kd)

let fold_elem_ty cx env coll =
  match coll with
  | IR.UserList e -> (
      match tyof cx env e with
      | IR.TList t -> t
      | IR.TMap { key; value } -> IR.TTuple [ key; value ]
      | IR.TOpaqueData -> IR.TOpaqueData
      | _ -> fail_l (IR.span_of_expr e) "CIR-E-LOWER" "UserList element drift")
  | c -> IR.collection_elem_ty c

(* The strict outer walk has already opened every token map. Test the
   policy once per nonempty map, then visit its rows only on a hit.
   Recursing on the tail before applying the step preserves the reverse
   order of the flattened list, including duplicate keys. *)
let mint_group_step cx sp policy token qty acc guard body =
  let entries = fresh cx "entries" and seed = fresh cx "seed" in
  let self = fresh cx "self" and xs = fresh cx "tokens" in
  let hd = fresh cx "pair" and tl = fresh cx "rest" in
  let var = B.var sp in
  let app f arg = C.TApp (f, [var arg]) in
  let walk =
    let module Opt = Cabol_cps.Optimize in
    let free = Opt.free_vars_cps body in
    let next = B.let_ sp acc (app (var self) tl) body in
    let step =
      if Opt.SSet.mem token free || Opt.SSet.mem qty free then
        B.case_ sp (var hd) [lam_wrap [token; qty] next]
      else next
    in
    B.case_ sp (var xs) [lam_wrap [hd; tl] step; var seed]
  in
  let run = app (fix_app self [xs] walk) entries in
  let action = match guard with
    | None -> run
    | Some test ->
        test (fun ok -> B.if_ sp (var ok) run (var seed))
  in
  lam_wrap [policy; entries; seed] action

(* Step 2c [--unchecked]-only signatory fast path. The target is a
   raw [ByteString]: no [BData] wrap, no [equalsData], no [chooseData]
   guard. Each cell is [unBData]-ed and compared with
   [equalsByteString]; the first hit returns [true] at once, so a
   malformed tail cell after a hit is never observed. Checked mode
   never reaches here (see [cx.unchecked_signers]) and keeps the
   strict [unBData] fold. An already-decoded [BData] target cell is
   unwrapped once up front; a native target is used directly. *)
let signer_fold_unchecked (ltv : ltv_fn) cx env sp target k =
  let xs = "cir_signatories" in
  let var = B.var sp in
  let self = fresh cx "self" and rest = fresh cx "sigs" in
  let hd = fresh cx "signer" and tl = fresh cx "tl" in
  let loop_with k target_bs =
    let step =
      bind_prim cx sp C.PUnBData [var hd] (fresh cx "hdbs") (fun hdbs ->
        bind_prim cx sp C.PEqualsByteString [var hdbs; target_bs]
          (fresh cx "eq")
          (fun eq ->
            B.if_ sp (var eq)
              (B.cont_app sp k [B.bool sp true])
              (C.TApp (C.TVar self, [var tl]))))
    in
    let walk = B.case_ sp (var rest)
        [lam_wrap [hd;tl] step; B.cont_app sp k [B.bool sp false]] in
    let loop = fresh cx "loop" in
    B.let_ sp loop (fix_app self [rest] walk)
      (C.TApp (C.TVar loop,[var xs]))
  in
  (* Data-represented target: compare whole cells with [equalsData]
     instead of unwrapping both sides to bytes. Saves the target
     [unBData] binding and one unwrap per cell in unchecked builds. *)
  let loop_with_data k target_data =
    let step =
      bind_prim cx sp C.PEqualsData [var hd; target_data]
        (fresh cx "eq")
        (fun eq ->
          B.if_ sp (var eq)
            (B.cont_app sp k [B.bool sp true])
            (C.TApp (C.TVar self, [var tl])))
    in
    let walk = B.case_ sp (var rest)
        [lam_wrap [hd;tl] step; B.cont_app sp k [B.bool sp false]] in
    let loop = fresh cx "loop" in
    B.let_ sp loop (fix_app self [rest] walk)
      (C.TApp (C.TVar loop,[var xs]))
  in
  let force_native k =
    ltv cx env target (fun key ->
      match rep_of_expr cx env target with
      | Rep_data -> loop_with_data k (var key)
      | _ -> loop_with k (var key))
  in
  (* A partial key must stay after the first cell exists and must
     never be demanded for the empty list. *)
  let peek_then_force k =
    join cx sp k (fun jk ->
      B.case_ sp (var xs)
        [lam_wrap [fresh cx "head"; fresh cx "tail"] (force_native jk);
         B.cont_app sp jk [B.bool sp false]])
  in
  match target with
  | IR.EBytes _ -> force_native k
  | IR.EProject (IR.EVar (x,_), i, _) -> (
      match List.assoc_opt x env with
      | Some (_, Rep_data, _, _) -> (
          match split_field env x i with
          | Some cell -> loop_with_data k (var cell)
          | None -> peek_then_force k)
      | _ -> peek_then_force k)
  | IR.EVar (x,_) -> (
      match List.assoc_opt x env with
      | Some (_, Rep_data, cv, _) -> loop_with_data k (var cv)
      | _ -> force_native k)
  | _ -> peek_then_force k

let lower_fold (lower : lower_fn) (ltv : ltv_fn) cx env sp
    (s : IR.fold_spec) k =
  let guard, s =
    if cx.mint_groups && s.IR.fold_coll = IR.TxMintFlattened then
      match Cardano_ir_scans.mint_policy ~mentions:expr_mentions_var s with
      | Some (guard, step) -> Some guard, step
      | None -> None, s
    else None, s
  in
  let elem_ty = fold_elem_ty cx env s.IR.fold_coll in
  let shape = elem_shape cx env s.IR.fold_coll in
  with_fold_list lower ltv cx env sp s.IR.fold_coll (fun xs_list ->
      let self = fresh cx "self" in
      let xsv = fresh cx "lxs" in
      let accv = fresh cx "lacc" in
      let iv = fresh cx "li" in
      let evv = fresh cx "elem" in
      let init_rep0 = rep_of_expr cx env s.IR.fold_acc_init in
      let elem_rep0 = fold_elem_rep cx env s.IR.fold_coll in
      let env'_init =
        (s.IR.fold_acc, (s.IR.fold_acc_ty, init_rep0, accv, []))
        :: (s.IR.fold_elem, (elem_ty, elem_rep0, evv, []))
        :: (s.IR.fold_index, (IR.TInt, Rep_native, iv, []))
        :: env
      in
      let body_rep0 = rep_of_expr cx env'_init s.IR.fold_body in
      let acc_rep = unify_rep init_rep0 body_rep0 in
      (* Pillar 1D: coerce SOP init/body results when the unified
         accumulator rep is [Rep_data]. *)
      let coerce_init a0 k =
        if init_rep0 = Rep_sop && acc_rep = Rep_data then
          let kd = fresh cx "kacc0" in
          let dv = fresh cx "acc0d" in
          B.letcont sp kd [ dv ]
            (k dv)
            (encode_as_rep cx sp s.IR.fold_acc_ty Rep_sop a0 kd)
        else k a0
      in
      let coerce_body envp kk =
        if body_rep0 = Rep_sop && acc_rep = Rep_data then
          let kd = fresh cx "kaccb" in
          let vv = fresh cx "accbv" in
          B.letcont sp kd [ vv ]
            (encode_as_rep cx sp s.IR.fold_acc_ty Rep_sop vv kk)
            (lower cx envp s.IR.fold_body kd)
        else lower cx envp s.IR.fold_body kk
      in
      let env' =
        (s.IR.fold_acc, (s.IR.fold_acc_ty, acc_rep, accv, []))
        :: (s.IR.fold_elem, (elem_ty, elem_rep0, evv, []))
        :: (s.IR.fold_index, (IR.TInt, Rep_native, iv, []))
        :: env
      in
      if cx.mint_fold && s.IR.fold_coll = IR.TxMintFlattened then begin
        let policy = fresh cx "policy" and token = fresh cx "token"
        and qty = fresh cx "quantity" in
        let cells = [policy; token; qty] in
        let envp =
          (s.IR.fold_acc, (s.IR.fold_acc_ty, acc_rep, accv, []))
          :: (s.IR.fold_elem, (elem_ty, elem_rep0, evv, cells))
          :: (s.IR.fold_index, (IR.TInt, Rep_native, iv, []))
          :: env
        in
        let indexed = fold_uses_index s in
        let ret = fresh cx "stepret" in
        let result = fresh cx "stepped" in
        let step_body =
          (* A filtered-out entry still advances the index. *)
          let advance =
            if not indexed then B.var sp result else
            bind_prim cx sp C.PAdd [B.var sp iv; B.int sp 1] (fresh cx "i2")
              (fun i -> B.constr sp 0 [B.var sp result; B.var sp i])
          in
          B.letcont sp ret [result] advance
            (match s.IR.fold_pred with
             | None -> coerce_body envp ret
             | Some p ->
                 ltv cx envp p (fun passes ->
                   B.if_ sp (B.var sp passes) (coerce_body envp ret)
                     (B.cont_app sp ret [ B.var sp accv ])))
        in
        (* An opaque use (including a nonstandard schema) still sees
           the original Data triple. A projection-only use needs none. *)
        let step_body =
          let module Opt = Cabol_cps.Optimize in
          if Opt.SSet.mem evv (Opt.free_vars_cps step_body) then
            let kr = fresh cx "entry" in
            B.letcont sp kr [evv] step_body
              (constr_data cx sp 0 (List.map (B.var sp) cells) kr)
          else step_body
        in
        (* Unchecked fused walk, skipping the shared [cir_mint_flat]
           walker and its per-policy step application: a guarded
           fold looks its policy up directly (shared through
           [cir_mint_by_policy] when two or more guarded folds read
           the mint map) and walks only that policy's tokens, an
           unguarded fold walks the policy list with the token walk
           inlined. Foreign inner maps are never opened; on
           well-formed maps (unique policy keys, as the ledger
           constructs) these are exactly the grouped fold's entries.
           Right-fold order is preserved (tail accumulator first).
           The guard expr in the unguarded path is evaluated with
           the element cells shadowed by the outer binders, as in
           [mint_group_step]. *)
        let fused =
          cx.mint_groups && cx.elide_ledger_arity && not cx.debug_labels
          && not indexed
        in
        let step =
          if fused then step_body
          else if cx.mint_groups then
            mint_group_step cx sp policy token qty accv
              (Option.map (fun p -> ltv cx envp p) guard) step_body
          else if not indexed then lam_wrap (cells @ [accv]) step_body else
          let state = fresh cx "state" in
          lam_wrap (cells @ [state])
            (B.case_ sp (B.var sp state) [lam_wrap [accv; iv] step_body])
        in
        ltv cx env s.IR.fold_acc_init (fun a0 ->
          coerce_init a0 (fun init ->
            if fused then begin
              let var = B.var sp in
              let app1 f arg = C.TApp (f, [var arg]) in
              let env_guard =
                (s.IR.fold_elem, (elem_ty, Rep_data, policy, cells)) :: envp
              in
              (* Token walk over one policy's inner map. [ret] receives
                 the folded accumulator variable. Right-fold: each
                 step sees the tail accumulator, [seedv] at the nil. *)
              let inner_walk seedv entries ret =
                let self_in = fresh cx "self" in
                let toks = fresh cx "tokens" in
                let hd = fresh cx "pair" and rtl = fresh cx "rest" in
                let module Opt = Cabol_cps.Optimize in
                let free = Opt.free_vars_cps step_body in
                let next =
                  B.let_ sp accv (app1 (var self_in) rtl) step_body in
                let step_tok =
                  if Opt.SSet.mem token free || Opt.SSet.mem qty free then
                    B.case_ sp (var hd) [lam_wrap [token; qty] next]
                  else next
                in
                let walk_in =
                  B.case_ sp (var toks)
                    [lam_wrap [hd; rtl] step_tok; var seedv] in
                let v = fresh cx "folded" in
                B.let_ sp v
                  (app1 (fix_app self_in [toks] walk_in) entries)
                  (ret v)
              in
              let with_entries val_ body =
                bind_prim cx sp C.PUnMapData [var val_]
                  (fresh cx "entries") (fun entries -> body entries)
              in
              (* Guarded folds look the policy up directly: on a
                 well-formed mint map (unique policy keys, as the
                 ledger constructs) the first and only match carries
                 exactly the grouped fold's entries, and a miss is
                 the empty fold. Foreign inner maps are never opened
                 and the search stops at the hit. *)
              let guard_target =
                match guard with
                | None -> None
                | Some g ->
                    let rec strip acc = function
                      | IR.ELet (x, _, rhs, b, _) -> strip ((x, rhs) :: acc) b
                      | e -> (acc, e)
                    in
                    let binds, core = strip [] g in
                    let rec rhs_of x =
                      match List.assoc_opt x binds with
                      | Some (IR.EVar (y, _)) -> rhs_of y
                      | Some rhs -> Some rhs
                      | None -> None
                    in
                    let key_side = function
                      | IR.EProject (_, 0, _) -> true
                      | IR.EVar (x, _) ->
                          x = s.IR.fold_elem
                          || (match rhs_of x with
                              | Some (IR.EProject (_, 0, _)) -> true
                              | _ -> false)
                      | _ -> false
                    in
                    (match core with
                     | IR.EBinop (IR.Eq, a, b, _) when key_side a -> Some b
                     | IR.EBinop (IR.Eq, a, b, _) when key_side b -> Some a
                     | _ -> None)
              in
              match guard_target with
              | Some target ->
                  let absent () = B.cont_app sp k [var init] in
                  let found val_ =
                    with_entries val_ (fun entries ->
                        inner_walk init entries
                          (fun v -> B.cont_app sp k [var v]))
                  in
                  (* The step body may name the policy cell (element
                     triple reconstruction); bind it to the matched
                     target cell, equal to the entry key on a hit. *)
                  let from_cell cell =
                    if cx.mint_lookup_cache then
                      let entriesv = fresh cx "entries" in
                      B.let_ sp policy (var cell)
                        (B.let_ sp entriesv
                           (app1 (var "cir_mint_by_policy") cell)
                           (inner_walk init entriesv
                              (fun v -> B.cont_app sp k [var v])))
                    else
                      B.let_ sp policy (var cell)
                        (lookup_data_key cx sp "cir_mint_pairs" cell
                           found absent)
                  in
                  (match bytes_data_cell cx env_guard target with
                   | Some cell -> from_cell cell
                   | None ->
                       ltv cx env target (fun tv ->
                           bind_prim cx sp C.PBData [var tv]
                             (fresh cx "pold") (fun kd ->
                               if cx.mint_lookup_cache then
                                 let entriesv = fresh cx "entries" in
                                 B.let_ sp policy (var kd)
                                   (B.let_ sp entriesv
                                      (app1 (var "cir_mint_by_policy") kd)
                                      (inner_walk init entriesv
                                         (fun v ->
                                            B.cont_app sp k [var v])))
                               else
                                 B.let_ sp policy (var kd)
                                   (lookup_bytes_key cx sp "cir_mint_pairs"
                                      (var tv) found absent))))
              | None ->
                  (* Unguarded (or unextractable guard): fused outer
                     walk, evaluating the guard per policy as the
                     grouped step did. *)
                  let self_out = fresh cx "self" in
                  let xs = fresh cx "policies" in
                  let hd = fresh cx "hd" and tl = fresh cx "tl" in
                  let val_ = fresh cx "value" in
                  let seedv = fresh cx "seed" in
                  let hit_t =
                    B.let_ sp seedv (app1 (var self_out) tl)
                      (with_entries val_ (fun entries ->
                           inner_walk seedv entries (fun v -> var v)))
                  in
                  let body =
                    match guard with
                    | None -> hit_t
                    | Some g ->
                        ltv cx env_guard g (fun ok ->
                            B.if_ sp (var ok) hit_t
                              (app1 (var self_out) tl))
                  in
                  let walk_out =
                    B.case_ sp (var xs)
                      [ lam_wrap [hd; tl]
                          (B.case_ sp (var hd) [lam_wrap [policy; val_] body]);
                        var init ] in
                  let loop = fresh cx "outer" in
                  let v = fresh cx "folded" in
                  B.let_ sp loop (fix_app self_out [xs] walk_out)
                    (B.let_ sp v (app1 (var loop) "cir_mint_pairs")
                       (B.cont_app sp k [var v]))
            end else begin
            let v = fresh cx "folded" in
            let seed = if indexed then B.constr sp 0 [B.var sp init; B.int sp 0]
              else B.var sp init in
            B.let_ sp v (C.TApp (C.TVar xs_list, [step; seed]))
              (if not indexed then B.cont_app sp k [B.var sp v] else
               let a = fresh cx "result" in
               B.case_ sp (B.var sp v)
                 [lam_wrap [a; fresh cx "end_index"] (B.cont_app sp k [B.var sp a])])
            end))
      end else
      (* Elide the loop index when pred/body never read it. *)
      let use_index = fold_uses_index s in
      let rec_step tl_term acc_term =
        if use_index then
          bind_prim cx sp C.PAdd [ B.var sp iv; B.int sp 1 ] (fresh cx "i2")
            (fun i2 ->
              C.TApp
                ( C.TVar self,
                  [ B.var sp tl_term; acc_term; B.var sp i2 ] ))
        else
          C.TApp (C.TVar self, [ B.var sp tl_term; acc_term ])
      in
      (* Pillar 1C split cache: split a projected fold element once
         per iteration (TxOut / TxInInfo / record / tuple). *)
      let projects_elem =
        (* Residual B8: when [fold_acc = fold_elem] the accumulator
           shadows the element (see [env'] above), so projecting the
           name reads the accumulator; never prepend elem splits. *)
        s.IR.fold_acc <> s.IR.fold_elem
        && (expr_projects_on s.IR.fold_elem s.IR.fold_body
            || (match s.IR.fold_pred with
                | Some p -> expr_projects_on s.IR.fold_elem p
                | None -> false))
      in
      let add_elem_fields env_acc fvs _ftys =
        (* B8: shadow the fold-elem entry with one carrying [fvs] as
           its splits, on this binder's own env entry. *)
        (s.IR.fold_elem, (elem_ty, elem_rep0, evv, fvs)) :: env_acc
      in
      let with_elem_split builder =
        if not projects_elem then builder env'
        else
          match (s.IR.fold_coll, elem_ty) with
          | IR.TxOutputs, _ ->
              split_constr cx sp (B.var sp evv) 0 "cir: bad TxOut"
                (fun fields_var ->
                  take_fields cx sp fields_var 4 true (fun fvs ->
                      builder
                        (add_elem_fields env' fvs
                           [ IR.TOpaqueData; IR.TOpaqueData; IR.TOpaqueData;
                             IR.TOpaqueData ])))
          | IR.TxInputs, _ | IR.TxRefInputs, _ ->
              split_constr cx sp (B.var sp evv) 0 "cir: bad TxInInfo"
                (fun fields_var ->
                  take_fields cx sp fields_var 2 true (fun fvs ->
                      builder
                        (add_elem_fields env' fvs
                           [ IR.TOpaqueData; IR.TOpaqueData ])))
          | _, IR.TRecord { constr_tag = ctag; fields = rfields; arity; _ } ->
              record_fields cx sp (B.var sp evv) ctag
                "cir: bad record split" (fun fields_var ->
                  take_fields cx sp fields_var (List.length rfields)
                    ((arity = IR.Exact_arity) && not cx.elide_user_arity)
                    (fun fvs ->
                      builder
                        (add_elem_fields env' fvs (List.map snd rfields))))
          | _, IR.TTuple ts ->
              (match shape with
              | Decoded _ ->
                  bind_prim cx sp C.PUnListData [ B.var sp evv ]
                    (fresh cx "xs") (fun xs ->
                      take_fields cx sp xs (List.length ts)
                        (not cx.elide_user_arity) (fun fvs ->
                          builder (add_elem_fields env' fvs ts)))
              | _ -> builder env')
          | _ -> builder env'
      in
      let walk =
        (if not cx.debug_labels then
      let hdv = fresh cx "hd" in
      let tlv = fresh cx "tl" in
      B.case_ sp (B.var sp xsv)
        [ lam_wrap [ hdv; tlv ] (bind_fold_elem cx sp shape hdv evv
                         (fun () ->
                           with_elem_split (fun envp ->
                               match s.IR.fold_pred with
                               | None ->
                                   let kacc = fresh cx "kacc" in
                                   let acc2 = fresh cx "acc2" in
                                   B.letcont sp kacc [ acc2 ]
                                     (rec_step tlv (B.var sp acc2))
                                     (coerce_body envp kacc)
                               | Some p ->
                                   let kf = fresh cx "kf" in
                                   let flt = fresh cx "flt" in
                                   B.letcont sp kf [ flt ]
                                     (B.if_ sp (B.var sp flt)
                                        (let kacc = fresh cx "kacc" in
                                         let acc2 = fresh cx "acc2" in
                                         B.letcont sp kacc [ acc2 ]
                                           (rec_step tlv (B.var sp acc2))
                                           (coerce_body envp kacc))
                                        (rec_step tlv (B.var sp accv)))
                                     (lower cx envp p kf)))); (B.cont_app sp k [ B.var sp accv ]) ]
    else
    bind_prim cx sp C.PNullList [ B.var sp xsv ] (fresh cx "isnil")
          (fun isnil ->
            B.if_ sp (B.var sp isnil)
              (B.cont_app sp k [ B.var sp accv ])
              (bind_prim cx sp C.PHeadList [ B.var sp xsv ] (fresh cx "hd")
                 (fun hdv ->
                   bind_prim cx sp C.PTailList [ B.var sp xsv ]
                     (fresh cx "tl") (fun tlv ->
                       bind_fold_elem cx sp shape hdv evv
                         (fun () ->
                           with_elem_split (fun envp ->
                               match s.IR.fold_pred with
                               | None ->
                                   let kacc = fresh cx "kacc" in
                                   let acc2 = fresh cx "acc2" in
                                   B.letcont sp kacc [ acc2 ]
                                     (rec_step tlv (B.var sp acc2))
                                     (coerce_body envp kacc)
                               | Some p ->
                                   let kf = fresh cx "kf" in
                                   let flt = fresh cx "flt" in
                                   B.letcont sp kf [ flt ]
                                     (B.if_ sp (B.var sp flt)
                                        (let kacc = fresh cx "kacc" in
                                         let acc2 = fresh cx "acc2" in
                                         B.letcont sp kacc [ acc2 ]
                                           (rec_step tlv (B.var sp acc2))
                                           (coerce_body envp kacc))
                                        (rec_step tlv (B.var sp accv)))
                                     (lower cx envp p kf))))))))
      in
      let loop_fn =
        fix_app self (if use_index then [ xsv; accv; iv ] else [ xsv; accv ]) walk
      in
      let loopv = fresh cx "loop" in
      ltv cx env s.IR.fold_acc_init (fun a0 ->
          B.let_ sp loopv loop_fn
            (coerce_init a0 (fun a0v ->
                 let app =
                   if use_index then
                     C.TApp
                       ( C.TVar loopv,
                         [
                           B.var sp xs_list;
                           B.var sp a0v;
                           B.int sp 0;
                         ] )
                   else
                     C.TApp
                       ( C.TVar loopv, [ B.var sp xs_list; B.var sp a0v ] )
                 in
                 if use_index then app else B.let_ sp iv (B.int sp 0) app))))

let lower_find_unique (lower : lower_fn) (ltv : ltv_fn) cx env sp
    (s : IR.find_spec) k =
  let elem_ty = fold_elem_ty cx env s.IR.find_coll in
  let shape = elem_shape cx env s.IR.find_coll in
  with_fold_list lower ltv cx env sp s.IR.find_coll (fun xs_list ->
      let self = fresh cx "self" in
      let xsv = fresh cx "lxs" in
      let cntv = fresh cx "cnt" in
      let fev = fresh cx "felem" in
      let fiv = fresh cx "fidx" in
      let iv = fresh cx "li" in
      let evv = fresh cx "elem" in
      let elem_rep0 = fold_elem_rep cx env s.IR.find_coll in
      let env_pred =
        (s.IR.find_elem, (elem_ty, elem_rep0, evv, []))
        :: (s.IR.find_index, (IR.TInt, Rep_native, iv, []))
        :: env
      in
      let env_body =
        (s.IR.find_elem, (elem_ty, elem_rep0, fev, []))
        :: (s.IR.find_index, (IR.TInt, Rep_native, fiv, []))
        :: env
      in
      (* The position of a successful match and the traversal counter
         are distinct. A predicate can inspect the latter even if the
         result does not retain the former. Never skip a predicate or
         stop counting after the first hit. *)
      let retain = expr_mentions_var s.IR.find_index s.IR.find_body in
      let count = retain || expr_mentions_var s.IR.find_index s.IR.find_pred in
      let state xs cnt elem found index =
        [xs; cnt; elem] @ (if retain then [found] else [])
        @ (if count then [index] else [])
      in
      let rec_step tl_term cnt_term fe_term fi_term =
        let step next =
          C.TApp (C.TVar self, state (B.var sp tl_term) cnt_term fe_term fi_term next)
        in
        if count then
          bind_prim cx sp C.PAdd [ B.var sp iv; B.int sp 1 ] (fresh cx "i2")
            (fun i2 -> step (B.var sp i2))
        else step (B.int sp 0)
      in
      let walk =
        (if not cx.debug_labels then
      let hdv = fresh cx "hd" in
      let tlv = fresh cx "tl" in
      B.case_ sp (B.var sp xsv)
        [ lam_wrap [ hdv; tlv ] (bind_fold_elem cx sp shape hdv evv
                         (fun () ->
                           let kf = fresh cx "kf" in
                           let flt = fresh cx "flt" in
                           B.letcont sp kf [ flt ]
                             (B.if_ sp (B.var sp flt)
                                (bind_prim cx sp C.PAdd
                                   [ B.var sp cntv; B.int sp 1 ]
                                   (fresh cx "cnt2") (fun cnt2 ->
                                     rec_step tlv (B.var sp cnt2)
                                       (B.var sp evv) (B.var sp iv)))
                                (rec_step tlv (B.var sp cntv)
                                   (B.var sp fev) (B.var sp fiv)))
                             (lower cx env_pred s.IR.find_pred kf))); (bind_prim cx sp C.PEq [ B.var sp cntv; B.int sp 1 ]
                 (fresh cx "one") (fun one ->
                   B.if_ sp (B.var sp one)
                     (lower cx env_body s.IR.find_body k)
                     (bind_prim cx sp C.PEq
                        [ B.var sp cntv; B.int sp 0 ]
                        (fresh cx "zero") (fun zero ->
                          B.if_ sp (B.var sp zero)
                            (cerr cx sp "cir: findUnique: no match")
                            (cerr cx sp "cir: findUnique: not unique"))))) ]
    else
    bind_prim cx sp C.PNullList [ B.var sp xsv ] (fresh cx "isnil")
          (fun isnil ->
            B.if_ sp (B.var sp isnil)
              (bind_prim cx sp C.PEq [ B.var sp cntv; B.int sp 1 ]
                 (fresh cx "one") (fun one ->
                   B.if_ sp (B.var sp one)
                     (lower cx env_body s.IR.find_body k)
                     (bind_prim cx sp C.PEq
                        [ B.var sp cntv; B.int sp 0 ]
                        (fresh cx "zero") (fun zero ->
                          B.if_ sp (B.var sp zero)
                            (cerr cx sp "cir: findUnique: no match")
                            (cerr cx sp "cir: findUnique: not unique")))))
              (bind_prim cx sp C.PHeadList [ B.var sp xsv ] (fresh cx "hd")
                 (fun hdv ->
                   bind_prim cx sp C.PTailList [ B.var sp xsv ]
                     (fresh cx "tl") (fun tlv ->
                       bind_fold_elem cx sp shape hdv evv
                         (fun () ->
                           let kf = fresh cx "kf" in
                           let flt = fresh cx "flt" in
                           B.letcont sp kf [ flt ]
                             (B.if_ sp (B.var sp flt)
                                (bind_prim cx sp C.PAdd
                                   [ B.var sp cntv; B.int sp 1 ]
                                   (fresh cx "cnt2") (fun cnt2 ->
                                     rec_step tlv (B.var sp cnt2)
                                       (B.var sp evv) (B.var sp iv)))
                                (rec_step tlv (B.var sp cntv)
                                   (B.var sp fev) (B.var sp fiv)))
                             (lower cx env_pred s.IR.find_pred kf)))))))
      in
      let loop_fn = fix_app self (state xsv cntv fev fiv iv) walk in
      let loopv = fresh cx "loop" in
      let kd0 = fresh cx "kd0" in
      let d0 = fresh cx "d0" in
      B.letcont sp kd0 [ d0 ]
        (B.let_ sp loopv loop_fn
           (C.TApp
              ( C.TVar loopv,
                state (B.var sp xs_list) (B.int sp 0) (B.var sp d0)
                  (B.int sp 0) (B.int sp 0) )))
        (constr_data cx sp 0 [] kd0))

(* ------------------------------------------------------------------ *)
(* Expression lowering: time fences and ledger projections.            *)
(* ------------------------------------------------------------------ *)

(** Quantity of [(policy, token)] in a Value Map Data; missing = 0.
    [pol_d]/[tok_d] are native byte strings; the quantity (an integer var or
    the constant 0) goes to join [jk], used on all three paths. *)
let with_asset_qty cx sp value_var pol_d tok_d jk =
  expect_kind cx sp (B.var sp value_var) 1 "cir: bad Value"
    (fun () ->
      bind_prim cx sp C.PUnMapData [ B.var sp value_var ] (fresh cx "ps")
        (fun ps ->
          let ops = rt_ops cx sp in
          V3_cps_rt.asset_qty ops
            ~lookup:(fun pairs key _found_var on_found on_absent ->
              lookup_bytes_key cx sp pairs key on_found on_absent)
            ~outer_pairs:ps ~policy:pol_d ~name:tok_d
            ~bind_inner:(fun inner k ->
              expect_kind cx sp (B.var sp inner) 1 "cir: bad Value inner"
                (fun () ->
                  bind_prim cx sp C.PUnMapData [ B.var sp inner ]
                    (fresh cx "qs") k))
            ~inner_lookup:(fun pairs ->
              V3_cps_rt.asset_qty_inner ops
                ~lookup:(fun p key _fv on_found on_absent ->
                  lookup_bytes_key cx sp p key on_found on_absent)
                ~pairs ~name:tok_d
                ~found_var:(fun () -> fresh cx "vl")
                ~amount:(fun () -> fresh cx "q")
                ~yield:(fun q -> B.cont_app sp jk [ B.var sp q ])
                ~yield_zero:(B.cont_app sp jk [ B.int sp 0 ]))
            ~outer_found:(fun () -> fresh cx "vl")
            ~yield_zero:(B.cont_app sp jk [ B.int sp 0 ])))

(** Native policy and token bytes never need to travel through Data. *)
let asset_qty cx sp value policy token k =
  if cx.rt_asset_qty then
    let res = fresh cx "rtqty" in
    B.let_ sp res
      (B.app sp (B.var sp "cir_rt_asset_qty")
         [ B.var sp value; policy; token ])
      (B.cont_app sp k [ B.var sp res ])
  else join cx sp k (fun jk -> with_asset_qty cx sp value policy token jk)

(* Validate the entire value when a TxOut projection reads a quantity.
   This includes resolved transaction inputs. Mint and arbitrary map
   reads use asset_qty, preserving first-match semantics. *)
let output_qty sp value policy token k =
  B.prim sp C.PLookupCoin [policy; token; B.var sp value] k

let lovelace cx sp value k =
  let ada = B.value sp (C.VByteString Bytes.empty) in
  asset_qty cx sp value ada ada k

(** Call the shared [cir_rt_lookup_map] combinator (option-valued)
    when bound; else run [fallback]. *)
let call_rt_lookup_option cx sp pairs_var key_term k fallback =
  if cx.rt_lookup then
    let res = fresh cx "rtlk" in
    B.let_ sp res
      (B.app sp (B.var sp "cir_rt_lookup_map")
         [ B.var sp pairs_var; key_term ])
      (B.cont_app sp k [ B.var sp res ])
  else fallback ()

(** [EMapLookup]: first-match lookup in a user [TMap]. The key is encoded
    to [Data] and compared with [equalsData]; the result is the
    [TOption {some_tag = 0; none_tag = 1}] [Data] value ([Constr 0 [v]] on
    a hit, [Constr 1 []] on a miss). *)
let lower_map_lookup (lower : lower_fn) (ltv : ltv_fn) cx env sp m key k =
  ignore lower;
  let _kt, vt =
    match tyof cx env m with
    | IR.TMap { key = kt; value = vt } -> (kt, vt)
    | _ -> fail_l sp "CIR-E-LOWER" "EMapLookup needs a TMap"
  in
  ltv cx env m (fun mv ->
      ltv cx env key (fun keyv ->
          let kd = fresh cx "kd" in
          let kdv = fresh cx "kdv" in
          B.letcont sp kd [ kdv ]
            (expect_kind cx sp (B.var sp mv) 1 "cir: expected map Data"
               (fun () ->
                 bind_prim cx sp C.PUnMapData [ B.var sp mv ]
                   (fresh cx "pairs") (fun pairs ->
                     if is_prim_ty vt then
                       (* Pillar 1D: SOP option over a decoded primitive. *)
                       join cx sp k (fun jk ->
                           lookup_map cx sp pairs (B.var sp kdv)
                             (fun vl ->
                               let kd2 = fresh cx "kvl" in
                               let dv2 = fresh cx "vld" in
                               B.letcont sp kd2 [ dv2 ]
                                 (B.cont_app sp jk
                                    [ B.constr sp 0 [ B.var sp dv2 ] ])
                                 (decode_as cx sp vt vl kd2))
                             (fun () ->
                               B.cont_app sp jk [ B.constr sp 1 [] ]))
                     else
                       call_rt_lookup_option cx sp pairs (B.var sp kdv) k
                         (fun () ->
                           join cx sp k (fun jk ->
                               lookup_map cx sp pairs (B.var sp kdv)
                                 (fun vl ->
                                   constr_data cx sp 0 [ B.var sp vl ] jk)
                                 (fun () ->
                                   constr_data cx sp 1 [] jk))))))
            (encode_as_rep cx sp (tyof cx env key) (rep_of_expr cx env key) keyv kd)))

(** Plutus V3 [Address = Constr 0 [Credential; Maybe StakingCredential]] and
    [Credential = PubKey (Constr 0 [hash]) | Script (Constr 1 [hash])].
    Split [addr] down to the credential hash [Data] (credential constructor
    [cred_tag]; both shapes strict) and continue with its variable. The
    staking part is checked for presence only. *)
let with_credential_hash cx sp addr cred_tag err_msg next =
  split_constr cx sp (B.var sp addr) 0 "cir: bad Address" (fun afields ->
      take_fields cx sp afields 2 true (fun taken ->
          match taken with
          | [ cred; _stake ] ->
              split_constr cx sp (B.var sp cred) cred_tag err_msg
                (fun cfields ->
                  take_fields cx sp cfields 1 true (fun ctaken ->
                      match ctaken with
                      | [ h ] -> next h
                      | _ -> fail_l sp "CIR-E-LOWER" "credential drift"))
          | _ -> fail_l sp "CIR-E-LOWER" "address drift"))

(** [OutPaysPkh]/[OutPaysScript]: total credential test. A credential of
    the other kind is [false]; a malformed address fails closed. *)
let lower_pays cx sp addr want_term who k =
  join cx sp k (fun jk ->
      split_constr cx sp (B.var sp addr) 0 "cir: bad Address" (fun afields ->
          take_fields cx sp afields 2 true (fun at ->
              match at with
              | [ cred; _stake ] ->
                  with_constr_parts cx sp (B.var sp cred) (fun ctag cfields ->
                      bind_prim cx sp C.PEq
                        [ B.var sp ctag; want_term ]
                        (fresh cx "kindok") (fun kind_ok ->
                          B.if_ sp (B.var sp kind_ok)
                            (take_fields cx sp cfields 1 true (fun ct ->
                                 match ct with
                                 | [ h ] ->
                                     let kh = fresh cx "kh" in
                                     let hb = fresh cx "hb" in
                                     B.letcont sp kh [ hb ]
                                       (bind_prim cx sp C.PEqualsByteString
                                          [ B.var sp hb; B.var sp who ]
                                          (fresh cx "heq") (fun heq ->
                                            B.cont_app sp jk [ B.var sp heq ]))
                                       (decode_as cx sp IR.TBytes h kh)
                                 | _ ->
                                     fail_l sp "CIR-E-LOWER"
                                       "credential drift"))
                            (B.cont_app sp jk [ B.bool sp false ])))
              | _ -> fail_l sp "CIR-E-LOWER" "address drift")))

(** Core [TxOut] projection over already-split field variables
    [addr; value; datum; _refscript] (see [lower_txout_proj_var]);
    reused by [ETxInProj (InTxOut _)] and the Pillar 1C split cache. *)
let lower_txout_proj_fields (lower : lower_fn) (ltv : ltv_fn) cx env sp proj
    addr value datum k =
  ignore lower;
  match proj with
  | IR.OutPaymentPkh ->
      with_credential_hash cx sp addr 0 "cir: not a key address"
        (fun pkh -> decode_as cx sp IR.TBytes pkh k)
  | IR.OutScriptHash ->
      with_credential_hash cx sp addr 1
        "cir: not a script address" (fun h ->
          decode_as cx sp IR.THash28 h k)
  | IR.OutPaysPkh who ->
      ltv cx env who (fun wv ->
          if cx.rt_pays then
            let res = fresh cx "rtpay" in
            B.let_ sp res
              (B.app sp (B.var sp "cir_rt_pays")
                 [ B.var sp addr; B.int sp 0; B.var sp wv ])
              (B.cont_app sp k [ B.var sp res ])
          else lower_pays cx sp addr (B.int sp 0) wv k)
  | IR.OutPaysScript who ->
      ltv cx env who (fun wv ->
          if cx.rt_pays then
            let res = fresh cx "rtpay" in
            B.let_ sp res
              (B.app sp (B.var sp "cir_rt_pays")
                 [ B.var sp addr; B.int sp 1; B.var sp wv ])
              (B.cont_app sp k [ B.var sp res ])
          else lower_pays cx sp addr (B.int sp 1) wv k)
  | IR.OutAddressData -> B.cont_app sp k [ B.var sp addr ]
  | IR.OutLovelace ->
      let ada = B.value sp (C.VByteString Bytes.empty) in
      output_qty sp value ada ada k
  | IR.OutAsset { policy; token } ->
      ltv cx env policy (fun pv ->
          ltv cx env token (fun tv ->
              output_qty sp value (B.var sp pv) (B.var sp tv) k))
  | IR.OutInlineDatum ->
      split_constr cx sp (B.var sp datum) 2 "cir: no inline datum"
        (fun dfields ->
          take_fields cx sp dfields 1 true (fun taken2 ->
              match taken2 with
              | [ d ] -> B.cont_app sp k [ B.var sp d ]
              | _ -> fail_l sp "CIR-E-LOWER" "datum drift"))
  | IR.OutDatumHash ->
      split_constr cx sp (B.var sp datum) 1
        "cir: no datum hash" (fun hfields ->
          take_fields cx sp hfields 1 true (fun taken2 ->
              match taken2 with
              | [ h ] -> decode_as cx sp IR.THash32 h k
              | _ -> fail_l sp "CIR-E-LOWER" "datum hash drift"))
  | IR.OutValueData -> B.cont_app sp k [ B.var sp value ]
  | IR.OutHasInlineDatum ->
      with_constr_parts cx sp (B.var sp datum)
        (fun dtag _dfields ->
          bind_prim cx sp C.PEq
            [ B.var sp dtag; B.int sp 2 ]
            (fresh cx "isinline") (fun is_inline ->
              B.cont_app sp k [ B.var sp is_inline ]))

(** Core [TxOut] projection over an already-bound [TxOut] Data variable
    [txv] (see [lower_txout_proj]); reused by [ETxInProj (InTxOut _)]. *)
let lower_txout_proj_var (lower : lower_fn) (ltv : ltv_fn) cx env sp proj
    txv k =
  split_constr cx sp (B.var sp txv) 0 "cir: bad TxOut" (fun fields ->
      take_fields cx sp fields 4 true (fun taken ->
          match taken with
          | [ addr; value; datum; _refscript ] ->
              lower_txout_proj_fields lower ltv cx env sp proj addr value
                datum k
          | _ -> fail_l sp "CIR-E-LOWER" "TxOut shape drift"))

let lower_txout_proj (lower : lower_fn) (ltv : ltv_fn) cx env sp proj txout
    k =
  (* Pillar 1C split cache: reuse the lexical [TxOut] split of [txout]. *)
  let cached =
    match txout with
    | IR.EVar (x, _) -> (
        match
          ( split_field env x 0,
            split_field env x 1,
            split_field env x 2,
            split_field env x 3 )
        with
        | Some addr, Some value, Some datum, Some _ ->
            Some (addr, value, datum)
        | _ -> None)
    | _ -> None
  in
  match cached with
  | Some (addr, value, datum) ->
      lower_txout_proj_fields lower ltv cx env sp proj addr value datum k
  | None ->
      ltv cx env txout (fun txv ->
          lower_txout_proj_var lower ltv cx env sp proj txv k)

(** Core [TxInInfo] projection over already-split [refv; outv]. *)
let lower_txin_proj_fields (lower : lower_fn) (ltv : ltv_fn) cx env sp proj
    refv outv k =
  match proj with
  | IR.InOutRef -> B.cont_app sp k [ B.var sp refv ]
  | IR.InOutRefTxId ->
      split_constr cx sp (B.var sp refv) 0
        "cir: bad TxOutRef" (fun rfields ->
          take_fields cx sp rfields 2 true (fun rtaken ->
              match rtaken with
              | [ txid; _ ] ->
                  decode_as cx sp IR.THash32 txid k
              | _ -> fail_l sp "CIR-E-LOWER" "TxOutRef drift"))
  | IR.InOutRefIdx ->
      split_constr cx sp (B.var sp refv) 0
        "cir: bad TxOutRef" (fun rfields ->
          take_fields cx sp rfields 2 true (fun rtaken ->
              match rtaken with
              | [ _; idx ] ->
                  expect_kind cx sp (B.var sp idx) 3
                    "cir: bad TxOutRef index" (fun () ->
                      bind_prim cx sp C.PUnIData
                        [ B.var sp idx ] (fresh cx "n")
                        (fun n -> B.cont_app sp k [ B.var sp n ]))
              | _ -> fail_l sp "CIR-E-LOWER" "TxOutRef drift"))
  | IR.InOutput -> B.cont_app sp k [ B.var sp outv ]
  | IR.InTxOut q ->
      lower_txout_proj_var lower ltv cx env sp q outv k

(** [ETxInProj]: split a [TxInInfo] ([Constr 0 [outRef; resolved]]) and
    project the out-ref, its fields, the resolved output, or a [TxOut]
    convenience over the resolved output. *)
let lower_txin_proj (lower : lower_fn) (ltv : ltv_fn) cx env sp proj txin
    k =
  (* Pillar 1C split cache: reuse the lexical [TxInInfo] split. *)
  let cached =
    match txin with
    | IR.EVar (x, _) -> (
        (* Note 4: only an exact 2-field TxInInfo split may hit this
           cache; a 4-field TxOut split must fall through to the
           arity-checked split below and fail closed. *)
        match List.assoc_opt x env with
        | Some (_, _, _, [ refv; outv ]) -> Some (refv, outv)
        | _ -> None)
    | _ -> None
  in
  match cached with
  | Some (refv, outv) ->
      lower_txin_proj_fields lower ltv cx env sp proj refv outv k
  | None ->
      ltv cx env txin (fun tiv ->
          split_constr cx sp (B.var sp tiv) 0 "cir: bad TxInInfo"
            (fun ifields ->
              take_fields cx sp ifields 2 true (fun taken ->
                  match taken with
                  | [ refv; outv ] ->
                      lower_txin_proj_fields lower ltv cx env sp proj refv
                        outv k
                  | _ -> fail_l sp "CIR-E-LOWER" "TxInInfo shape drift")))

(** [EScriptInfoArg]: fail-closed purpose-payload projection. [SICert]
    ([TxCert]) and [SIProposal] ([ProposalProcedure]) read field 1;
    [SIVoter] ([Voter]) and [SIRewardCred] (staking [Credential]) read
    field 0; [SICertIndex]/[SIProposalIndex] read the integer field 0. *)
let lower_scriptinfo_arg cx sp arg k =
  let tag, arity, field, what, as_int =
    match arg with
    | IR.SICert ->
        (SC.script_info_tag SC.Certifying, 2, 1, "cir: not certifying", false)
    | IR.SIProposal ->
        (SC.script_info_tag SC.Proposing, 2, 1, "cir: not proposing", false)
    | IR.SIVoter ->
        (SC.script_info_tag SC.Voting, 1, 0, "cir: not voting", false)
    | IR.SISpendingDatum ->
        (SC.script_info_tag SC.Spending, 2, 1, "cir: not spending", false)
    | IR.SIRewardCred ->
        (SC.script_info_tag SC.Rewarding, 1, 0, "cir: not rewarding", false)
    | IR.SICertIndex ->
        (SC.script_info_tag SC.Certifying, 2, 0, "cir: not certifying", true)
    | IR.SIProposalIndex ->
        (SC.script_info_tag SC.Proposing, 2, 0, "cir: not proposing", true)
  in
  (* The fixed-purpose preamble already checked both the Spending tag
     and its exact arity. A dispatch or another purpose must still
     check the requested tag locally. Keep the raw Maybe cell intact. *)
  if arg = IR.SISpendingDatum && cx.prog.IR.purpose = Some SC.Spending then
    nth_field cx sp "cir_si_fields" 1 (fun fv -> B.cont_app sp k [B.var sp fv])
  else split_constr cx sp (B.var sp "cir_scriptinfo") tag what (fun sifields ->
      check_arity cx sp sifields arity true "cir: bad purpose payload"
        (fun () ->
          nth_field cx sp sifields field (fun fv ->
              if as_int then
                expect_kind cx sp (B.var sp fv) 3 "cir: bad purpose index"
                  (fun () ->
                    bind_prim cx sp C.PUnIData [ B.var sp fv ]
                      (fresh cx "n") (fun n ->
                        B.cont_app sp k [ B.var sp n ]))
              else B.cont_app sp k [ B.var sp fv ])))

(** [ETxFee]: the [TxInfo] fee (integer [Data] at field 3). *)
let lower_tx_fee cx sp k =
  expect_kind cx sp (B.var sp "cir_tx_3") 3 "cir: bad fee" (fun () ->
      bind_prim cx sp C.PUnIData [ B.var sp "cir_tx_3" ] (fresh cx "fee")
        (fun fee -> B.cont_app sp k [ B.var sp fee ]))

(** [ETxId]: the [TxInfo] transaction id (32-byte [Data] at field 11). *)
let lower_tx_id cx sp k = decode_as cx sp IR.THash32 "cir_tx_11" k

(** [EWithdrawOf]: lovelace withdrawn for a staking credential ([Data]),
    or 0 when the credential is absent from [TxInfo] field 6. *)
let lower_withdraw_of (lower : lower_fn) (ltv : ltv_fn) cx env sp cred k =
  ignore lower;
  ltv cx env cred (fun cv ->
      expect_kind cx sp (B.var sp "cir_tx_6") 1 "cir: bad withdrawals"
        (fun () ->
          bind_prim cx sp C.PUnMapData [ B.var sp "cir_tx_6" ]
            (fresh cx "pairs") (fun pairs ->
              join cx sp k (fun jk ->
                  lookup_map cx sp pairs (B.var sp cv)
                    (fun vl ->
                      bind_prim cx sp C.PUnIData [ B.var sp vl ]
                        (fresh cx "q") (fun q ->
                          B.cont_app sp jk [ B.var sp q ]))
                    (fun () -> B.cont_app sp jk [ B.int sp 0 ])))))

(** [ETxDatumLookup]: first-match lookup of a datum-hash key (wrapped
    to [BData]) in [TxInfo] field 10 ([datums]). The result is the
    [TOption {some_tag = 0; none_tag = 1}] [Data] value. *)
let lower_tx_datum_lookup (lower : lower_fn) (ltv : ltv_fn) cx env sp h k =
  ignore lower;
  ltv cx env h (fun hv ->
      bind_prim cx sp C.PBData [ B.var sp hv ] (fresh cx "kbd")
        (fun kbd ->
          expect_kind cx sp (B.var sp "cir_tx_10") 1 "cir: bad datums"
            (fun () ->
              bind_prim cx sp C.PUnMapData [ B.var sp "cir_tx_10" ]
                (fresh cx "pairs") (fun pairs ->
                  call_rt_lookup_option cx sp pairs (B.var sp kbd) k
                    (fun () ->
                      join cx sp k (fun jk ->
                          lookup_map cx sp pairs (B.var sp kbd)
                            (fun vl -> constr_data cx sp 0 [ B.var sp vl ] jk)
                            (fun () -> constr_data cx sp 1 [] jk)))))))

(** [ETxRedeemerLookup]: first-match lookup of a script-purpose [Data]
    value in [TxInfo] field 9 ([redeemers]), same option shape. *)
let lower_tx_redeemer_lookup (lower : lower_fn) (ltv : ltv_fn) cx env sp p k
    =
  ignore lower;
  ltv cx env p (fun pv ->
      expect_kind cx sp (B.var sp "cir_tx_9") 1 "cir: bad redeemers"
        (fun () ->
          bind_prim cx sp C.PUnMapData [ B.var sp "cir_tx_9" ]
            (fresh cx "pairs") (fun pairs ->
              call_rt_lookup_option cx sp pairs (B.var sp pv) k (fun () ->
                  join cx sp k (fun jk ->
                      lookup_map cx sp pairs (B.var sp pv)
                        (fun vl -> constr_data cx sp 0 [ B.var sp vl ] jk)
                        (fun () -> constr_data cx sp 1 [] jk))))))

(** [EMapKeys]: the keys of a [TMap] as a [TList], reverse map order
    (see the [EMapKeys] contract). *)
let lower_map_keys (lower : lower_fn) (ltv : ltv_fn) cx env sp m k =
  ignore lower;
  ltv cx env m (fun mv ->
      expect_kind cx sp (B.var sp mv) 1 "cir: EMapKeys needs a map"
        (fun () ->
          bind_prim cx sp C.PUnMapData [ B.var sp mv ] (fresh cx "pairs")
            (fun pairs ->
              walk_pairs_cons cx sp pairs (fun pk _pv next -> next pk) k)))

(** [EMapEntries]: the entries of a [TMap] as [TList (TTuple [k; v])],
    same reverse order — the same pair-list encoding [UnMapData]
    produces (the typechecker, not the bytes, distinguishes them). *)
let lower_map_entries (lower : lower_fn) (ltv : ltv_fn) cx env sp m k =
  lower_unmap_data lower ltv cx env sp m k

(** [EMintQty]: quantity minted for a [(policy, token)] pair (both
    bytes-like), or 0 when absent from [TxInfo] field 4. *)
let lower_mint_qty (_ : lower_fn) (ltv : ltv_fn) cx env sp pol tok k =
  ltv cx env pol (fun pv ->
      ltv cx env tok (fun tv ->
          asset_qty cx sp "cir_tx_4" (B.var sp pv) (B.var sp tv) k))

(* Native records have already evaluated all fields. Bind the fields once
   per record, including at a loop head where the accumulator changes on
   every iteration. Keep the whole record available to a direct EVar.
   No wire decoder or nested field check moves across a branch. *)
let with_native_fields cx sp name ty rep v projects env next =
  match ty, rep with
  | IR.TRecord { fields; _ }, Rep_sop when projects ->
      let vars = List.map (fun _ -> fresh cx "sf") fields in
      B.case_ sp (B.var sp v)
        [ lam_wrap vars (next ((name, (ty, rep, v, vars)) :: env)) ]
  | _ -> next env

(** [EForRange]: bounded index loop. The range width ([hi - lo],
    clamped at 0 for an empty range) must fit in the static
    [for_bound] (fail closed otherwise), so the loop is statically
    terminating. Lowers to ONE shared recursive step combinator applied
    once — the body is emitted once, never duplicated per iteration —
    with accurate source spans throughout. *)
let lower_for_range (lower : lower_fn) (ltv : ltv_fn) cx env sp
    (s : IR.for_range_spec) k =
  ltv cx env s.IR.for_lo (fun lov ->
      ltv cx env s.IR.for_hi (fun hiv ->
          ltv cx env s.IR.for_acc_init (fun a0 ->
              let raw = fresh cx "raw" in
              let isneg = fresh cx "isneg" in
              (* Both signs of the width reach the same loop. Emit it and
                 its continuation once, even for adjacent ranges. *)
              let okw = fresh_join cx in
              let within = fresh cx "within" in
              B.letcont sp okw [ within ]
                (bind_prim cx sp C.PLte
                   [ B.var sp within; B.int sp s.IR.for_bound ]
                   (fresh cx "fits") (fun fits ->
                     B.if_ sp (B.var sp fits)
                       (let self = fresh cx "self" in
                        let iv = fresh cx "i" in
                        let accv = fresh cx "acc" in
                        let ivv = fresh cx "idx" in
                        let accvv = fresh cx "accv" in
                        let init_rep0 =
                          rep_of_expr cx env s.IR.for_acc_init
                        in
                        let env'_init =
                          (s.IR.for_acc, (s.IR.for_acc_ty, init_rep0, accvv, []))
                          :: (s.IR.for_index, (IR.TInt, Rep_native, ivv, []))
                          :: env
                        in
                        let body_rep0 =
                          rep_of_expr cx env'_init s.IR.for_body
                        in
                        let acc_rep = unify_rep init_rep0 body_rep0 in
                        let env' =
                          (s.IR.for_acc, (s.IR.for_acc_ty, acc_rep, accvv, []))
                          :: (s.IR.for_index, (IR.TInt, Rep_native, ivv, []))
                          :: env
                        in
                        let lower_iteration env' =
                          let kacc = fresh cx "kacc" in
                          let acc2 = fresh cx "acc2" in
                          B.letcont sp kacc [ acc2 ]
                            (let step_term accv2 =
                               bind_prim cx sp C.PAdd
                                 [ B.var sp iv; B.int sp 1 ]
                                 (fresh cx "i2") (fun i2 ->
                                   C.TApp
                                     ( C.TVar self,
                                       [
                                         B.var sp i2;
                                         B.var sp accv2;
                                       ] ))
                             in
                             if body_rep0 = Rep_sop
                                && acc_rep = Rep_data
                             then
                               let kd = fresh cx "kaccb" in
                               let enc = fresh cx "accenc" in
                               B.letcont sp kd [ enc ]
                                 (step_term enc)
                                 (encode_as_rep cx sp
                                    s.IR.for_acc_ty Rep_sop
                                    acc2 kd)
                             else step_term acc2)
                            (let step = lower cx env' s.IR.for_body kacc in
                             match s.IR.for_stop with
                             | None -> step
                             | Some pred ->
                                 ltv cx env' pred (fun stop ->
                                   B.if_ sp (B.var sp stop)
                                     (B.cont_app sp k [ B.var sp accv ])
                                     step))
                        in
                        let walk =
                          bind_prim cx sp C.PLte
                            [ B.var sp hiv; B.var sp iv ]
                            (fresh cx "done") (fun done_ ->
                              B.if_ sp (B.var sp done_)
                                (B.cont_app sp k [ B.var sp accv ])
                                (B.let_ sp ivv (B.var sp iv)
                                   (B.let_ sp accvv (B.var sp accv)
                                      (with_native_fields cx sp s.IR.for_acc
                                         s.IR.for_acc_ty acc_rep accvv
                                         (expr_projects_on s.IR.for_acc s.IR.for_body)
                                         env' lower_iteration))))
                        in
                        let loop_fn = fix_app self [ iv; accv ] walk in
                        let loopv = fresh cx "loop" in
                        B.let_ sp loopv loop_fn
                          (if init_rep0 = Rep_sop && acc_rep = Rep_data then
                             let kd = fresh cx "kacc0" in
                             let dv = fresh cx "acc0d" in
                             B.letcont sp kd [ dv ]
                               (C.TApp
                                  ( C.TVar loopv,
                                    [ B.var sp lov; B.var sp dv ] ))
                               (encode_as_rep cx sp s.IR.for_acc_ty
                                  Rep_sop a0 kd)
                           else
                             C.TApp
                               ( C.TVar loopv,
                                 [ B.var sp lov; B.var sp a0 ] )))
                       (cerr cx sp "cir: for-range exceeds static bound")))
                (bind_prim cx sp C.PSub
                   [ B.var sp hiv; B.var sp lov ]
                   raw (fun _ ->
                     bind_prim cx sp C.PLt
                       [ B.var sp raw; B.int sp 0 ]
                       isneg (fun _ ->
                         B.if_ sp (B.var sp isneg)
                           (B.cont_app sp okw [ B.int sp 0 ])
                           (B.cont_app sp okw [ B.var sp raw ])))))))

(** Reverse a native pair list (tail-recursive), continuing with
    the reversed list variable. The accumulator base is the native
    pair-list nil ([PMkNilPairData]), matching [PUnMapData]'s
    element shape — unlike [with_native_rev]'s Data-list nil. *)
let rev_pair_list cx sp pairs_var kcont =
  let self = fresh cx "self" in
  let rxs = fresh cx "rxs" in
  let racc = fresh cx "racc" in
  let cons_term hdv tlv =
    bind_prim cx sp C.PMkCons
      [ B.var sp hdv; B.var sp racc ]
      (fresh cx "acc2")
      (fun acc2 -> C.TApp (C.TVar self, [ B.var sp tlv; B.var sp acc2 ]))
  in
  let walk =
    if not cx.debug_labels then
      let hdv = fresh cx "hd" in
      let tlv = fresh cx "tl" in
      B.case_ sp (B.var sp rxs)
        [ lam_wrap [ hdv; tlv ] (cons_term hdv tlv); C.TVar racc ]
    else
      bind_prim cx sp C.PNullList
        [ B.var sp rxs ]
        (fresh cx "isnil")
        (fun isnil ->
          B.if_ sp (B.var sp isnil)
            (C.TVar racc)
            (bind_prim cx sp C.PHeadList
               [ B.var sp rxs ]
               (fresh cx "hd")
               (fun hdv ->
                 bind_prim cx sp C.PTailList
                   [ B.var sp rxs ]
                   (fresh cx "tl")
                   (fun tlv -> cons_term hdv tlv))))
  in
  let loop_fn = fix_app self [ rxs; racc ] walk in
  let loopv = fresh cx "loop" in
  bind_prim cx sp C.PMkNilPairData
    [ B.unit sp ]
    (fresh cx "nil")
    (fun nil ->
      B.let_ sp loopv loop_fn
        (let rv = fresh cx "rev" in
         B.let_ sp rv
           (C.TApp (C.TVar loopv, [ B.var sp pairs_var; B.var sp nil ]))
           (kcont rv)))

(** [EMapFold]: fold directly over the entries of a [TMap] value. The
    map is expected to be map [Data]; each pair cell splits into key
    and value [Data], decoded fail-closed as the map's key/value
    types. Entries are visited in reverse ledger-map order (the
    [Cardano_ir] contract, as for [EMapKeys]): [PUnMapData] yields
    ledger order, so the pair list is reversed first — folds that
    commute are unaffected. One shared recursive combinator (no
    per-entry duplication). *)
let lower_map_fold (lower : lower_fn) (ltv : ltv_fn) cx env sp
    (s : IR.map_fold_spec) k =
  let kt, vt =
    match tyof cx env s.IR.map_fold_map with
    | IR.TMap { key = kt; value = vt } -> (kt, vt)
    | _ -> fail_l sp "CIR-E-LOWER" "EMapFold needs a TMap"
  in
  ltv cx env s.IR.map_fold_map (fun mv ->
      expect_kind cx sp (B.var sp mv) 1 "cir: EMapFold needs a map"
        (fun () ->
          bind_prim cx sp C.PUnMapData [ B.var sp mv ] (fresh cx "pairs")
            (fun pairs0 ->
              rev_pair_list cx sp pairs0 (fun pairs ->
              ltv cx env s.IR.map_fold_acc_init (fun a0 ->
                  let self = fresh cx "self" in
                  let xsv = fresh cx "lxs" in
                  let accv = fresh cx "lacc" in
                  let kvv = fresh cx "key" in
                  let vvv = fresh cx "val" in
                  let accvv = fresh cx "accv" in
                  let init_rep0 =
                    rep_of_expr cx env s.IR.map_fold_acc_init
                  in
                  let env'_init =
                    (s.IR.map_fold_acc, (s.IR.map_fold_acc_ty, init_rep0, accvv, []))
                    :: (s.IR.map_fold_key, (kt, rep_of_decoded_ty kt, kvv, []))
                    :: (s.IR.map_fold_value, (vt, rep_of_decoded_ty vt, vvv, []))
                    :: env
                  in
                  let body_rep0 =
                    rep_of_expr cx env'_init s.IR.map_fold_body
                  in
                  let acc_rep = unify_rep init_rep0 body_rep0 in
                  let env' =
                    (s.IR.map_fold_acc, (s.IR.map_fold_acc_ty, acc_rep, accvv, []))
                    :: (s.IR.map_fold_key, (kt, rep_of_decoded_ty kt, kvv, []))
                    :: (s.IR.map_fold_value, (vt, rep_of_decoded_ty vt, vvv, []))
                    :: env
                  in
                  let lower_body kacc =
                    with_native_fields cx sp s.IR.map_fold_acc s.IR.map_fold_acc_ty
                      acc_rep accvv (expr_projects_on s.IR.map_fold_acc s.IR.map_fold_body)
                      env' (fun env -> lower cx env s.IR.map_fold_body kacc)
                  in
                  let rec_step tl_term acc_term =
                    C.TApp
                      ( C.TVar self,
                        [ B.var sp tl_term; acc_term ] )
                  in
                  let walk =
                    (if not cx.debug_labels then
      let hdv = fresh cx "hd" in
      let tlv = fresh cx "tl" in
      B.case_ sp (B.var sp xsv)
        [ lam_wrap [ hdv; tlv ] (bind_prim cx sp C.PFstPair
                                     [ B.var sp hdv ]
                                     (fresh cx "ky") (fun ky ->
                                       bind_prim cx sp C.PSndPair
                                         [ B.var sp hdv ]
                                         (fresh cx "vl") (fun vl ->
                                           let kk = fresh cx "kk" in
                                           let kd = fresh cx "kd" in
                                           B.letcont sp kk [ kvv ]
                                             (B.letcont sp kd [ vvv ]
                                                (B.let_ sp accvv
                                                   (B.var sp accv)
                                                   (let kacc =
                                                      fresh cx "kacc"
                                                    in
                                                    let acc2 =
                                                      fresh cx "acc2"
                                                    in
                                                    B.letcont sp kacc
                                                      [ acc2 ]
                                                      (if body_rep0 = Rep_sop
                                                         && acc_rep = Rep_data
                                                       then
                                                         let kd2 =
                                                           fresh cx "kaccb"
                                                         in
                                                         let enc =
                                                           fresh cx "accenc"
                                                         in
                                                         B.letcont sp kd2
                                                           [ enc ]
                                                           (rec_step tlv
                                                              (B.var sp enc))
                                                           (encode_as_rep cx
                                                              sp
                                                              s.IR
                                                               .map_fold_acc_ty
                                                              Rep_sop acc2
                                                              kd2)
                                                       else
                                                         rec_step tlv
                                                           (B.var sp acc2))
                                                      (lower_body kacc)))
                                                (decode_as cx sp vt vl kd))
                                             (decode_as cx sp kt ky kk)))); (B.cont_app sp k [ B.var sp accv ]) ]
    else
    bind_prim cx sp C.PNullList [ B.var sp xsv ]
                      (fresh cx "isnil") (fun isnil ->
                        B.if_ sp (B.var sp isnil)
                          (B.cont_app sp k [ B.var sp accv ])
                          (bind_prim cx sp C.PHeadList [ B.var sp xsv ]
                             (fresh cx "hd") (fun hdv ->
                               bind_prim cx sp C.PTailList [ B.var sp xsv ]
                                 (fresh cx "tl") (fun tlv ->
                                   bind_prim cx sp C.PFstPair
                                     [ B.var sp hdv ]
                                     (fresh cx "ky") (fun ky ->
                                       bind_prim cx sp C.PSndPair
                                         [ B.var sp hdv ]
                                         (fresh cx "vl") (fun vl ->
                                           let kk = fresh cx "kk" in
                                           let kd = fresh cx "kd" in
                                           B.letcont sp kk [ kvv ]
                                             (B.letcont sp kd [ vvv ]
                                                (B.let_ sp accvv
                                                   (B.var sp accv)
                                                   (let kacc =
                                                      fresh cx "kacc"
                                                    in
                                                    let acc2 =
                                                      fresh cx "acc2"
                                                    in
                                                    B.letcont sp kacc
                                                      [ acc2 ]
                                                      (if body_rep0 = Rep_sop
                                                         && acc_rep = Rep_data
                                                       then
                                                         let kd2 =
                                                           fresh cx "kaccb"
                                                         in
                                                         let enc =
                                                           fresh cx "accenc"
                                                         in
                                                         B.letcont sp kd2
                                                           [ enc ]
                                                           (rec_step tlv
                                                              (B.var sp enc))
                                                           (encode_as_rep cx
                                                              sp
                                                              s.IR
                                                               .map_fold_acc_ty
                                                              Rep_sop acc2
                                                              kd2)
                                                       else
                                                         rec_step tlv
                                                           (B.var sp acc2))
                                                      (lower_body kacc)))
                                                (decode_as cx sp vt vl kd))
                                             (decode_as cx sp kt ky kk))))))))
                  in
                  let loop_fn = fix_app self [ xsv; accv ] walk in
                  let loopv = fresh cx "loop" in
                  B.let_ sp loopv loop_fn
                    (if init_rep0 = Rep_sop && acc_rep = Rep_data then
                       let kd0 = fresh cx "kacc0" in
                       let dv0 = fresh cx "acc0d" in
                       B.letcont sp kd0 [ dv0 ]
                         (C.TApp
                            ( C.TVar loopv,
                              [ B.var sp pairs; B.var sp dv0 ] ))
                         (encode_as_rep cx sp s.IR.map_fold_acc_ty
                            Rep_sop a0 kd0)
                     else
                       C.TApp
                         ( C.TVar loopv,
                           [ B.var sp pairs; B.var sp a0 ] )))))))

(** [EValueQty]: quantity of [(policy, token)] in an arbitrary [Value]
    map (missing = 0). Shares [with_asset_qty] with [EMintQty]. *)
let lower_value_qty (_ : lower_fn) (ltv : ltv_fn) cx env sp v pol tok k =
  ltv cx env v (fun vv ->
      ltv cx env pol (fun pv ->
          ltv cx env tok (fun tv ->
              asset_qty cx sp vv (B.var sp pv) (B.var sp tv) k)))

let lower_value_lovelace (_ : lower_fn) (ltv : ltv_fn) cx env sp v k =
  ltv cx env v (fun vv -> lovelace cx sp vv k)

(** [EListLen]: length of a [TList]/[Data] list value (single tail walk). *)
let lower_list_len (lower : lower_fn) (ltv : ltv_fn) cx env sp e k =
  ignore lower;
  (* Counting projected keys or entries never inspects their Data.
     Count the underlying pairs, including duplicates, in one pass. *)
  let source, at, kind, unwrap, message =
    match e with
    | IR.EMapKeys (m, at) when not cx.debug_labels ->
        m, at, 1, C.PUnMapData, "cir: EMapKeys needs a map"
    | IR.EMapEntries (m, at) when not cx.debug_labels ->
        m, at, 1, C.PUnMapData, "cir: expected map Data"
    | _ -> e, sp, 2, C.PUnListData, "cir: expected list Data"
  in
  ltv cx env source (fun ev ->
      expect_kind cx at (B.var at ev) kind message (fun () ->
          bind_prim cx at unwrap [ B.var at ev ] (fresh cx "xs")
            (fun xs ->
              let self = fresh cx "self" in
              let xsv = fresh cx "lxs" in
              let accv = fresh cx "n" in
              let walk =
                if not cx.debug_labels then
                  let hdv = fresh cx "hd" in
                  let tlv = fresh cx "tl" in
                  ignore hdv;
                  B.case_ sp (B.var sp xsv)
                    [
                      lam_wrap [ hdv; tlv ]
                        (bind_prim cx sp C.PAdd
                           [ B.var sp accv; B.int sp 1 ]
                           (fresh cx "n2") (fun n2 ->
                             C.TApp
                               ( C.TVar self,
                                 [ B.var sp tlv; B.var sp n2 ] )));
                      B.cont_app sp k [ B.var sp accv ];
                    ]
                else
                bind_prim cx sp C.PNullList [ B.var sp xsv ]
                  (fresh cx "isnil") (fun isnil ->
                    B.if_ sp (B.var sp isnil)
                      (B.cont_app sp k [ B.var sp accv ])
                      (bind_prim cx sp C.PTailList [ B.var sp xsv ]
                         (fresh cx "tl") (fun tlv ->
                           bind_prim cx sp C.PAdd
                             [ B.var sp accv; B.int sp 1 ]
                             (fresh cx "n2") (fun n2 ->
                               C.TApp
                                 ( C.TVar self,
                                   [ B.var sp tlv; B.var sp n2 ] )))))
              in
              let loop_fn = fix_app self [ xsv; accv ] walk in
              let loopv = fresh cx "loop" in
              B.let_ sp loopv loop_fn
                (C.TApp (C.TVar loopv, [ B.var sp xs; B.int sp 0 ])))))

(** [EListMem]: membership of [elem] (encoded to [Data]) in a
    [TList]/[Data] list value by [equalsData] (single walk). *)
let lower_list_mem (lower : lower_fn) (ltv : ltv_fn) cx env sp elem e k =
  ignore lower;
  let te = tyof cx env elem in
  ltv cx env elem (fun evv ->
      ltv cx env e (fun ev ->
          let kd = fresh cx "kd" in
          let dv = fresh cx "ed" in
          B.letcont sp kd [ dv ]
            (expect_kind cx sp (B.var sp ev) 2 "cir: expected list Data"
               (fun () ->
                 bind_prim cx sp C.PUnListData [ B.var sp ev ]
                   (fresh cx "xs") (fun xs ->
                     let self = fresh cx "self" in
                     let xsv = fresh cx "lxs" in
                     let walk =
                       (if not cx.debug_labels then
      let hdv = fresh cx "hd" in
      let tlv = fresh cx "tl" in
      B.case_ sp (B.var sp xsv)
        [ lam_wrap [ hdv; tlv ] (bind_prim cx sp C.PEqualsData
                                        [ B.var sp hdv; B.var sp dv ]
                                        (fresh cx "eq") (fun eq ->
                                          B.if_ sp (B.var sp eq)
                                            (B.cont_app sp k
                                               [ B.bool sp true ])
                                            (C.TApp
                                               ( C.TVar self,
                                                 [ B.var sp tlv ] )))); (B.cont_app sp k [ B.bool sp false ]) ]
    else
    bind_prim cx sp C.PNullList [ B.var sp xsv ]
                         (fresh cx "isnil") (fun isnil ->
                           B.if_ sp (B.var sp isnil)
                             (B.cont_app sp k [ B.bool sp false ])
                             (bind_prim cx sp C.PHeadList [ B.var sp xsv ]
                                (fresh cx "hd") (fun hdv ->
                                  bind_prim cx sp C.PTailList
                                    [ B.var sp xsv ] (fresh cx "tl")
                                    (fun tlv ->
                                      bind_prim cx sp C.PEqualsData
                                        [ B.var sp hdv; B.var sp dv ]
                                        (fresh cx "eq") (fun eq ->
                                          B.if_ sp (B.var sp eq)
                                            (B.cont_app sp k
                                               [ B.bool sp true ])
                                            (C.TApp
                                               ( C.TVar self,
                                                 [ B.var sp tlv ] ))))))))
                     in
                     let loop_fn = fix_app self [ xsv ] walk in
                     let loopv = fresh cx "loop" in
                     B.let_ sp loopv loop_fn
                       (C.TApp (C.TVar loopv, [ B.var sp xs ])))))
            (encode_as_rep cx sp te (rep_of_expr cx env elem) evv kd)))

(** Element type of a [TList t] / [Data] list expression. *)
let list_elem_ty_of cx env e sp =
  match tyof cx env e with
  | IR.TList t -> t
  | IR.TOpaqueData -> IR.TOpaqueData
  | _ -> fail_l sp "CIR-E-LOWER" "list element drift after validate"

(** [EListNil]: the empty [Data] list (a native empty cell list
    wrapped with [ListData], like every other [TList] value). *)
let lower_list_nil cx sp k =
  bind_prim cx sp C.PMkNilData [ B.unit sp ] (fresh cx "nil")
    (fun nil ->
      bind_prim cx sp C.PListData [ B.var sp nil ] (fresh cx "d")
        (fun d -> B.cont_app sp k [ B.var sp d ]))

(** [LIST-DATA] and other literal lists of already encoded cells need
    one native list construction and one wrap. Only fuse a complete,
    statically typed spine at a single source location. A dynamic tail
    still needs its list check and non-Data heads may require encoding.
    Evaluate all heads left to right, including partial expressions. *)
let literal_data_cells sp expr =
  let rec collect acc = function
    | IR.EListCons (hd, tl, loc) when sp = loc -> collect (hd :: acc) tl
    | IR.EListNil (IR.TOpaqueData, loc) when sp = loc -> Some (List.rev acc)
    | _ -> None
  in
  collect [] expr

let lower_data_cells (ltv : ltv_fn) cx env sp cells k =
  let rec go acc = function
    | hd :: tl -> ltv cx env hd (fun v -> go (B.var sp v :: acc) tl)
    | [] ->
        let kl = fresh cx "kl" and xs = fresh cx "xs" in
        B.letcont sp kl [ xs ]
          (B.prim sp C.PListData [ B.var sp xs ] k)
          (list_of_terms cx sp (List.rev acc) kl)
  in
  go [] cells

(** [EListCons]: encode the head to a [Data] cell and cons it onto the
    tail's native cell list, rewrapping as [ListData]. *)
let lower_list_cons (lower : lower_fn) (ltv : ltv_fn) cx env sp hd tl k =
  ignore lower;
  (* Encode by the head's own type/rep: a [Data]-backed tail yields
     [TOpaqueData] as its element type, which would misclassify a
     [Rep_sop] head (variant/option/record) as already-Data and bake
     the raw SOP lambda into the cell list. When the head already is
     [Data], [encode_as_rep] on its type is the identity. *)
  let elem = tyof cx env hd in
  ltv cx env hd (fun hv ->
      ltv cx env tl (fun tv ->
          let kd = fresh cx "kd" in
          let dv = fresh cx "dv" in
          B.letcont sp kd [ dv ]
            (expect_kind cx sp (B.var sp tv) 2
               "cir: EListCons needs a list"
               (fun () ->
                 bind_prim cx sp C.PUnListData [ B.var sp tv ]
                   (fresh cx "xs") (fun xs ->
                     bind_prim cx sp C.PMkCons
                       [ B.var sp dv; B.var sp xs ]
                       (fresh cx "consed") (fun consed ->
                         bind_prim cx sp C.PListData
                           [ B.var sp consed ]
                           (fresh cx "d") (fun d ->
                             B.cont_app sp k [ B.var sp d ])))))
            (encode_as_rep cx sp elem (rep_of_expr cx env hd) hv kd)))

(** Reverse a native CPS list of [Data] cells (tail-recursive),
    continuing with the reversed list variable. *)
let with_native_rev cx sp xsv kcont =
  let self = fresh cx "self" in
  let rxs = fresh cx "rxs" in
  let racc = fresh cx "racc" in
  let cons_term hdv tlv =
    bind_prim cx sp C.PMkCons [ B.var sp hdv; B.var sp racc ]
      (fresh cx "acc2") (fun acc2 ->
        C.TApp (C.TVar self, [ B.var sp tlv; B.var sp acc2 ]))
  in
  let walk =
    if not cx.debug_labels then
      let hdv = fresh cx "hd" in
      let tlv = fresh cx "tl" in
      B.case_ sp (B.var sp rxs)
        [ lam_wrap [ hdv; tlv ] (cons_term hdv tlv); C.TVar racc ]
    else
      bind_prim cx sp C.PNullList [ B.var sp rxs ] (fresh cx "isnil")
        (fun isnil ->
          B.if_ sp (B.var sp isnil) (C.TVar racc)
            (bind_prim cx sp C.PHeadList [ B.var sp rxs ] (fresh cx "hd")
               (fun hdv ->
                 bind_prim cx sp C.PTailList [ B.var sp rxs ]
                   (fresh cx "tl") (fun tlv -> cons_term hdv tlv))))
  in
  let loop_fn = fix_app self [ rxs; racc ] walk in
  let loopv = fresh cx "loop" in
  bind_prim cx sp C.PMkNilData [ B.unit sp ] (fresh cx "nil") (fun nil ->
      B.let_ sp loopv loop_fn
        (let rv = fresh cx "rev" in
         (* [let_], not [letcont]: a [TApp] in letcont-arg position
            returns as the enclosing term's value instead of jumping
            (the mint-flatten loop shape). *)
         B.let_ sp rv
           (C.TApp (C.TVar loopv, [ B.var sp xsv; B.var sp nil ]))
           (kcont rv)))

(** [EListRev]: reverse a [TList] value (tail-recursive). *)
let lower_list_rev (lower : lower_fn) (ltv : ltv_fn) cx env sp e k =
  ignore lower;
  ltv cx env e (fun ev ->
      expect_kind cx sp (B.var sp ev) 2 "cir: EListRev needs a list"
        (fun () ->
          bind_prim cx sp C.PUnListData [ B.var sp ev ] (fresh cx "xs")
            (fun xs ->
              with_native_rev cx sp xs (fun rev ->
                  bind_prim cx sp C.PListData [ B.var sp rev ]
                    (fresh cx "d") (fun d ->
                      B.cont_app sp k [ B.var sp d ])))))

(** [EListAt]: total 0-based index ([DropList] + list [Case]);
    [idx < 0] or out of range yields [None]. A primitive element type
    yields the native SOP option (mirroring [EMapLookup]); otherwise
    the raw [Data] cell is wrapped in a [ConstrData] option. *)
let lower_list_at (lower : lower_fn) (ltv : ltv_fn) cx env sp xs idx k =
  ignore lower;
  let elem = list_elem_ty_of cx env xs sp in
  let sop = is_prim_ty elem in
  ltv cx env xs (fun xv ->
      ltv cx env idx (fun iv ->
          join cx sp k (fun jk ->
              let none_term =
                if sop then B.cont_app sp jk [ B.constr sp 1 [] ]
                else constr_data cx sp 1 [] jk
              in
              bind_prim cx sp C.PLt [ B.var sp iv; B.int sp 0 ]
                (fresh cx "neg") (fun neg ->
                  B.if_ sp (B.var sp neg) none_term
                    (expect_kind cx sp (B.var sp xv) 2
                       "cir: EListAt needs a list"
                       (fun () ->
                         bind_prim cx sp C.PUnListData [ B.var sp xv ]
                           (fresh cx "xs") (fun xsv ->
                             bind_prim cx sp C.PDropList
                               [ B.var sp iv; B.var sp xsv ]
                               (fresh cx "dr") (fun drv ->
                                 let hdv = fresh cx "hd" in
                                 let tlv = fresh cx "tl" in
                                 (* List [Case] branches: [cons; nil]. *)
                                 B.case_ sp (B.var sp drv)
                                   [
                                     lam_wrap [ hdv; tlv ]
                                       (if sop then
                                          let kd = fresh cx "kd" in
                                          let dv = fresh cx "dv" in
                                          B.letcont sp kd [ dv ]
                                            (B.cont_app sp jk
                                               [
                                                 B.constr sp 0
                                                   [ B.var sp dv ];
                                               ])
                                            (decode_as cx sp elem hdv kd)
                                        else
                                          constr_data cx sp 0
                                            [ B.var sp hdv ] jk);
                                     none_term;
                                   ]))))))))

(** [EMapAt]: total 0-based index directly on the [PUnMapData] pair
    list in EXACT LEDGER MAP ORDER (never the reversed [EMapEntries]
    order — [PUnMapData] preserves ledger order; only cons-building
    walks reverse it). Out of range yields [None]. *)
let lower_map_at (lower : lower_fn) (ltv : ltv_fn) cx env sp m idx k =
  ignore lower;
  ltv cx env m (fun mv ->
      ltv cx env idx (fun iv ->
          join cx sp k (fun jk ->
              let none_term = constr_data cx sp 1 [] jk in
              bind_prim cx sp C.PLt [ B.var sp iv; B.int sp 0 ]
                (fresh cx "neg") (fun neg ->
                  B.if_ sp (B.var sp neg) none_term
                    (expect_kind cx sp (B.var sp mv) 1
                       "cir: EMapAt needs a map"
                       (fun () ->
                         bind_prim cx sp C.PUnMapData [ B.var sp mv ]
                           (fresh cx "pairs") (fun pairs ->
                             bind_prim cx sp C.PDropList
                               [ B.var sp iv; B.var sp pairs ]
                               (fresh cx "dr") (fun drv ->
                                 let hdv = fresh cx "hd" in
                                 let tlv = fresh cx "tl" in
                                 (* List [Case] branches: [cons; nil]. *)
                                 B.case_ sp (B.var sp drv)
                                   [
                                     lam_wrap [ hdv; tlv ]
                                       (bind_prim cx sp C.PFstPair
                                          [ B.var sp hdv ]
                                          (fresh cx "pk") (fun pk ->
                                            bind_prim cx sp C.PSndPair
                                              [ B.var sp hdv ]
                                              (fresh cx "pv") (fun pv ->
                                                let kl = fresh cx "kl" in
                                                let lv = fresh cx "lv" in
                                                B.letcont sp kl [ lv ]
                                                  (bind_prim cx sp
                                                     C.PListData
                                                     [ B.var sp lv ]
                                                     (fresh cx "td")
                                                     (fun td ->
                                                       constr_data cx sp 0
                                                         [ B.var sp td ] jk))
                                                  (list_of_terms cx sp
                                                     [
                                                       B.var sp pk;
                                                       B.var sp pv;
                                                     ]
                                                     kl))));
                                     none_term;
                                   ]))))))))

(** [EMatchList]: one list [Case]; the head decodes fail-closed as
    the element type and the tail re-wraps as a [Data] list. A
    [Rep_sop] arm coerces to [Rep_data] at the join (as in
    [lower_match]). *)
let lower_match_list (lower : lower_fn) (ltv : ltv_fn) cx env sp
    (s : IR.match_list_spec) k =
  let elem = list_elem_ty_of cx env s.IR.ml_list sp in
  let head_rep = rep_of_decoded_ty elem in
  let probe_env =
    (s.IR.ml_head, (elem, head_rep, "", []))
    :: (s.IR.ml_tail, (IR.TList elem, Rep_data, "", []))
    :: env
  in
  let nil_rep = rep_of_expr cx env s.IR.ml_nil in
  let cons_rep = rep_of_expr cx probe_env s.IR.ml_cons in
  let joined = unify_rep nil_rep cons_rep in
  let arm_term jk rep env' body =
    if rep = Rep_sop && joined = Rep_data then
      let kd = fresh cx "kjoin" in
      let vv = fresh cx "jv" in
      let res_ty = tyof cx env' body in
      B.letcont sp kd [ vv ]
        (encode_as_rep cx sp res_ty Rep_sop vv jk)
        (lower cx env' body kd)
    else lower cx env' body jk
  in
  ltv cx env s.IR.ml_list (fun lv ->
      expect_kind cx sp (B.var sp lv) 2 "cir: EMatchList needs a list"
        (fun () ->
          bind_prim cx sp C.PUnListData [ B.var sp lv ] (fresh cx "xs")
            (fun xs ->
              join cx sp k (fun jk ->
                  let hdv = fresh cx "hd" in
                  let tlv = fresh cx "tl" in
                  (* List [Case] branches: [cons; nil]. *)
                  B.case_ sp (B.var sp xs)
                    [
                      lam_wrap [ hdv; tlv ]
                        (let kd = fresh cx "kd" in
                         let dv = fresh cx "dv" in
                         let cvh = user_var cx sp s.IR.ml_head in
                         let cvt = user_var cx sp s.IR.ml_tail in
                         let env' =
                           ( s.IR.ml_head,
                             (elem, head_rep, cvh, []) )
                           :: ( s.IR.ml_tail,
                                (IR.TList elem, Rep_data, cvt, []) )
                           :: env
                         in
                         B.letcont sp kd [ dv ]
                           (let kt = fresh cx "kt" in
                            let tv = fresh cx "tv" in
                            B.letcont sp kt [ tv ]
                              (B.let_ sp cvh (B.var sp dv)
                                 (B.let_ sp cvt (B.var sp tv)
                                    (arm_term jk cons_rep env'
                                       s.IR.ml_cons)))
                              (bind_prim cx sp C.PListData
                                 [ B.var sp tlv ]
                                 (fresh cx "tld") (fun tld ->
                                   B.cont_app sp kt [ B.var sp tld ])))
                           (decode_as cx sp elem hdv kd));
                      arm_term jk nil_rep env s.IR.ml_nil;
                    ]))))

(** [EFoldTree]: one [fix_app self [node]] combinator. Recursive
    calls occur only on direct [Constr] fields ([TfChild]) or elements
    of a direct [List Data] field ([TfChildList]) — strict subterms of
    the node, so the recursion is structurally terminating and [ta_body]
    never sees a recursion binder. A [TfChildList] whose arm body
    immediately [EFold]s the bound variable is fused into that fold's
    step (zero intermediate list; an absorbing accumulator pattern
    [acc && elem] / [acc || elem] additionally short-circuits the
    remaining children). Tag dispatch is one PV11 [Case] over the tag
    integer when tags are contiguous in [0, 32) and labels are off
    (gap tags fail closed, out-of-range tags trap), else a [PEq]
    chain. Arm results coerce [Rep_sop] → [Rep_data] at the return
    when the fold's joined rep is [Rep_data] (as in [lower_match]). *)
let lower_fold_tree (lower : lower_fn) (ltv : ltv_fn) cx env sp
    (s : IR.fold_tree_spec) k =
  let result_ty = s.IR.ft_result_ty in
  let result_rep = fold_tree_rep cx env s in
  let encode_result v kd =
    if result_rep = Rep_sop then
      encode_as_rep cx sp result_ty Rep_sop v kd
    else encode_as cx sp result_ty v kd
  in
  (* Fusion detection: [ta_body] is exactly an [EFold] over
     [UserList (EVar v)] for a [TfChildList] binder [v] of this arm,
     and [v] is not otherwise mentioned by the fold parts. *)
  let fused_of (a : IR.tree_arm) =
    match a.IR.ta_body with
    | IR.EFold (fs, _) -> (
        match fs.IR.fold_coll with
        | IR.UserList (IR.EVar (v, _)) ->
            let is_childlist =
              List.exists
                (function IR.TfChildList w -> w = v | _ -> false)
                a.IR.ta_fields
            in
            let mentions_elsewhere =
              expr_mentions_var v fs.IR.fold_body
              || expr_mentions_var v fs.IR.fold_acc_init
              || (match fs.IR.fold_pred with
                  | Some p -> expr_mentions_var v p
                  | None -> false)
            in
            if is_childlist && not mentions_elsewhere then Some (v, fs)
            else None
        | _ -> None)
    | _ -> None
  in
  (* Materialize a child list: inner [fix] map of [self] over the
     field's [Data] cells (acc-consed, then reversed back to field
     order), each result encoded to a [Data] cell. *)
  let map_children self cell knext =
    expect_kind cx sp (B.var sp cell) 2
      "cir: fold-tree child list is not a list"
      (fun () ->
        bind_prim cx sp C.PUnListData [ B.var sp cell ] (fresh cx "cxs")
          (fun cxs ->
            let mself = fresh cx "mself" in
            let mxs = fresh cx "mlxs" in
            let macc = fresh cx "macc" in
            let cons_term hdv tlv =
              let rv = fresh cx "mr" in
              B.let_ sp rv (C.TApp (C.TVar self, [ B.var sp hdv ]))
                (let kd = fresh cx "kd" in
                 let dv = fresh cx "mc" in
                 B.letcont sp kd [ dv ]
                   (bind_prim cx sp C.PMkCons
                      [ B.var sp dv; B.var sp macc ]
                      (fresh cx "acc2") (fun acc2 ->
                        C.TApp
                          ( C.TVar mself,
                            [ B.var sp tlv; B.var sp acc2 ] )))
                   (encode_result rv kd))
            in
            (* Shared fold-tree kernel: dispatch walk + fix loop. *)
            let walk =
              V3_cps_rt.fold_tree_walk (rt_ops cx sp) ~lst:mxs
                ~empty:(fun () -> C.TVar macc)
                ~step:(fun hdv tlv _recurse -> cons_term hdv tlv)
            in
            let loopv = fresh cx "mloop" in
            bind_prim cx sp C.PMkNilData [ B.unit sp ] (fresh cx "nil")
              (fun nil ->
                V3_cps_rt.fold_tree_loop (rt_ops cx sp) ~self:mself
                  ~params:[ mxs; macc ] ~walk ~fn:loopv
                  ~rest:(fun f ->
                    let rv = fresh cx "mrevacc" in
                    B.let_ sp rv
                      (C.TApp (C.TVar f, [ B.var sp cxs; B.var sp nil ]))
                      (with_native_rev cx sp rv (fun rev ->
                           bind_prim cx sp C.PListData [ B.var sp rev ]
                             (fresh cx "ld") (fun ld -> knext ld)))))))
  in
  (* The fused fold loop for one arm. [env'] carries the arm's other
     field binders; the fold element type is [result_ty] by
     construction (validated in the arm environment). *)
  let fused_term self (fs : IR.fold_spec) env' cell =
    let init_rep0 = rep_of_expr cx env' fs.IR.fold_acc_init in
    let elemcv = fresh cx "felem" in
    let fself = fresh cx "fself" in
    let fxs = fresh cx "fxs" in
    let facc = fresh cx "flacc" in
    let fidx = fresh cx "flidx" in
    (* The accumulator/index env entries are the loop parameters
       themselves (as in [lower_fold]); the element is let-bound
       per step in [cons_term]. *)
    let accv = facc in
    let idxv = fidx in
    let env'_init =
      (fs.IR.fold_acc, (fs.IR.fold_acc_ty, init_rep0, accv, []))
      :: (fs.IR.fold_elem, (result_ty, result_rep, elemcv, []))
      :: (fs.IR.fold_index, (IR.TInt, Rep_native, idxv, []))
      :: env'
    in
    let body_rep0 = rep_of_expr cx env'_init fs.IR.fold_body in
    let acc_rep = unify_rep init_rep0 body_rep0 in
    let env'' =
      (fs.IR.fold_acc, (fs.IR.fold_acc_ty, acc_rep, accv, []))
      :: List.tl env'_init
    in
    let use_index =
      expr_mentions_var fs.IR.fold_index fs.IR.fold_body
      || (match fs.IR.fold_pred with
          | Some p -> expr_mentions_var fs.IR.fold_index p
          | None -> false)
    in
    (* Absorbing shortcut only when the accumulator is the *left*
       operand: left-to-right short-circuiting may then skip the
       remaining children. With [elem] first, the child recursion
       (which may reject) must run before the accumulator can absorb
       the step, exactly as the unfolded [EBinop] lowering does. *)
    let shortcut : [ `And | `Or ] option =
      match (fs.IR.fold_pred, fs.IR.fold_body) with
      | None, IR.EBinop (IR.And, IR.EVar (x, _), IR.EVar (y, _), _)
        when x = fs.IR.fold_acc && y = fs.IR.fold_elem ->
          Some `And
      | None, IR.EBinop (IR.Or, IR.EVar (x, _), IR.EVar (y, _), _)
        when x = fs.IR.fold_acc && y = fs.IR.fold_elem ->
          Some `Or
      | _ -> None
    in
    let ret_var v =
      if acc_rep = Rep_sop && result_rep = Rep_data then
        let kd = fresh cx "kret" in
        let dv = fresh cx "retd" in
        B.letcont sp kd [ dv ] (C.TVar dv)
          (encode_as_rep cx sp result_ty Rep_sop v kd)
      else C.TVar v
    in
    let rec_step tlv acc_term =
      if use_index then
        bind_prim cx sp C.PAdd [ B.var sp fidx; B.int sp 1 ]
          (fresh cx "i2") (fun i2 ->
            C.TApp
              ( C.TVar fself,
                [ B.var sp tlv; acc_term; B.var sp i2 ] ))
      else C.TApp (C.TVar fself, [ B.var sp tlv; acc_term ])
    in
    let cons_term hdv tlv =
      let step acc2v =
        if body_rep0 = Rep_sop && acc_rep = Rep_data then
          let kd = fresh cx "kaccb" in
          let enc = fresh cx "accenc" in
          B.letcont sp kd [ enc ] (rec_step tlv (B.var sp enc))
            (encode_as_rep cx sp fs.IR.fold_acc_ty Rep_sop acc2v kd)
        else rec_step tlv (B.var sp acc2v)
      in
      let body_step =
        let kacc = fresh cx "kacc" in
        let acc2 = fresh cx "acc2" in
        B.letcont sp kacc [ acc2 ] (step acc2)
          (lower cx env'' fs.IR.fold_body kacc)
      in
      let after_elem =
        match fs.IR.fold_pred with
        | None -> body_step
        | Some p ->
            let kf = fresh cx "kf" in
            let flt = fresh cx "flt" in
            B.letcont sp kf [ flt ]
              (B.if_ sp (B.var sp flt) body_step
                 (rec_step tlv (B.var sp facc)))
              (lower cx env'' p kf)
      in
      let rv = fresh cx "fr" in
      B.let_ sp rv (C.TApp (C.TVar self, [ B.var sp hdv ]))
        (B.let_ sp elemcv (B.var sp rv) after_elem)
    in
    let guarded_term hdv tlv =
      let step_term = cons_term hdv tlv in
      (* Loop exits return the raw accumulator: [start_app] applies
         [ret_var] once to the loop result, so encoding here would
         double-encode a [Rep_sop] accumulator as Data. *)
      match shortcut with
      | Some `And -> B.if_ sp (B.var sp facc) step_term (C.TVar facc)
      | Some `Or -> B.if_ sp (B.var sp facc) (C.TVar facc) step_term
      | None -> step_term
    in
    (* Shared fold-tree kernel: dispatch walk + fix loop. *)
    let walk =
      V3_cps_rt.fold_tree_walk (rt_ops cx sp) ~lst:fxs
        ~empty:(fun () -> C.TVar facc)
        ~step:(fun hdv tlv _recurse -> guarded_term hdv tlv)
    in
    let loop_params =
      if use_index then [ fxs; facc; fidx ] else [ fxs; facc ]
    in
    let loopv = fresh cx "floop" in
    expect_kind cx sp (B.var sp cell) 2
      "cir: fold-tree child list is not a list"
      (fun () ->
        bind_prim cx sp C.PUnListData [ B.var sp cell ] (fresh cx "cxs")
          (fun cxs ->
            ltv cx env' fs.IR.fold_acc_init (fun a0 ->
                let start_app a0v =
                  let app_args =
                    [ B.var sp cxs; B.var sp a0v ]
                    @ (if use_index then [ B.int sp 0 ] else [])
                  in
                  let rv = fresh cx "fin" in
                  B.let_ sp rv (C.TApp (C.TVar loopv, app_args))
                    (ret_var rv)
                in
                V3_cps_rt.fold_tree_loop (rt_ops cx sp) ~self:fself
                  ~params:loop_params ~walk ~fn:loopv
                  ~rest:(fun _f ->
                    if init_rep0 = Rep_sop && acc_rep = Rep_data then
                     let kd = fresh cx "kacc0" in
                     let dv = fresh cx "acc0d" in
                     B.letcont sp kd [ dv ] (start_app dv)
                       (encode_as_rep cx sp fs.IR.fold_acc_ty Rep_sop a0 kd)
                   else start_app a0))))
  in
  ltv cx env s.IR.ft_root (fun rootv ->
      let self = fresh cx "self" in
      let nodev = fresh cx "node" in
      let arm_branch (a : IR.tree_arm) fields =
        let fused = fused_of a in
        take_fields cx sp fields (List.length a.IR.ta_fields)
          (a.IR.ta_arity = IR.Exact_arity)
          (fun cells ->
            let rec bind specs cells env_acc fused_cell next =
              match (specs, cells) with
              | [], [] -> next env_acc fused_cell
              | IR.TfLeaf (v, ty) :: ss, cell :: cs ->
                  let kd = fresh cx "kd" in
                  let dv = fresh cx "dv" in
                  let cv = user_var cx sp v in
                  B.letcont sp kd [ dv ]
                    (B.let_ sp cv (B.var sp dv)
                       (bind ss cs
                          ((v, (ty, rep_of_decoded_ty ty, cv, []))
                           :: env_acc)
                          fused_cell next))
                    (decode_as cx sp ty cell kd)
              | IR.TfChild v :: ss, cell :: cs ->
                  let cv = user_var cx sp v in
                  B.let_ sp cv
                    (C.TApp (C.TVar self, [ B.var sp cell ]))
                    (bind ss cs
                       ((v, (result_ty, result_rep, cv, [])) :: env_acc)
                       fused_cell next)
              | IR.TfChildList v :: ss, cell :: cs -> (
                  match fused with
                  | Some (fv, _) when fv = v ->
                      bind ss cs env_acc (Some cell) next
                  | _ ->
                      map_children self cell (fun lv ->
                          let cv = user_var cx sp v in
                          B.let_ sp cv (B.var sp lv)
                            (bind ss cs
                               (( v,
                                  ( IR.TList result_ty,
                                    Rep_data,
                                    cv,
                                    [] ) )
                               :: env_acc)
                               fused_cell next)))
              | _ -> fail_l sp "CIR-E-LOWER" "fold-tree field drift"
            in
            bind a.IR.ta_fields cells env None (fun env' fused_cell ->
                match fused with
                | Some (_, fs) -> (
                    match fused_cell with
                    | Some cell -> fused_term self fs env' cell
                    | None ->
                        fail_l sp "CIR-E-LOWER"
                          "fold-tree fused field drift")
                | None ->
                    let body_rep = rep_of_expr cx env' a.IR.ta_body in
                    let kbody = fresh cx "kftb" in
                    let rv = fresh cx "ftv" in
                    B.letcont sp kbody [ rv ]
                      (if body_rep = Rep_sop && result_rep = Rep_data then
                         let kd = fresh cx "kd" in
                         let dv = fresh cx "ftd" in
                         B.letcont sp kd [ dv ] (C.TVar dv)
                           (encode_as_rep cx sp result_ty Rep_sop rv kd)
                       else C.TVar rv)
                      (lower cx env' a.IR.ta_body kbody)))
      in
      let body =
        with_constr_parts cx sp (B.var sp nodev) (fun tagv fields ->
            let bad_tag = cerr cx sp "cir: fold-tree bad tag" in
            let max_tag =
              List.fold_left (fun m (a : IR.tree_arm) -> max m a.IR.ta_tag)
                0 s.IR.ft_arms
            in
            if
              not cx.debug_labels
              && List.for_all
                   (fun (a : IR.tree_arm) -> a.ta_tag >= 0)
                   s.IR.ft_arms
              && max_tag < 32
            then
              B.case_ sp (B.var sp tagv)
                (List.init (max_tag + 1) (fun i ->
                     match
                       List.find_opt
                         (fun (a : IR.tree_arm) -> a.ta_tag = i)
                         s.IR.ft_arms
                     with
                     | None -> bad_tag
                     | Some a -> arm_branch a fields))
            else
              let rec go = function
                | [] -> bad_tag
                | (a : IR.tree_arm) :: rest ->
                    bind_prim cx sp C.PEq
                      [ B.var sp tagv; B.int sp a.IR.ta_tag ]
                      (fresh cx "ism") (fun ism ->
                        B.if_ sp (B.var sp ism) (arm_branch a fields)
                          (go rest))
              in
              go s.IR.ft_arms)
      in
      let loopv = fresh cx "tloop" in
      V3_cps_rt.fold_tree_loop (rt_ops cx sp) ~self ~params:[ nodev ]
        ~walk:body ~fn:loopv
        ~rest:(fun f ->
          let rv = fresh cx "ftr" in
          B.let_ sp rv
            (C.TApp (C.TVar f, [ B.var sp rootv ]))
            (B.cont_app sp k [ B.var sp rv])))

(** Per-dispatch-arm ledger needs: whether the arm body (through helper
    calls; validated programs are acyclic so the scan terminates) reads
    the own out-ref or the datum. The preamble cannot know this per arm,
    so each arm binds exactly what it uses: the subject binding is total,
    but extracting the datum from a [Nothing] payload fails closed, hence
    it is only extracted when the arm can observe it. *)
let arm_needs prog body =
  let ownref = ref false in
  let datum = ref false in
  let seen = Hashtbl.create 8 in
  let rec go e =
    match e with
    | IR.EOwnTxOutRef _ | IR.EOwnScriptHash _ -> ownref := true
    | IR.EDatum _ -> datum := true
    | IR.EInt _ | IR.EBytes _ | IR.EBool _ | IR.EUnit _ | IR.EVar _
    | IR.EScriptContext _ | IR.EScriptInfo _ | IR.EScriptSubject _ | IR.EScriptInfoArg _ | IR.ETxFee _ | IR.ETxId _
    | IR.ETxCerts _ | IR.ETxVotes _ | IR.ETxProposals _ | IR.ETxMintData _
    | IR.ETxInputs _ | IR.ETxRefInputs _ | IR.ETxOutputs _
    | IR.ETxWithdrawals _ | IR.ETxSignatories _ | IR.ETxRedeemers _
    | IR.ETxDatums _ | IR.EListNil _ | IR.EValidTime _ | IR.EEndpoint _ | IR.ERedeemer _
    | IR.EReject _ ->
        ()
    | IR.ETxDatumLookup (e, _) | IR.ETxRedeemerLookup (e, _)
    | IR.EMapKeys (e, _) | IR.EMapEntries (e, _) | IR.EListRev (e, _) ->
        go e
    | IR.EListCons (a, b, _) | IR.EListAt (a, b, _) | IR.EMapAt (a, b, _) ->
        go a; go b
    | IR.EMatchList (s, _) ->
        go s.IR.ml_list;
        go s.IR.ml_nil;
        go s.IR.ml_cons
    | IR.EFoldTree (s, _) ->
        go s.IR.ft_root;
        List.iter (fun (a : IR.tree_arm) -> go a.IR.ta_body) s.IR.ft_arms
    | IR.ELet (_, _, b, body, _) -> go b; go body
    | IR.ECall (f, args, _) ->
        List.iter go args;
        if not (Hashtbl.mem seen f) then (
          Hashtbl.add seen f ();
          match IR.find_fn prog f with
          | Some d -> go d.IR.fn_body
          | None -> ())
    | IR.EHalt (a, _) | IR.EUnop (_, a, _) -> go a
    | IR.EBinop (_, a, b, _) -> go a; go b
    | IR.ETernop (_, a, b, c, _) -> go a; go b; go c
    | IR.EIf (c, t, f, _) -> go c; go t; go f
    | IR.EDispatch (arms, _) ->
        List.iter (fun (a : IR.dispatch_arm) -> go a.IR.dispatch_body) arms
    | IR.EMakeRecord (_, fs, _) -> List.iter go fs
    | IR.EProject (r, _, _) -> go r
    | IR.EMakeVariant (_, _, fs, _) -> List.iter go fs
    | IR.EMatchVariant (r, arms, _) ->
        go r;
        List.iter (fun a -> go a.IR.arm_body) arms
    | IR.EFence (_, d, _) -> go d
    | IR.ETxOutProj (p, r, _) ->
        go r;
        List.iter go (IR.txout_payloads p)
    | IR.ETxInProj (p, r, _) -> (
        go r;
        match p with
        | IR.InTxOut q -> List.iter go (IR.txout_payloads q)
        | _ -> ())
    | IR.EWithdrawOf (c, _) -> go c
    | IR.EMintQty (a, b, _) -> go a; go b
    | IR.EListLen (r, _) -> go r
    | IR.EDataKind (r, _) -> go r
    | IR.EListMem (a, b, _) -> go a; go b
    | IR.EFold (s, _) -> (
        (match s.IR.fold_coll with
        | IR.UserList r -> go r
        | _ -> ());
        go s.IR.fold_acc_init;
        (match s.IR.fold_pred with
        | Some p -> go p
        | None -> ());
        go s.IR.fold_body)
    | IR.EFindUnique (s, _) -> (
        (match s.IR.find_coll with
        | IR.UserList r -> go r
        | _ -> ());
        go s.IR.find_pred;
        go s.IR.find_body)
    | IR.EMapLookup (m, key, _) -> go m; go key
    | IR.EForRange (s, _) ->
        go s.IR.for_lo;
        go s.IR.for_hi;
        go s.IR.for_acc_init;
        Option.iter (go) s.IR.for_stop;
        go s.IR.for_body
    | IR.EMapFold (s, _) ->
        go s.IR.map_fold_map;
        go s.IR.map_fold_acc_init;
        go s.IR.map_fold_body
    | IR.EValueQty (v, a, b, _) -> go v; go a; go b
    | IR.EValueLovelace (v, _) -> go v
    | IR.ERequire (c, _) -> go c
  in
  go body;
  (!ownref, !datum)

(** Bind a dispatch arm's purpose fields, then continue. Every arm rebinds
    [cir_subject] (shadowing the preamble alias); the [Spending] arm also
    rebinds [cir_ownref] and — only when the arm can observe it —
    [cir_datum_raw], mirroring the single-purpose preamble. *)
let bind_arm_fields cx sp purpose sifields need_ownref need_datum next =
  let arity =
    match purpose with
    | SC.Minting | SC.Rewarding | SC.Voting -> 1
    | SC.Spending | SC.Certifying | SC.Proposing -> 2
  in
  let bind_datum f1 inner =
    if not need_datum then inner ()
    else if cx.elide_user_arity then
      ledger_fields cx sp (B.var sp f1) (fun dmfields ->
        take_fields cx sp dmfields 1 false (fun taken ->
            match taken with
            | [ d ] -> B.let_ sp "cir_datum_raw" (B.var sp d) (inner ())
            | _ -> fail_l sp "CIR-E-LOWER" "datum field drift"))
    else
      split_constr cx sp (B.var sp f1) 0 "cir: missing datum"
        (fun dmfields ->
          take_fields cx sp dmfields 1 true (fun taken ->
              match taken with
              | [ d ] -> B.let_ sp "cir_datum_raw" (B.var sp d) (inner ())
              | _ -> fail_l sp "CIR-E-LOWER" "datum field drift"))
  in
  let arm_body () =
      match purpose with
      | SC.Spending ->
          nth_field cx sp sifields 0 (fun f0 ->
              nth_field cx sp sifields 1 (fun f1 ->
                  B.let_ sp "cir_subject" (B.var sp f0)
                    (if need_ownref then
                       B.let_ sp "cir_ownref" (B.var sp f0)
                         (bind_datum f1 next)
                     else bind_datum f1 next)))
      | _ ->
          nth_field cx sp sifields 0 (fun f0 ->
              B.let_ sp "cir_subject" (B.var sp f0) (next ()))
  in
  if cx.elide_ledger_arity then arm_body ()
  else check_arity cx sp sifields arity true "cir: bad purpose payload" arm_body

(** [EDispatch]: match the runtime [ScriptInfo] Constr tag against the
    arms (first match wins; validated arms do not repeat). Each matching
    arm binds its purpose fields and jumps to a shared join of [k]; an
    unmatched tag fails closed ([cerr]). *)
let lower_dispatch (lower : lower_fn) (ltv : ltv_fn) cx env sp arms k =
  ignore ltv;
  (* B5: unify arm reps like [lower_if]; coerce Rep_sop arms to
     Rep_data when the joined dispatch rep is Rep_data. *)
  let joined_rep =
    match arms with
    | [] -> Rep_native
    | a :: rest ->
        List.fold_left
          (fun acc (x : IR.dispatch_arm) ->
            unify_rep acc (rep_of_expr cx env x.IR.dispatch_body))
          (rep_of_expr cx env a.IR.dispatch_body)
          rest
  in
  let arm_term (a : IR.dispatch_arm) jk =
    if
      rep_of_expr cx env a.IR.dispatch_body = Rep_sop && joined_rep = Rep_data
    then
      let kd = fresh cx "kdisj" in
      let vv = fresh cx "disjv" in
      let res_ty = tyof cx env a.IR.dispatch_body in
      B.letcont sp kd [ vv ]
        (encode_as_rep cx sp res_ty Rep_sop vv jk)
        (lower cx env a.IR.dispatch_body kd)
    else lower cx env a.IR.dispatch_body jk
  in
  join cx sp k (fun jk ->
      with_constr_parts cx sp (B.var sp "cir_scriptinfo")
        (fun tagv sifields ->
          if not cx.debug_labels then
            (* Pillar 1E: [Case] over the ScriptInfo tag integer. *)
            let max_tag =
              List.fold_left
                (fun m (a : IR.dispatch_arm) ->
                  max m (SC.script_info_tag a.IR.dispatch_purpose))
                0 arms
            in
            B.case_ sp (B.var sp tagv)
              (List.init (max_tag + 1) (fun i ->
                   match
                     List.find_opt
                       (fun (a : IR.dispatch_arm) ->
                         SC.script_info_tag a.IR.dispatch_purpose = i)
                       arms
                   with
                   | None -> cerr cx sp "cir: unhandled purpose"
                   | Some a ->
                       let need_ownref, need_datum =
                         arm_needs cx.prog a.IR.dispatch_body
                       in
                       let idx =
                         match
                           findi_opt
                             (fun _ (x : IR.dispatch_arm) ->
                               x.IR.dispatch_purpose = a.IR.dispatch_purpose)
                             arms
                         with
                         | Some i2 -> i2
                         | None -> 0
                       in
                       bind_arm_fields cx sp a.IR.dispatch_purpose sifields
                         need_ownref need_datum (fun () ->
                           sunk_wrap_term cx sp
                             (sink_dispatch_nd cx arms idx)
                             (arm_term a jk))))
          else
          let rec go idx = function
            | [] -> cerr cx sp "cir: unhandled purpose"
            | (a : IR.dispatch_arm) :: rest ->
                bind_prim cx sp C.PEq
                  [ B.var sp tagv
                  ; B.int sp (SC.script_info_tag a.IR.dispatch_purpose) ]
                  (fresh cx "ism") (fun is_m ->
                    B.if_ sp (B.var sp is_m)
                      (let need_ownref, need_datum =
                         arm_needs cx.prog a.IR.dispatch_body
                       in
                       bind_arm_fields cx sp a.IR.dispatch_purpose sifields
                         need_ownref need_datum (fun () ->
                           sunk_wrap_term cx sp
                             (sink_dispatch_nd cx arms idx)
                             (arm_term a jk)))
                      (go (idx + 1) rest))
          in
          go 0 arms))

(** Resolve the own script hash: first input whose out-ref equalsData the
    own ref must pay to a script credential (fail closed otherwise). *)
let lower_own_script_hash cx sp k =
  let self = fresh cx "self" in
  let xsv = fresh cx "lxs" in
  let foundv = fresh cx "found" in
  let hashv = fresh cx "hash" in
  let walk =
    (if not cx.debug_labels then
      let hdv = fresh cx "hd" in
      let tlv = fresh cx "tl" in
      B.case_ sp (B.var sp xsv)
        [ lam_wrap [ hdv; tlv ] (split_constr cx sp (B.var sp hdv) 0 "cir: bad TxInInfo"
                     (fun ifields ->
                       take_fields cx sp ifields 2 true (fun taken ->
                           match taken with
                           | [ ref2; out2 ] ->
                               bind_prim cx sp C.PEqualsData
                                 [ B.var sp ref2; B.var sp "cir_ownref" ]
                                 (fresh cx "eq") (fun eq ->
                                   B.if_ sp (B.var sp eq)
                                     (split_constr cx sp (B.var sp out2) 0
                                        "cir: bad loop TxOut"
                                        (fun ofields ->
                                          take_fields cx sp ofields 4 true
                                            (fun otaken ->
                                              match otaken with
                                              | addr2 :: _ ->
                                                  with_credential_hash cx
                                                    sp addr2 1
                                                    "cir: own output is \
                                                     not script-locked"
                                                    (fun h2 ->
                                                      let kh =
                                                        fresh cx "kh"
                                                      in
                                                      let hv2 =
                                                        fresh cx "hv2"
                                                      in
                                                      B.letcont sp kh [ hv2 ]
                                                        (C.TApp
                                                           ( C.TVar self,
                                                             [
                                                               B.var sp tlv;
                                                               B.bool sp true;
                                                               B.var sp hv2;
                                                             ] ))
                                                        (decode_as cx sp
                                                           IR.THash28 h2 kh))
                                              | [] ->
                                                  fail_l sp "CIR-E-LOWER"
                                                    "TxOut drift")))
                                     (C.TApp
                                        ( C.TVar self,
                                          [
                                            B.var sp tlv;
                                            B.var sp foundv;
                                            B.var sp hashv;
                                          ] )))
                           | _ -> fail_l sp "CIR-E-LOWER" "TxIn drift"))); (B.if_ sp (B.var sp foundv)
             (B.cont_app sp k [ B.var sp hashv ])
             (cerr cx sp "cir: own input not found")) ]
    else
    bind_prim cx sp C.PNullList [ B.var sp xsv ] (fresh cx "isnil")
      (fun isnil ->
        B.if_ sp (B.var sp isnil)
          (B.if_ sp (B.var sp foundv)
             (B.cont_app sp k [ B.var sp hashv ])
             (cerr cx sp "cir: own input not found"))
          (bind_prim cx sp C.PHeadList [ B.var sp xsv ] (fresh cx "hd")
             (fun hdv ->
               bind_prim cx sp C.PTailList [ B.var sp xsv ] (fresh cx "tl")
                 (fun tlv ->
                   split_constr cx sp (B.var sp hdv) 0 "cir: bad TxInInfo"
                     (fun ifields ->
                       take_fields cx sp ifields 2 true (fun taken ->
                           match taken with
                           | [ ref2; out2 ] ->
                               bind_prim cx sp C.PEqualsData
                                 [ B.var sp ref2; B.var sp "cir_ownref" ]
                                 (fresh cx "eq") (fun eq ->
                                   B.if_ sp (B.var sp eq)
                                     (split_constr cx sp (B.var sp out2) 0
                                        "cir: bad loop TxOut"
                                        (fun ofields ->
                                          take_fields cx sp ofields 4 true
                                            (fun otaken ->
                                              match otaken with
                                              | addr2 :: _ ->
                                                  with_credential_hash cx
                                                    sp addr2 1
                                                    "cir: own output is \
                                                     not script-locked"
                                                    (fun h2 ->
                                                      let kh =
                                                        fresh cx "kh"
                                                      in
                                                      let hv2 =
                                                        fresh cx "hv2"
                                                      in
                                                      B.letcont sp kh [ hv2 ]
                                                        (C.TApp
                                                           ( C.TVar self,
                                                             [
                                                               B.var sp tlv;
                                                               B.bool sp true;
                                                               B.var sp hv2;
                                                             ] ))
                                                        (decode_as cx sp
                                                           IR.THash28 h2 kh))
                                              | [] ->
                                                  fail_l sp "CIR-E-LOWER"
                                                    "TxOut drift")))
                                     (C.TApp
                                        ( C.TVar self,
                                          [
                                            B.var sp tlv;
                                            B.var sp foundv;
                                            B.var sp hashv;
                                          ] )))
                           | _ -> fail_l sp "CIR-E-LOWER" "TxIn drift")))))))
  in
  let loop_fn = fix_app self [ xsv; foundv; hashv ] walk in
  let loopv = fresh cx "loop" in
  let h0 = fresh cx "h0" in
  B.let_ sp loopv loop_fn
    (B.let_ sp h0
       (B.value sp (C.VByteString Bytes.empty))
       (C.TApp
          ( C.TVar loopv,
            [ B.var sp "cir_inputs"; B.bool sp false; B.var sp h0 ] )))

let lower_require (lower : lower_fn) (ltv : ltv_fn) cx env sp c k =
  ignore lower;
  ltv cx env c (fun cv ->
      B.if_ sp (B.var sp cv)
        (B.cont_app sp k [ B.unit sp ])
        (cerr cx sp "cir: require failed"))

(** [EDataKind]: total Data-kind index (0 constr, 1 map, 2 list, 3 int,
    4 bytes) via the established 7-argument [PChooseData] shape with
    integer branches (the sixth branch is never selected by the real
    builtin; see [expect_kind]). *)
let lower_data_kind (lower : lower_fn) (ltv : ltv_fn) cx env sp e k =
  ignore lower;
  ltv cx env e (fun ev ->
      let branch i = B.int sp i in
      bind_prim cx sp C.PChooseData
        [
          B.var sp ev;
          branch 0;
          branch 1;
          branch 2;
          branch 3;
          branch 4;
          branch 5;
        ]
        (fresh cx "kind")
        (fun kv -> B.cont_app sp k [ B.var sp kv ]))

let fence_extended cx sp ~lower finish ext closure =
  with_constr_parts cx sp (B.var sp ext) (fun etag efields ->
      let fin_branch =
        take_fields cx sp efields 1 (not cx.elide_ledger_arity) (fun taken ->
            match taken with
            | [ tdv ] ->
                expect_kind cx sp (B.var sp tdv) 3 "cir: bad timestamp" (fun () ->
                bind_prim cx sp C.PUnIData [ B.var sp tdv ]
                  (fresh cx "t") (fun t ->
                    let shift = if lower then C.PAdd else C.PSub in
                    let on_value v =
                      finish true (B.var sp v) in
                    match closure with
                    | `Offset delta ->
                        bind_prim cx sp shift [B.var sp t; B.var sp delta]
                          (fresh cx "adjusted") on_value
                    | `Offset_term delta_term ->
                        bind_prim cx sp shift [B.var sp t; delta_term]
                          (fresh cx "adjusted") on_value
                    | `Closed is_closed ->
                        V3_cps_rt.interval_fence (rt_ops cx sp) ~shift
                          ~value:t ~is_closed ~shifted:(fun () -> fresh cx "t1")
                          ~on_value))
            | _ -> fail_l sp "CIR-E-LOWER" "finite drift")
      in
      let infinite () =
        if cx.elide_ledger_arity then finish false (B.int sp 0)
        else
          require_empty cx sp efields "cir: infinite bound has fields"
            (finish false (B.int sp 0))
      in
      if not (cx.guard_unwraps || cx.debug_labels) then
        (* Pillar 1E: [Case] over the extended tag (0/1/2). *)
        B.case_ sp (B.var sp etag)
          [
            infinite ();
            fin_branch;
            infinite ();
          ]
      else
        bind_prim cx sp C.PEq [ B.var sp etag; B.int sp 1 ] (fresh cx "isfin")
          (fun is_fin ->
            B.if_ sp (B.var sp is_fin) fin_branch
              (bind_prim cx sp C.PEq [ B.var sp etag; B.int sp 0 ]
                 (fresh cx "isneg") (fun is_neg ->
                   B.if_ sp (B.var sp is_neg)
                     (infinite ())
                     (bind_prim cx sp C.PEq [ B.var sp etag; B.int sp 2 ]
                        (fresh cx "ispos") (fun is_pos ->
                          B.if_ sp (B.var sp is_pos)
                            (infinite ())
                            (cerr cx sp "cir: bad extended")))))))


(** Normalize one side of the validity range once, in the preamble.
    [bound] is the [IntervalBound] [Data] var ([Constr 0 [extended;
    closure]]). Binds [fin_var] (Bool: the bound is finite) and [val_var]
    (Int: the CLOSED integral bound, [L] / [L + 1] for a lower bound and
    [U] / [U - 1] for an upper bound when the flag is open; [0] and unused
    when infinite). A non-0/1 closure flag or unknown extended tag is a
    hard error. A native pair returns both values to one strict case,
    keeping all bound checks ahead of [inner]. Debug and guarded paths
    retain the explicit continuation. *)
let bind_fence_side cx sp ~lower bound fin_var val_var inner =
  let decode finish =
    let bound_fields next =
      if cx.elide_ledger_arity then
        ledger_fields cx sp (B.var sp bound) next
      else
        split_constr cx sp (B.var sp bound) 0 "cir: bad interval bound" next
    in
    bound_fields
       (fun bf ->
         take_fields cx sp bf 2 (not cx.elide_ledger_arity) (fun taken ->
             match taken with
             | [ ext; clo ] ->
                 with_constr_parts cx sp (B.var sp clo) (fun ctag cfields ->
                     let after_clo () =
                         if not (cx.debug_labels || cx.guard_unwraps) then
                           if cx.elide_ledger_arity then
                             (* Unchecked: fold the closure offset into
                                the finite branch instead of a let. *)
                             fence_extended cx sp ~lower finish ext
                               (`Offset_term
                                  (B.case_ sp (B.var sp ctag)
                                     [B.int sp 1; B.int sp 0]))
                           else
                           (* Validate the closure even on infinite bounds.
                              Decode the extended value just once, with
                              offset 1 for open and 0 for closed. *)
                           let delta = fresh cx "offset" in
                           B.let_ sp delta
                             (B.case_ sp (B.var sp ctag) [B.int sp 1; B.int sp 0])
                             (fence_extended cx sp ~lower finish ext (`Offset delta))
                         else
                         (* closure tag must be 0 (open) or 1 (closed). *)
                         bind_prim cx sp C.PLte
                           [ B.var sp ctag; B.int sp 1 ] (fresh cx "le1")
                           (fun le1 ->
                             B.if_ sp (B.var sp le1)
                               (bind_prim cx sp C.PLte
                                  [ B.int sp 0; B.var sp ctag ]
                                  (fresh cx "ge0") (fun ge0 ->
                                    B.if_ sp (B.var sp ge0)
                                      (bind_prim cx sp C.PEq
                                         [ B.var sp ctag; B.int sp 1 ]
                                         (fresh cx "isclosed")
                                         (fun is_closed ->
                                           fence_extended cx sp ~lower finish ext
                                             (`Closed (B.var sp is_closed))))
                                      (cerr cx sp "cir: bad closure flag")))
                               (cerr cx sp "cir: bad closure flag"))
                     in
                     if cx.elide_ledger_arity then after_clo ()
                     else
                       take_fields cx sp cfields 0 true (fun _ -> after_clo ()))
             | _ -> fail_l sp "CIR-E-LOWER" "bound drift"))
  in
  if cx.guard_unwraps || cx.debug_labels then
    let jn = fresh_join cx in
    B.letcont sp jn [fin_var; val_var] inner
      (decode (fun finite value -> B.cont_app sp jn [B.bool sp finite; value]))
  else
    B.case_ sp (decode (fun finite value -> B.constr sp 0 [B.bool sp finite; value]))
      [lam_wrap [fin_var; val_var] inner]

(** Exact Plutus V3 integral fence against the normalized bounds bound by
    the preamble ([cir_lo]/[cir_hi]): one native comparison behind one
    finite-flag test. An infinite constrained side is [false]. *)
let lower_fence (lower : lower_fn) (ltv : ltv_fn) cx env sp fence deadline k
    =
  ignore lower;
  ltv cx env deadline (fun dv ->
      let fin_var, val_var, prim, args =
        let d = B.var sp dv in
        match fence with
        | IR.StartsAtOrAfter ->
            ("cir_lo_fin", "cir_lo", C.PLte, fun b -> [ d; b ])
        | IR.StartsAfter -> ("cir_lo_fin", "cir_lo", C.PLt, fun b -> [ d; b ])
        | IR.EndsBefore -> ("cir_hi_fin", "cir_hi", C.PLt, fun b -> [ b; d ])
        | IR.EndsAtOrBefore ->
            ("cir_hi_fin", "cir_hi", C.PLte, fun b -> [ b; d ])
      in
      join cx sp k (fun jk ->
          (* bind_fence_side constructs this flag exclusively from Bool
             constants. No caller-supplied value can reach this Case. *)
          B.case_ sp (B.var sp fin_var)
            [ B.cont_app sp jk [B.bool sp false];
              bind_prim cx sp prim (args (B.var sp val_var)) (fresh cx "fc")
                (fun r -> B.cont_app sp jk [B.var sp r]) ]))

(* ------------------------------------------------------------------ *)
(* Decode-once preamble: each needed ScriptContext/TxInfo/ScriptInfo   *)
(* projection is bound once at validator entry.                       *)
(* ------------------------------------------------------------------ *)

let tx_field_var i = Printf.sprintf "cir_tx_%d" i

let any_tx nd =
  nd.n_inputs || nd.n_refinputs || nd.n_outputs || nd.n_signatories
  || nd.n_range || nd.n_mint || nd.n_certs || nd.n_wdrl || nd.n_votes
  || nd.n_props || nd.n_fee || nd.n_txid || nd.n_datums || nd.n_redeemers

(** [nth_of fields_var idx x next]: bind [x] to field [idx]. *)
let nth_of cx sp fields_var idx x next =
  nth_field cx sp fields_var idx (fun fv -> B.let_ sp x (B.var sp fv) (next ()))

(** Bind a [List Data] loop variable from an unlisted field.
    The decoded list lands in a [TLet] alias (like [nth_of]) so every
    preamble projection is a uniformly counted single binding. *)
let bind_list_of cx sp field_var list_var next =
  expect_kind cx sp (B.var sp field_var) 2 "cir: expected list field"
    (fun () ->
      let lv = fresh cx "lst" in
      let kd = fresh cx "kd" in
      B.letcont sp kd [ lv ]
        (B.let_ sp list_var (B.var sp lv) (next ()))
        (B.prim sp C.PUnListData [ B.var sp field_var ] kd))

(** Traverse every policy and every token, including duplicates. [unMapData]
    returns entries in wire order, so prepending reverses both levels. When
    every consumer is a fold, represent that traversal as
    a function of a step and an initial accumulator. Capturing raw cells
    avoids a Data list and three-field Data constructor per entry. The
    preamble still forces every inner map before any consumer runs. *)
let bind_mint_flat cx sp next =
  let var = B.var sp in
  let app fn args = C.TApp (C.TVar fn, args) in
  let pairs map err body =
    expect_kind cx sp (var map) 1 err (fun () ->
        bind_prim cx sp C.PUnMapData [var map] (fresh cx "pairs") body)
  in
  let walk xs acc cons =
    let hd = fresh cx "hd" in
    let tl = fresh cx "tl" in
    let key = fresh cx "key" in
    let value = fresh cx "value" in
    let body = cons key value tl in
    if not cx.debug_labels then
      B.case_ sp (var xs)
        [ lam_wrap [hd; tl]
            (B.case_ sp (var hd) [lam_wrap [key; value] body]);
          var acc ]
    else
      bind_prim cx sp C.PNullList [var xs] (fresh cx "isnil") (fun isnil ->
          B.if_ sp (var isnil) (var acc)
            (bind_prim cx sp C.PHeadList [var xs] hd (fun _ ->
                 bind_prim cx sp C.PTailList [var xs] tl (fun _ ->
                     bind_prim cx sp C.PFstPair [var hd] key (fun _ ->
                         bind_prim cx sp C.PSndPair [var hd] value (fun _ -> body))))))
  in
  let prepend cells acc continue =
    if cx.mint_fold then
      let step = fresh cx "step" in
      let a = fresh cx "acc" in
      let updated = app step (cells @ [var a]) in
      continue (lam_wrap [step; a] (app acc [var step; updated]))
    else
      let k = fresh cx "k3" in
      let tr = fresh cx "tr" in
      B.letcont sp k [tr]
        (bind_prim cx sp C.PMkCons [var tr; var acc] (fresh cx "acc3")
           (fun v -> continue (var v)))
        (constr_data cx sp 0 cells k)
  in
  let seed continue =
    if cx.mint_fold then
      let step = fresh cx "step" in
      let a = fresh cx "acc" in
      continue (lam_wrap [step; a] (var a))
    else
      bind_prim cx sp C.PMkNilData [B.unit sp] (fresh cx "nil")
        (fun nil -> continue (var nil))
  in
  (* Unchecked policy-grouped folds are consumed once, as
     [step -> acc -> acc]. A direct right fold applies that step
     in place. The continuation encoding forces every inner map
     while building the closure, which checked mode still needs
     (a fold guarded by a runtime condition must reject a bad map
     even when the branch is not taken). Unchecked mode does not:
     [unMapData] runs when the fold runs, head before tail, and the
     step still sees the tail's accumulator (right fold). *)
  if cx.mint_fold && cx.mint_groups && cx.elide_ledger_arity && not cx.debug_labels
  then
    pairs "cir_tx_4" "cir: bad mint" (fun policies ->
        let step = fresh cx "step" in
        let acc = fresh cx "acc" in
        let self = fresh cx "self" in
        let xs = fresh cx "xs" in
        let a = fresh cx "a" in
        let hd = fresh cx "hd" in
        let tl = fresh cx "tl" in
        let key = fresh cx "key" in
        let value = fresh cx "value" in
        let walk =
          B.case_ sp (var xs)
            [ lam_wrap [ hd; tl ]
                (B.case_ sp (var hd)
                   [ lam_wrap [ key; value ]
                       (pairs value "cir: bad mint inner" (fun entries ->
                            app step
                              [ var key; var entries; app self [ var tl; var a ] ]))
                   ]);
              var a ]
        in
        let fn =
          lam_wrap [ step; acc ]
            (C.TApp (fix_app self [ xs; a ] walk, [ var policies; var acc ]))
        in
        (* The fused unchecked fold walk (see [lower_fold]) reads the
           outer pair list directly, skipping the step-function layer. *)
        B.let_ sp "cir_mint_flat" fn
          (B.let_ sp "cir_mint_pairs" (var policies)
             (if cx.mint_lookup_cache then
                (* Shared policy -> token-entries lookup for two or
                   more guarded folds: one search, empty on a miss. *)
                let cell = fresh cx "polcell" in
                let cache =
                  lam_wrap [cell]
                    (lookup_data_key cx sp policies cell
                       (fun v ->
                          bind_prim cx sp C.PUnMapData [var v]
                            (fresh cx "entries") (fun e -> var e))
                       (fun () ->
                          let kk = fresh cx "knil" and rv = fresh cx "nil" in
                          B.letcont sp kk [rv] (var rv)
                            (B.prim sp C.PMkNilPairData [B.unit sp] kk)))
                in
                B.let_ sp "cir_mint_by_policy" cache (next ())
              else next ())))
  else
  pairs "cir_tx_4" "cir: bad mint" (fun policies ->
    let inner = fresh cx "self" in
    let ixs = fresh cx "ixs" in
    let iacc = fresh cx "iacc" in
    let outer = fresh cx "self" in
    let oxs = fresh cx "oxs" in
    let oacc = fresh cx "oacc" in
    let outer_walk =
      walk oxs oacc (fun policy tokens tl ->
          pairs tokens "cir: bad mint inner" (fun entries ->
              if cx.mint_groups then
                (* Empty maps have no rows, so even a malformed policy
                   key must remain unread. Force the map itself as before. *)
                prepend [var policy; var entries] oacc (fun acc ->
                    if cx.elide_ledger_arity then
                      (* Unchecked ledger arity: applying the group step
                         to an empty token map is a no-op walk in the
                         consumer, so the nonempty case is dead size. *)
                      app outer [var tl; acc]
                    else
                      let some = lam_wrap [fresh cx "hd"; fresh cx "tl"] acc in
                      app outer [var tl; B.case_ sp (var entries) [some; var oacc]])
              else
              (* Capture the policy once per inner map. Each inner call
                 returns the accumulated fold for the next policy. *)
              let inner_walk =
                walk ixs iacc (fun token qty rest ->
                    prepend [var policy; var token; var qty] iacc (fun acc ->
                        app inner [var rest; acc]))
              in
              let loop = fresh cx "inner" in
              let v = fresh cx "accmid" in
              B.let_ sp loop (fix_app inner [ixs; iacc] inner_walk)
                (B.let_ sp v (app loop [var entries; var oacc])
                   (app outer [var tl; var v]))))
    in
    let outer_loop = fresh cx "outer" in
    seed (fun empty ->
        B.let_ sp outer_loop (fix_app outer [oxs; oacc] outer_walk)
          (B.let_ sp "cir_mint_flat" (app outer_loop [var policies; empty])
             (next ()))))

(** Pillar 1A demand-driven runtime prelude: bind each demanded
    combinator once around [rest] as a shared CPS lambda returning
    through an identity continuation. [cir_rt_lookup_map] returns the
    [TOption] [Data] value ([Constr 0 [v]] / [Constr 1 []]); Pillar 1D
    switches it to the native SOP option. *)
let bind_rt_prelude cx sp rest =
  let rest =
    if cx.rt_lookup then
      let pv = fresh cx "rtpairs" in
      let kv = fresh cx "rtkey" in
      let kret = fresh cx "kret" in
      let r = fresh cx "r" in
      let body =
        B.letcont sp kret [ r ]
          (B.halt sp (B.var sp r))
          (lookup_map cx sp pv (B.var sp kv)
             (fun vl -> constr_data cx sp 0 [ B.var sp vl ] kret)
             (fun () -> constr_data cx sp 1 [] kret))
      in
      B.let_ sp "cir_rt_lookup_map" (lam_wrap [ pv; kv ] body) rest
    else rest
  in
  let rest =
    if cx.rt_asset_qty then
      let vv = fresh cx "rtval" in
      let pv = fresh cx "rtpol" in
      let tv = fresh cx "rttok" in
      let kret = fresh cx "kret" in
      let r = fresh cx "r" in
      let body =
        B.letcont sp kret [ r ]
          (B.halt sp (B.var sp r))
          (with_asset_qty cx sp vv (B.var sp pv) (B.var sp tv) kret)
      in
      B.let_ sp "cir_rt_asset_qty" (lam_wrap [ vv; pv; tv ] body) rest
    else rest
  in
  let rest =
    if cx.rt_pays then
      let av = fresh cx "rtaddr" in
      let tv = fresh cx "rttag" in
      let wv = fresh cx "rtwho" in
      let kret = fresh cx "kret" in
      let r = fresh cx "r" in
      let body =
        B.letcont sp kret [ r ]
          (B.halt sp (B.var sp r))
          (lower_pays cx sp av (B.var sp tv) wv kret)
      in
      B.let_ sp "cir_rt_pays" (lam_wrap [ av; tv; wv ] body) rest
    else rest
  in
  rest

(** Bind [cir_datum_raw] from ScriptInfo field 1 ([Just datum]);
    shared by the global preamble and sunk per-arm binds. *)
let bind_datum_cell cx sp cell inner =
  if cx.elide_user_arity then
    (* Unchecked payload shape: no tag/arity check on the Maybe cell;
       a Nothing cell has no fields, so the head case traps (reject). *)
    ledger_fields cx sp (B.var sp cell) (fun dmfields ->
      take_fields cx sp dmfields 1 false (function
        | [d] -> B.let_ sp "cir_datum_raw" (B.var sp d) inner
        | _ -> fail_l sp "CIR-E-LOWER" "datum field drift"))
  else
    split_constr cx sp (B.var sp cell) 0 "cir: missing datum" (fun dmfields ->
      take_fields cx sp dmfields 1 true (function
        | [d] -> B.let_ sp "cir_datum_raw" (B.var sp d) inner
        | _ -> fail_l sp "CIR-E-LOWER" "datum field drift"))

let bind_datum_raw cx sp inner =
  nth_of cx sp "cir_si_fields" 1 "cir_datum_maybe" (fun () ->
    bind_datum_cell cx sp "cir_datum_maybe" inner)

(** Bind the requested normalized fence sides from [cir_tx_7]. *)
let bind_range_sides cx sp need_lo need_hi inner =
  let interval_fields next =
    if cx.elide_ledger_arity then
      ledger_fields cx sp (B.var sp "cir_tx_7") next
    else
      split_constr cx sp (B.var sp "cir_tx_7") 0 "cir: bad interval" next
  in
  interval_fields
    (fun bounds ->
      take_fields cx sp bounds 2 (not cx.elide_ledger_arity) (fun taken ->
          match taken with
          | [ lb; ub ] ->
              let inner =
                if need_hi then
                  bind_fence_side cx sp ~lower:false ub "cir_hi_fin"
                    "cir_hi" inner
                else inner
              in
              if need_lo then
                bind_fence_side cx sp ~lower:true lb "cir_lo_fin"
                  "cir_lo" inner
              else inner
          | _ -> fail_l sp "CIR-E-LOWER" "interval drift"))

(** Pillar 1C branch-dominator sinking: wrap an arm body term with
    the ledger binds that were sunk from the global preamble and
    that this arm needs. *)
let apply_sunk_binds cx sp arm_nd inner =
  let t = ref inner in
  let wrap f = t := f !t in
  if cx.sunk.n_datum && arm_nd.n_datum then
    wrap (fun body -> bind_datum_raw cx sp body);
  if cx.sunk.n_mintflat && arm_nd.n_mintflat then
    wrap (fun body -> bind_mint_flat cx sp (fun () -> body));
  let maybe_list flag idx name =
    if flag then
      wrap (fun body -> bind_list_of cx sp (tx_field_var idx) name (fun () -> body))
  in
  maybe_list (cx.sunk.n_certs && arm_nd.n_certs) 5 "cir_certs";
  maybe_list (cx.sunk.n_props && arm_nd.n_props) 13 "cir_proposals";
  maybe_list (cx.sunk.n_signatories && arm_nd.n_signatories) 8 "cir_signatories";
  maybe_list (cx.sunk.n_refinputs && arm_nd.n_refinputs) 1 "cir_refinputs";
  maybe_list (cx.sunk.n_outputs && arm_nd.n_outputs) 2 "cir_outputs";
  maybe_list (cx.sunk.n_inputs && arm_nd.n_inputs) 0 "cir_inputs";
  let need_lo = cx.sunk.n_lo && arm_nd.n_lo in
  let need_hi = cx.sunk.n_hi && arm_nd.n_hi in
  if need_lo || need_hi then
    wrap (fun body -> bind_range_sides cx sp need_lo need_hi body);
  !t

(** Selected indices are strictly increasing. A one-arm cons case both
    requires the selected cell and returns the suffix for the next skip.
    No later field is inspected until the current match has succeeded.
    A single immediately unwrapped list has no suffix consumer, and
    headList can feed unListData directly without two lambda binders.
    Keep the explicit projections on the labelled path too. *)
let bind_txinfo_fields_incremental cx sp ~single_list idxs body =
  let advance cur delta next =
    if delta <= 0 then next cur
    else if delta = 1 then
      bind_prim cx sp C.PTailList [ B.var sp cur ] (fresh cx "tl")
        (fun tl -> next tl)
    else if delta = 2 then
      bind_prim cx sp C.PTailList [ B.var sp cur ] (fresh cx "tl")
        (fun tl ->
          bind_prim cx sp C.PTailList [ B.var sp tl ] (fresh cx "tl2")
            (fun tl2 -> next tl2))
    else
      bind_prim cx sp C.PDropList [ B.int sp delta; B.var sp cur ]
        (fresh cx "dropped") (fun tl -> next tl)
  in
  let rec go cur cur_idx = function
    | [] -> body
    | idx :: rest ->
        advance cur (idx - cur_idx) (fun lst ->
            if cx.debug_labels || single_list then
              bind_prim cx sp C.PHeadList [ B.var sp lst ]
                (tx_field_var idx) (fun _ -> go lst idx rest)
            else
              let tl = fresh cx "txtl" in
              B.case_ sp (B.var sp lst)
                [lam_wrap [tx_field_var idx; tl] (go tl (idx + 1) rest)])
  in
  go "cir_txinfo_fields" 0 idxs

(** Wrap [body] with the decode-once preamble. [nd] is the global
    (post-sinking) needs; [nd_all] drives raw TxInfo projection. *)
(* CABOL's check classes apply at the ledger boundary. Keep this separate
   from user Data decoding: an unchecked ledger never exempts a datum. *)
module PP = Cabol_common.Purpose_payload
module Checks = Cabol_common.Check_policy

let purpose_spec = function
  | SC.Spending -> PP.spec PP.Spending
  | SC.Minting -> PP.spec PP.Minting
  | SC.Rewarding -> PP.spec PP.Rewarding
  | SC.Certifying -> PP.spec PP.Certifying
  | SC.Voting -> PP.spec PP.Voting
  | SC.Proposing -> PP.spec PP.Proposing

let split_ledger cx sp check_tag data tag msg next =
  if check_tag then split_constr ~ledger:true cx sp data tag msg next
  else
    bind_prim cx sp C.PUnConstrData [data] (fresh cx "pair") (fun pair ->
      bind_prim cx sp C.PSndPair [B.var sp pair] (fresh cx "fields") next)

(** Physical shapes declared by CABOL LINKAGE. A missing child check
    still occupies its position in a tagged record. *)
type data_shape =
  | Scalar of Cardano_ir.ty
  | Record of int * data_shape option list
  | Optional of data_shape
  | Items of int option * data_shape
  | Cardinality of { minimum : int; maximum : int; is_map : bool; at : Cardano_ir.span }
  | Time_range

type cabol_layout = {
  entry : Cardano_ir.span;
  tx_fields : (int * data_shape) list;
  redeemer_shape : data_shape option;
  info_fields : (int * data_shape) list;
}

(* Force schema checks before the user body, even when the user ignores
   a field. Use the same decoder and list representation as projections. *)
let rec check_shape cx sp shape value next =
  let msg = "cir: invalid LINKAGE field" in
  match shape with
  | Cardinality {minimum; maximum; is_map; at = sp} ->
      (* Check the spine only. DropList stops at the end and never decodes
         a head. In particular an overlong input cannot force an unbounded
         traversal before failing, even when the procedure reads the count. *)
      let unwrap = if is_map then C.PUnMapData else C.PUnListData in
      bind_prim cx sp unwrap [B.var sp value] (fresh cx "table") (fun xs ->
        let drop n use =
          if n = 0 then use xs else
          bind_prim cx sp C.PDropList [B.int sp n; B.var sp xs]
            (fresh cx "suffix") use in
        let upper () = drop maximum (fun rest -> require_empty cx sp rest msg next) in
        if minimum = 0 then upper ()
        else drop (minimum - 1) (fun rest ->
          bind_prim cx sp C.PNullList [B.var sp rest] (fresh cx "short")
            (fun short -> B.if_ sp (B.var sp short) (cerr cx sp msg) (upper ()))))
  | Scalar ty ->
      let k = fresh cx "checked" in
      B.letcont sp k [fresh cx "decoded"] next (decode_as cx sp ty value k)
  | Record (tag, children) ->
      split_constr cx sp (B.var sp value) tag msg (fun fs ->
        take_fields cx sp fs (List.length children) true (fun values ->
          List.fold_right2 (fun child v body ->
            match child with
            | None -> body
            | Some field -> check_shape cx sp field v body) children values next))
  | Optional item ->
      with_constr_parts cx sp (B.var sp value) (fun tag fs ->
        let some = take_fields cx sp fs 1 true (function
          | [v] -> check_shape cx sp item v (B.unit sp)
          | _ -> fail_l sp "CIR-E-LOWER" "optional field drift") in
        let none = require_empty cx sp fs msg (B.unit sp) in
        let guard =
          if not (cx.guard_unwraps || cx.debug_labels) then
            B.case_ sp (B.var sp tag) [some; none]
          else bind_prim cx sp C.PEq [B.var sp tag; B.int sp 0] (fresh cx "just")
            (fun just -> B.if_ sp (B.var sp just) some
              (bind_prim cx sp C.PEq [B.var sp tag; B.int sp 1] (fresh cx "nothing")
                (fun nil -> B.if_ sp (B.var sp nil) none (cerr cx sp msg))))
        in
        B.let_ sp (fresh cx "checked") guard next)
  | Items (length, item) ->
      expect_kind cx sp (B.var sp value) 2 msg (fun () ->
        bind_prim cx sp C.PUnListData [B.var sp value] (fresh cx "items")
          (fun xs ->
            let self = fresh cx "check_items" and rest = fresh cx "rest" in
            let hd = fresh cx "item" and tl = fresh cx "tail" in
            let params, args, done_, step =
              match length with
              | None ->
                  [rest], [B.var sp xs], B.unit sp,
                  C.TApp (B.var sp self, [B.var sp tl])
              | Some n ->
                  let remaining = fresh cx "remaining" in
                  let at_end =
                    bind_prim cx sp C.PEq [B.var sp remaining; B.int sp 0]
                      (fresh cx "exact") (fun ok ->
                        B.if_ sp (B.var sp ok) (B.unit sp) (cerr cx sp msg)) in
                  let step =
                    bind_prim cx sp C.PSub [B.var sp remaining; B.int sp 1]
                      (fresh cx "left") (fun left ->
                        C.TApp (B.var sp self, [B.var sp tl; B.var sp left])) in
                  [rest; remaining], [B.var sp xs; B.int sp n], at_end, step
            in
            let cons = lam_wrap [hd; tl] (check_shape cx sp item hd step) in
            let loop = fix_app self params
              (B.case_ sp (B.var sp rest) [cons; done_]) in
            (* Empty and singleton primitive lists need no fixed point.
               Keep one structural loop for all longer tails. *)
            let checked = match length, item with
              | None, Scalar _ when not (cx.debug_labels || cx.guard_unwraps) ->
                  let first = fresh cx "first" and more = fresh cx "more" in
                  let nonempty = lam_wrap [fresh cx "head"; fresh cx "tail"]
                    (C.TApp (loop, [B.var sp more])) in
                  let tail = B.case_ sp (B.var sp more) [nonempty; B.unit sp] in
                  let cons = lam_wrap [first; more] (check_shape cx sp item first tail) in
                  B.case_ sp (B.var sp xs) [cons; B.unit sp]
              | _ -> C.TApp (loop, args) in
            B.let_ sp (fresh cx "checked") checked next))
  | Time_range ->
      (* The declared interval promises the lower bound. The upper
         bound is decoded separately only for an actual upper read. *)
      split_constr cx sp (B.var sp value) 0 msg (fun fs ->
        take_fields cx sp fs 2 true (function
          | [lo; _] -> bind_fence_side cx sp ~lower:true lo
              (fresh cx "finite") (fresh cx "time") next
          | _ -> fail_l sp "CIR-E-LOWER" "interval field drift"))

let check_layout cx sp nd layout body =
  let tx_fields = List.filter (function
    | 7, Time_range when nd.n_lo -> false
    | _ -> true) layout.tx_fields in
  let body = List.fold_right (fun (index, shape) inner ->
    check_shape cx sp shape (tx_field_var index) inner) tx_fields body in
  let body = match layout.redeemer_shape with
    | None -> body
    | Some shape -> check_shape cx sp shape "cir_redeemer_raw" body
  in
  body

let cabol_scriptinfo cx sp (policy : Checks.t) nd purpose layout body =
  let spec = purpose_spec purpose in
  let exact = policy.ledger_context && policy.scriptinfo_payload in
  let msg = "cir: invalid ScriptInfo payload" in
  let declared = match layout with None -> [] | Some l -> l.info_fields in
  (* A declared OPTIONAL field checks both Maybe tags and the exact
     arity of each arm, as well as the payload on the Just arm. *)
  let check_declared = policy.field_kinds && policy.ledger_context in
  let validates_maybe = check_declared && List.exists (function
    | 1, Optional _ -> true | _ -> false) declared in
  let kind k v next =
    let op, index = match k with
      | PP.Data_constr -> C.PUnConstrData, 0
      | PP.Data_map -> C.PUnMapData, 1
      | PP.Data_list -> C.PUnListData, 2
      | PP.Data_int -> C.PUnIData, 3
      | PP.Data_bytes -> C.PUnBData, 4
    in
    if not policy.field_kinds then next
    else if policy.d2 || not policy.fault_guards then
      probe_kind cx sp (B.var sp v) op index msg (fun () -> next)
    else guard_kind cx sp (B.var sp v) index msg (fun () -> next)
  in
  let unpair v f =
    let open_data () =
      bind_prim cx sp C.PUnConstrData [B.var sp v] (fresh cx "pair") (fun pair ->
        bind_prim cx sp C.PFstPair [B.var sp pair] (fresh cx "tag") (f pair))
    in
    if cx.guard_unwraps then guard_kind cx sp (B.var sp v) 0 msg open_data
    else open_data ()
  in
  let bound v limit next =
    unpair v (fun pair tag ->
      bind_prim cx sp C.PLt [B.var sp tag; B.int sp limit] (fresh cx "valid")
        (fun valid -> B.if_ sp (B.var sp valid) (next pair) (cerr cx sp msg)))
  in
  let credential v next =
    bound v (List.length PP.credential_tags) (fun pair ->
      bind_prim cx sp C.PSndPair [B.var sp pair] (fresh cx "fields") (fun fs ->
        take_fields cx sp fs PP.credential_arity true (fun vs ->
          kind PP.credential_field_kind (List.hd vs) next)))
  in
  let maybe_datum v next =
    (* Readers already require Just and decode the user value below. An
       ignorer still requires a well-formed Maybe, including Nothing. *)
    if nd.n_datum || validates_maybe || not exact then next
    else
      unpair v (fun pair tag ->
        bind_prim cx sp C.PSndPair [B.var sp pair] (fresh cx "fields") (fun fs ->
          (* A strict let forces the guard once. Jumping to the same
             continuation from both arms duplicated the entire validator
             at O0, including user calls and their source locations. *)
          let arm n = check_arity cx sp fs n true msg (fun () -> B.unit sp) in
          B.let_ sp (fresh cx "valid_maybe")
            (if cx.guard_unwraps then
               bind_prim cx sp C.PEq [B.var sp tag; B.int sp 0] (fresh cx "just")
                 (fun just -> B.if_ sp (B.var sp just) (arm PP.maybe_just_arity)
                   (bind_prim cx sp C.PEq [B.var sp tag; B.int sp 1] (fresh cx "none")
                     (fun nil -> B.if_ sp (B.var sp nil) (arm PP.maybe_nothing_arity) (cerr cx sp msg))))
             else B.case_ sp (B.var sp tag) [arm PP.maybe_just_arity; arm PP.maybe_nothing_arity])
            next))
  in
  let field (f : PP.field) v next =
    match f.nested with
    | Some PP.Maybe_datum -> maybe_datum v next
    | None -> if exact then kind f.kind v next else next
    | Some _ when not policy.payload_shape || not policy.scriptinfo_payload -> next
    | Some PP.Txoutref when not policy.txoutref_walk -> next
    | Some _ when not policy.ledger_context -> next
    | Some PP.Txoutref ->
        split_constr cx sp (B.var sp v) PP.txoutref_tag msg (fun fs ->
          take_fields cx sp fs PP.txoutref_arity true (fun vs ->
            List.fold_right2 kind PP.txoutref_field_kinds vs next))
    | Some PP.Credential -> credential v next
    | Some PP.Voter -> bound v PP.voter_tag_bound (fun _ -> next)
    | Some PP.Txcert -> bound v PP.txcert_tag_bound (fun _ -> next)
    | Some PP.Gov_action -> bound v PP.gov_action_tag_bound (fun _ -> next)
    | Some PP.Proposal_procedure ->
        split_constr cx sp (B.var sp v) PP.proposal_procedure_tag msg (fun fs ->
          take_fields cx sp fs PP.proposal_procedure_arity true (function
            | [deposit; addr; action] ->
                kind PP.proposal_deposit_kind deposit
                  (credential addr (bound action PP.gov_action_tag_bound (fun _ -> next)))
            | _ -> fail_l sp "CIR-E-LOWER" "proposal field drift"))
  in
  split_ledger cx sp (policy.purpose && policy.purpose_tag)
    (B.var sp "cir_scriptinfo") spec.tag "cir: wrong purpose" (fun fs ->
      take_fields cx sp fs (List.length spec.fields) exact (fun vs ->
        let first = B.var sp (List.hd vs) in
        (* Reuse the cells from the exact ScriptInfo walk. The ledger
           decoder already validates a standard TxOutRef, including both
           scalar kinds. Keep stricter user declarations independent. *)
        let implied = function
          | 0, Record (tag, [Some (Scalar IR.TBytes); Some (Scalar IR.TInt)]) ->
              purpose = SC.Spending && tag = PP.txoutref_tag &&
              policy.payload_shape && policy.ledger_context &&
              policy.txoutref_walk && policy.field_kinds
          | _ -> false
        in
        let body = if check_declared then
            List.fold_right (fun ((idx, shape) as entry) inner ->
              if implied entry then inner
              else match List.nth_opt vs idx with
                | Some v -> check_shape cx sp shape v inner
                | None -> cerr cx sp msg) declared body
          else body in
        let body = if nd.n_datum then
            match List.nth_opt vs 1 with
            | Some cell -> bind_datum_cell cx sp cell body
            | None -> cerr cx sp msg
          else body in
        let body = if nd.n_ownref then B.let_ sp "cir_ownref" first body else body in
        List.fold_right2 field spec.fields vs
          (B.let_ sp "cir_si_fields" (B.var sp fs)
             (B.let_ sp "cir_subject" first body))))

let with_preamble ?cabol_checks ?cabol_layout ~context_free cx sp nd nd_all body =
  let strict = match cabol_checks with
    | None -> true
    | Some (p : Checks.t) -> p.ledger_context && p.txinfo_arity in
  (* Keep the layout plan for compact TxInfo projection/sharing even
     when its schema checks are elided; [check_declared] gates only
     the forced schema walks (check_layout / declared ScriptInfo
     shapes), preserving the all-on bytes exactly. *)
  let layout = match cabol_checks, cabol_layout with
    | Some _, Some plan -> Some plan
    | _ -> None in
  let check_declared = match cabol_checks with
    | Some (p : Checks.t) -> p.field_kinds && p.ledger_context
    | None -> false in
  let check_tx = Option.is_some cabol_checks in
  (* The incremental raw-field walk below starts from
     [cir_txinfo_fields]; keep the TxInfo split that binds it whenever
     that walk will run, even if [strict] is off and no TxInfo field is
     needed globally (a layout-only field, e.g. CU-055 signatories). *)
  let tx_field_idxs =
    match layout with
    | None -> fields_of_needs nd_all
    | Some plan ->
        List.sort_uniq compare
          (List.map fst plan.tx_fields @ fields_of_needs nd_all)
  in
  let need_tx =
    any_tx nd_all || (check_tx && strict) || tx_field_idxs <> []
  in
  let need_si = nd.n_scriptinfo || Option.is_some cabol_checks in
  let t = ref body in
  let wrap f = t := f !t in
  if not context_free then begin
  (* OCCURS is a language constraint, including in lenient mode. *)
  Option.iter (fun plan ->
    if check_declared then wrap (check_layout cx sp nd plan)
    else List.iter (function
      | index, (Cardinality _ as shape) ->
          wrap (check_shape cx sp shape (tx_field_var index))
      | _ -> ()) (List.rev plan.tx_fields)) layout;
  (match cabol_checks, cx.prog.IR.purpose with
  | Some policy, Some purpose -> wrap (cabol_scriptinfo cx sp policy nd purpose layout)
  | Some policy, None ->
      if nd.n_scriptinfo then
        wrap (fun inner -> B.let_ sp "cir_subject" (B.var sp "cir_scriptinfo") inner);
      if policy.ledger_context then
        wrap (fun inner -> probe_kind cx sp (B.var sp "cir_scriptinfo")
          C.PUnConstrData 0 "cir: bad ScriptInfo" (fun () -> inner))
  | None, _ ->
      (* Bind the subject, own reference and datum from the same exact
         ScriptInfo match. Sunk readers can still use cir_si_fields. *)
      if nd.n_scriptinfo then
        match cx.prog.IR.purpose with
        | None ->
            wrap (fun inner ->
                B.let_ sp "cir_subject" (B.var sp "cir_scriptinfo") inner)
        | Some p ->
            let arity = List.length (purpose_spec p).fields in
            wrap (fun inner ->
              split_constr cx sp (B.var sp "cir_scriptinfo")
                (SC.script_info_tag p) "cir: wrong purpose" (fun fs ->
                  take_fields ~arity_error:"cir: bad purpose payload" cx sp fs arity true (fun cells ->
                    let first = B.var sp (List.hd cells) in
                    let inner =
                      if not nd.n_datum then inner else
                        match List.nth_opt cells 1 with
                        | Some cell -> bind_datum_cell cx sp cell inner
                        | None -> cerr cx sp "cir: missing datum"
                    in
                    let inner = if nd.n_ownref then
                      B.let_ sp "cir_ownref" first inner else inner in
                    B.let_ sp "cir_si_fields" (B.var sp fs)
                      (B.let_ sp "cir_subject" first inner)))));
  (* Mint flattening (needs cir_tx_4). *)
  if nd.n_mintflat then
    wrap (fun inner -> bind_mint_flat cx sp (fun () -> inner));
  (* Unlisted loop collections (need their tx fields). *)
  let lists =
    [ nd.n_certs, 5, "cir_certs"; nd.n_props, 13, "cir_proposals";
      nd.n_signatories, 8, "cir_signatories"; nd.n_refinputs, 1, "cir_refinputs";
      nd.n_outputs, 2, "cir_outputs"; nd.n_inputs, 0, "cir_inputs" ]
  in
  List.iter (fun (flag, idx, name) ->
    if flag then
      wrap (fun inner ->
          bind_list_of cx sp (tx_field_var idx) name (fun () -> inner))) lists;
  (* Normalized validity-range bounds (need cir_tx_7), bound once. *)
  (if nd.n_lo || nd.n_hi then
     wrap (fun inner -> bind_range_sides cx sp nd.n_lo nd.n_hi inner));
  (* Raw tx field Datas: one incremental spine walk (Pillar 1C). *)
  (let idxs = tx_field_idxs in
   let single_list = match idxs with
     | [i] -> List.exists (fun (needed, j, _) -> needed && i = j) lists
     | _ -> false in
   if idxs <> [] then
     wrap (fun inner -> bind_txinfo_fields_incremental cx sp ~single_list idxs inner));
  (* TxInfo split (needs txinfo). *)
  if need_tx then
    wrap (fun inner ->
        split_ledger cx sp strict (B.var sp "cir_txinfo") PP.txinfo_tag "cir: bad TxInfo"
          (fun txfields ->
            let bind () = B.let_ sp "cir_txinfo_fields" (B.var sp txfields) inner in
            if check_tx && strict then
              check_arity cx sp txfields PP.txinfo_arity strict
                "cir: bad TxInfo arity" bind
            else bind ()));
  (* ScriptContext triple (always needed: redeemer/scriptinfo/txinfo). *)
  wrap (fun inner ->
      split_ledger cx sp strict (B.var sp "cir_ctx") PP.script_context_tag "cir: bad ScriptContext"
        (fun ctxfields ->
          take_fields cx sp ctxfields PP.script_context_arity strict (fun taken ->
              match taken with
              | [ txinfo; redeemer; scriptinfo ] ->
                  let inner =
                    if need_si then
                      B.let_ sp "cir_scriptinfo" (B.var sp scriptinfo) inner
                    else inner
                  in
                  let inner =
                    if nd.n_redeemer || Option.fold ~none:false
                         ~some:(fun l -> Option.is_some l.redeemer_shape) layout then
                      B.let_ sp "cir_redeemer_raw" (B.var sp redeemer) inner
                    else inner
                  in
                  let inner =
                    if need_tx || nd.n_scriptinfo then
                      B.let_ sp "cir_txinfo" (B.var sp txinfo) inner
                    else inner
                  in
                  inner
              | _ -> fail_l sp "CIR-E-LOWER" "context shape drift")));
  end;
  (* Typed script params: decode each raw leading binder once, outermost
     (fail closed before any ledger view is touched). *)
  List.iter
    (fun (name, ty) ->
      match List.assoc_opt name cx.penv with
      | Some (_, _, cv, _) ->
          wrap (fun inner ->
              let kd = fresh cx "kd" in
              let dv = fresh cx "dv" in
              B.letcont sp kd [ dv ]
                (B.let_ sp cv (B.var sp dv) inner)
                (decode_as cx sp ty name kd))
      | None -> fail_l sp "CIR-E-LOWER" "script param drift")
    (List.rev cx.prog.IR.script_params);
  !t

(* ------------------------------------------------------------------ *)
(* Top-level expression dispatch and program assembly.                 *)
(* ------------------------------------------------------------------ *)

(** Pillar 1E: does [e]'s lowering jump to its continuation normally
    more than once (so a plain [letcont] pass-through would duplicate
    the continuation body's sharing)? Multi-jump forms keep the join
    path in [lower_to_var]; everything else passes [k] straight
    through. [ECall] looks through inlining; shared calls are a
    single application. *)
let rec may_multi_jump cx e =
  match e with
  | IR.EIf _ | IR.EMatchVariant _ | IR.EDispatch _ | IR.EFence _ -> true
  | IR.EBinop ((IR.And | IR.Or | IR.Neq), _, _, _) -> true
  | IR.EMapLookup _ | IR.ETxDatumLookup _ | IR.ETxRedeemerLookup _ -> true
  | IR.EListMem _ | IR.EFindUnique _ -> true
  | IR.EMatchList _ | IR.EListAt _ | IR.EMapAt _ | IR.EFoldTree _ -> true
  | IR.EUnop (IR.DecodeData IR.TBool, _, _) when not cx.debug_labels -> true
  | IR.EUnop (IR.EncodeData (IR.TVariant { arms; _ }), _, _) ->
      List.length arms > 1
  | IR.EUnop (IR.EncodeData (IR.TOption _), _, _) -> true
  | IR.EValueQty _ | IR.EValueLovelace _ | IR.EMintQty _ | IR.EWithdrawOf _ ->
      true
  | IR.ETxOutProj
      ((IR.OutPaysPkh _ | IR.OutPaysScript _ | IR.OutLovelace | IR.OutAsset _),
       _, _) ->
      true
  | IR.ETxInProj (IR.InTxOut _, _, _) -> true
  | IR.ELet (_, _, b, body, _) ->
      may_multi_jump cx b || may_multi_jump cx body
  | IR.ECall (f, args, _) ->
      List.exists (may_multi_jump cx) args
      || (match plan_of cx f with
          | Some ({ fp_shared = true; _ } : fn_plan) -> false
          | _ -> (
              match IR.find_fn cx.prog f with
              | Some decl -> may_multi_jump cx decl.IR.fn_body
              | None -> true))
  | _ -> false


let rec lower_expr cx env e k =
  let e =
    if cx.debug_labels then e else
    Option.value ~default:e
      (Cardano_ir_scans.reuse_policy ~mentions:expr_mentions_var
         ~fresh:(fun () -> fresh cx "tokens") e)
  in
  let sp = IR.span_of_expr e in
  match e with
  | IR.EInt (z, _) -> B.cont_app sp k [ B.integer sp z ]
  | IR.EBytes (b, _) -> B.cont_app sp k [ B.value sp (C.VByteString b) ]
  | IR.EBool (b, _) -> B.cont_app sp k [ B.bool sp b ]
  | IR.EUnit _ -> B.cont_app sp k [ B.unit sp ]
  | IR.EVar (x, _) -> B.cont_app sp k [ B.var sp (lookup_var cx sp env x) ]
  | IR.ELet (x, _, (IR.EListNil _ | IR.EUnop (IR.ListData, IR.EListNil _, _)), body, _)
    when not (expr_mentions_var x body) ->
      (* Only the empty literal is total. A general list expression
         may reject even if its result is overwritten before use. *)
      lower_expr cx env body k
  | IR.ELet (x, _, IR.EProject (IR.EVar (r, _), _, _),
             IR.ELet (_, _, IR.EProject (IR.EVar (r2, _), _, _), _, _), _)
    when r <> x && r = r2 &&
         (match List.assoc_opt r env with
          | Some (IR.TRecord _, Rep_sop, _, []) -> true
          | _ -> false) ->
      (* A chain of projections from a native record can bind the
         fields in one Case. A separate Case per projection nests an
         entire arity of lambdas around every subsequent binding. *)
      let fields, rv = match List.assoc r env with
        | IR.TRecord { fields; _ }, _, rv, _ -> fields, rv
        | _ -> assert false
      in
      let vars = List.map (fun _ -> fresh cx "sf") fields in
      let rec bind env = function
        | IR.ELet (y, ty, IR.EProject (IR.EVar (v, _), i, _), rest, at)
          when v = r ->
            let cv = user_var cx at y in
            let env' = (y, (ty, sop_binder_rep ty, cv, [])) :: env in
            B.let_ at cv (B.var at (List.nth vars i))
              (if y = r then lower_expr cx env' rest k else bind env' rest)
        | rest -> lower_expr cx env rest k
      in
      B.case_ sp (B.var sp rv) [ lam_wrap vars (bind env e) ]
  | IR.ELet (x, ty, bound, body, _) ->
      (match known_record env bound with
       | Some (raw, fields) ->
           let cv = user_var cx sp x in
           let env' = (x, (ty, Rep_data, cv, fields)) :: env in
           let term = lower_expr cx env' body k in
           let module Opt = Cabol_cps.Optimize in
           if Opt.SSet.mem cv (Opt.free_vars_cps term) then
             B.let_ sp cv (B.var sp raw) term
           else term
       | None ->
          (* Unchecked single-use decode let: inline a primitive
             decode-bound binder mentioned exactly once, dropping
             the let layer (and its lam) around the use. The decode
             trap moves to the use site, part of the elided
             field-kind checking in unchecked builds. *)
          let inlined =
            if cx.elide_field_kinds && is_prim_ty ty then
              let decode_form =
                match bound with
                | IR.EUnop ((IR.UnBData | IR.DecodeData _), _, _) -> true
                | IR.EProject (r, i, _) ->
                    let src =
                      match r with
                      | IR.EVar (rv, _) -> Some rv
                      | IR.EUnop (IR.DecodeData _, IR.EVar (rv, _), _) ->
                          Some rv
                      | _ -> None
                    in
                    (match src with
                     | Some rv ->
                         split_field env rv i <> None
                         && (match List.assoc_opt rv env with
                             | Some (_, Rep_data, _, _) -> true
                             | _ -> false)
                     | None -> false)
                | _ -> false
              in
              if decode_form && count_mentions_opt x body = Some 1 then
                subst_once_opt x bound (bound_free_vars bound) [] body
              else None
            else None
          in
          (match inlined with
           | Some body' -> lower_expr cx env body' k
           | None ->
          let cv = user_var cx sp x in
          let brep = rep_of_expr cx env bound in
          (* A bytes-like binder decoded from a known wire cell keeps
             the cell as its sole split, so unchecked [Eq] on the
             binder compares cells with [equalsData] (see
             [bytes_data_cell]). *)
          let alias_splits =
            if cx.elide_field_kinds && IR.is_bytes_like ty then
              match bound with
              | IR.EProject (r, i, _) ->
                  (* Field of a Rep_data variable, or of a decoded
                     element whose variable carries the cells. *)
                  let src =
                    match r with
                    | IR.EVar (rv, _) -> Some rv
                    | IR.EUnop (IR.DecodeData _, IR.EVar (rv, _), _) ->
                        Some rv
                    | _ -> None
                  in
                  (match src with
                   | Some rv
                     when (match List.assoc_opt rv env with
                           | Some (_, Rep_data, _, _) -> true
                           | _ -> false) -> (
                       match split_field env rv i with
                       | Some cell -> [cell]
                       | None -> [])
                   | _ -> [])
              | IR.EUnop ((IR.UnBData | IR.DecodeData _), a, _) -> (
                  match bytes_data_cell cx env a with
                  | Some cell -> [cell]
                  | None -> [])
              | _ -> []
            else []
          in
          let env1 = (x, (ty, brep, cv, alias_splits)) :: env in
          (* Projected [Rep_data] record at this binding: its split
             below ([record_fields] tag check + [take_fields] arity)
             subsumes a [decode_as] [TRecord] check on a bound that
             directly decodes wire Data ([EDatum]/[ERedeemer]/
             [DecodeData] of the same tag/fields/arity). Lower such a
             bound raw (the Data operand itself) so the constructor
             is split once, not twice; the tag and arity verdicts are
             exactly the split's. *)
          let projected_record =
            if cx.compact_guards && not cx.debug_labels
               && expr_projects_on x body && brep = Rep_data then
              match ty with
              | IR.TRecord { constr_tag = ctag; fields = rfields; arity; _ } ->
                  Some (ctag, rfields, arity)
              | _ -> None
            else None
          in
          let same_record_shape (btrec : IR.ty) =
            match (projected_record, btrec) with
            | Some (ctag, rfields, arity),
              IR.TRecord { constr_tag = btag; fields = bfields; arity = barr; _ } ->
                btag = ctag && bfields = rfields && barr = arity
            | _ -> false
          in
          let raw_decode =
            match (projected_record, bound) with
            | Some _, IR.EDatum (bty, _) when same_record_shape bty ->
                Some "cir_datum_raw"
            | Some _, IR.ERedeemer (bty, _) when same_record_shape bty ->
                Some "cir_redeemer_raw"
            | _ -> None
          in
          let raw_decode_data_arg =
            match (projected_record, bound) with
            | Some _,
              IR.EUnop (IR.DecodeData bty, arg, _)
              when same_record_shape bty ->
                Some arg
            | _ -> None
          in
          let body_term =
            (let projects = expr_projects_on x body in
             (* Pillar 1C split cache: split a projected record/tuple
                once at its binding; projections reuse [x#i] fields. *)
             let add_fields env_acc fvs _ftys =
               (* B8: splits ride on [x]'s own env entry. *)
               (x, (ty, brep, cv, fvs)) :: env_acc
             in
             match (projects && brep = Rep_data, ty) with
             | true, IR.TRecord { constr_tag = ctag; fields = rfields; arity; _ } ->
                 record_fields cx sp (B.var sp cv) ctag
                   "cir: bad record split" (fun fields_var ->
                     (* A skipped [decode_as] was the arity check that
                        fired first; keep its reject label. *)
                     let arity_error =
                       if raw_decode <> None || raw_decode_data_arg <> None then
                         "cir: bad record arity"
                       else "cir: exact arity mismatch (non-null tail)"
                     in
                     take_fields ~arity_error cx sp fields_var
                       (List.length rfields)
                       ((arity = IR.Exact_arity) && not cx.elide_user_arity)
                       (fun fvs ->
                         lower_expr cx
                           (add_fields env1 fvs (List.map snd rfields))
                           body k))
             | true, IR.TTuple ts ->
                 bind_prim cx sp C.PUnListData [ B.var sp cv ]
                   (fresh cx "xs") (fun xs ->
                     take_fields cx sp xs (List.length ts)
                       (not cx.elide_user_arity) (fun fvs ->
                         lower_expr cx (add_fields env1 fvs ts) body k))
             | _ ->
                 with_native_fields cx sp x ty brep cv projects env1
                   (fun env -> lower_expr cx env body k)) in
          (* Unchecked builds may skip evaluating a bytes decode
             whose native binder no remaining use reads (all uses
             went through the cached cell): the decode trap on a
             malformed cell is elided field-kind checking. *)
          let module Opt = Cabol_cps.Optimize in
          let dead_decode =
            cx.elide_field_kinds && IR.is_bytes_like ty
            && (match bound with
                | IR.EUnop ((IR.UnBData | IR.DecodeData _), _, _) -> true
                | IR.EProject (r, i, _) ->
                    let src =
                      match r with
                      | IR.EVar (rv, _) -> Some rv
                      | IR.EUnop (IR.DecodeData _, IR.EVar (rv, _), _) ->
                          Some rv
                      | _ -> None
                    in
                    (match src with
                     | Some rv -> split_field env rv i <> None
                     | None -> false)
                | _ -> false)
            && not (Opt.SSet.mem cv (Opt.free_vars_cps body_term))
          in
          if dead_decode then body_term
          else
            (match raw_decode with
             | Some rawv ->
                 (* Raw wire cell: the projected split below performs
                    the [decode_as] [TRecord] tag/arity check. *)
                 B.let_ sp cv (B.var sp rawv) body_term
             | None -> (
                 match raw_decode_data_arg with
                 | Some arg ->
                     (* [DecodeData] record: lower its operand (a
                        [Rep_sop] operand first encodes to canonical
                        Data, as in [decode_as_rep]) and let the
                        projected split check it. *)
                     lower_to_var cx env arg (fun av ->
                         if rep_of_expr cx env arg = Rep_sop then
                           let kd = fresh cx "kd" in
                           let dv = fresh cx "dv" in
                           B.letcont sp kd [ dv ]
                             (B.let_ sp cv (B.var sp dv) body_term)
                             (encode_as_rep cx sp (tyof cx env arg)
                                Rep_sop av kd)
                         else B.let_ sp cv (B.var sp av) body_term)
                 | None ->
                     lower_to_var cx env bound (fun bv ->
                         B.let_ sp cv (B.var sp bv) body_term)))))
  | IR.ECall (f, args, _) ->
      lower_call lower_expr lower_to_var cx env sp f args k
  | IR.EHalt (value, _) ->
      lower_to_var cx env value (fun v -> B.halt sp (B.var sp v))
  (* The strict CABOL Spending preamble has forced the exact Maybe
     tag and arity on this very cell. DecodeData for TOption is shallow
     and preserves its Data representation, so project the cell directly. *)
  | IR.EUnop (IR.DecodeData (IR.TOption { some_tag = 0; none_tag = 1; _ }),
              (IR.EScriptInfoArg (IR.SISpendingDatum, _) as a), _)
      when cx.checked_spending_datum -> lower_expr cx env a k
  | IR.EUnop (op, a, _) -> lower_unop lower_expr lower_to_var cx env sp op a k
  | IR.EBinop (op, a, b, _) ->
      lower_binop lower_expr lower_to_var cx env sp op a b k
  | IR.ETernop (op, a, b, c, _) ->
      lower_ternop lower_expr lower_to_var cx env sp op a b c k
  | IR.EIf (c, t, f, _) ->
      lower_if lower_expr lower_to_var cx env sp c t f k
  | IR.EMakeRecord (ty, fields, _) ->
      lower_make_record lower_expr lower_to_var cx env sp ty fields k
  | IR.EProject (r, i, _) ->
      lower_project lower_expr lower_to_var cx env sp r i k
  | IR.EMakeVariant (ty, tag, args, _) ->
      lower_make_variant lower_expr lower_to_var cx env sp ty tag args k
  | IR.EMatchVariant (s, arms, _) ->
      lower_match lower_expr lower_to_var cx env sp s arms k
  | IR.EDispatch (arms, _) ->
      lower_dispatch lower_expr lower_to_var cx env sp arms k
  | IR.EOwnTxOutRef _ -> B.cont_app sp k [ B.var sp "cir_ownref" ]
  | IR.EOwnScriptHash _ -> lower_own_script_hash cx sp k
  | IR.EDatum (ty, _) -> decode_as cx sp ty "cir_datum_raw" k
  | IR.ERedeemer (ty, _) -> decode_as cx sp ty "cir_redeemer_raw" k
  | IR.EScriptContext _ -> B.cont_app sp k [ B.var sp "cir_ctx" ]
  | IR.EScriptInfo _ -> B.cont_app sp k [ B.var sp "cir_scriptinfo" ]
  | IR.EScriptSubject _ -> B.cont_app sp k [ B.var sp "cir_subject" ]
  | IR.EScriptInfoArg (a, _) -> lower_scriptinfo_arg cx sp a k
  | IR.ETxFee _ -> lower_tx_fee cx sp k
  | IR.ETxId _ -> lower_tx_id cx sp k
  | IR.ETxDatumLookup (h, _) ->
      lower_tx_datum_lookup lower_expr lower_to_var cx env sp h k
  | IR.ETxRedeemerLookup (p, _) ->
      lower_tx_redeemer_lookup lower_expr lower_to_var cx env sp p k
  | IR.ETxCerts _ -> B.cont_app sp k [ B.var sp "cir_tx_5" ]
  | IR.ETxVotes _ -> B.cont_app sp k [ B.var sp "cir_tx_12" ]
  | IR.ETxProposals _ -> B.cont_app sp k [ B.var sp "cir_tx_13" ]
  | IR.ETxMintData _ -> B.cont_app sp k [ B.var sp "cir_tx_4" ]
  | IR.ETxInputs _ -> B.cont_app sp k [ B.var sp "cir_tx_0" ]
  | IR.ETxRefInputs _ -> B.cont_app sp k [ B.var sp "cir_tx_1" ]
  | IR.ETxOutputs _ -> B.cont_app sp k [ B.var sp "cir_tx_2" ]
  | IR.ETxWithdrawals _ -> B.cont_app sp k [ B.var sp "cir_tx_6" ]
  | IR.ETxSignatories _ -> B.cont_app sp k [ B.var sp "cir_tx_8" ]
  | IR.ETxRedeemers _ -> B.cont_app sp k [ B.var sp "cir_tx_9" ]
  | IR.ETxDatums _ -> B.cont_app sp k [ B.var sp "cir_tx_10" ]
  | IR.EListNil _ -> lower_list_nil cx sp k
  | IR.EListCons (hd, tl, _) -> (
      match literal_data_cells sp e with
      | Some cells -> lower_data_cells lower_to_var cx env sp cells k
      | None -> lower_list_cons lower_expr lower_to_var cx env sp hd tl k)
  | IR.EListRev (e, _) -> lower_list_rev lower_expr lower_to_var cx env sp e k
  | IR.EListAt (xs, idx, _) ->
      lower_list_at lower_expr lower_to_var cx env sp xs idx k
  | IR.EMapAt (m, idx, _) ->
      lower_map_at lower_expr lower_to_var cx env sp m idx k
  | IR.EMatchList (s, _) ->
      lower_match_list lower_expr lower_to_var cx env sp s k
  | IR.EFoldTree (s, _) ->
      lower_fold_tree lower_expr lower_to_var cx env sp s k
  | IR.EMapKeys (m, _) ->
      lower_map_keys lower_expr lower_to_var cx env sp m k
  | IR.EMapEntries (m, _) ->
      lower_map_entries lower_expr lower_to_var cx env sp m k
  | IR.EWithdrawOf (c, _) ->
      lower_withdraw_of lower_expr lower_to_var cx env sp c k
  | IR.EMintQty (a, b, _) ->
      lower_mint_qty lower_expr lower_to_var cx env sp a b k
  | IR.EListLen (e, _) -> lower_list_len lower_expr lower_to_var cx env sp e k
  | IR.EDataKind (e, _) -> lower_data_kind lower_expr lower_to_var cx env sp e k
  | IR.EListMem (a, b, _) ->
      lower_list_mem lower_expr lower_to_var cx env sp a b k
  | IR.EEndpoint (side, _) ->
      (* The preamble normalizes closure once for both fences and reads.
         Infinity is legal unless execution actually requests its value. *)
      let fin, value =
        match side with
        | `Lower -> "cir_lo_fin", "cir_lo"
        | `Upper -> "cir_hi_fin", "cir_hi"
      in
      B.if_ sp (B.var sp fin)
        (B.cont_app sp k [ B.var sp value ])
        (cerr cx sp "cir: expected finite validity bound")
  | IR.EValidTime _ -> B.cont_app sp k [ B.var sp "cir_tx_7" ]
  | IR.EFence (fence, d, _) ->
      lower_fence lower_expr lower_to_var cx env sp fence d k
  | IR.ETxOutProj (p, t, _) ->
      lower_txout_proj lower_expr lower_to_var cx env sp p t k
  | IR.ETxInProj (p, t, _) ->
      lower_txin_proj lower_expr lower_to_var cx env sp p t k
  | IR.EFold (s, _) ->
      (match
         if cx.unchecked_signers && not cx.debug_labels then
           match Cardano_ir_scans.signer_target
                   ~mentions:expr_mentions_var s with
           | Some target when IR.is_bytes_like (tyof cx env target) ->
               Some target
           | _ -> None
         else None
       with
       | Some target ->
           signer_fold_unchecked lower_to_var cx env sp target k
       | None -> lower_fold lower_expr lower_to_var cx env sp s k)
  | IR.EFindUnique (s, _) ->
      lower_find_unique lower_expr lower_to_var cx env sp s k
  | IR.EMapLookup (m, key, _) ->
      lower_map_lookup lower_expr lower_to_var cx env sp m key k
  | IR.EForRange (s, _) ->
      lower_for_range lower_expr lower_to_var cx env sp s k
  | IR.EMapFold (s, _) ->
      lower_map_fold lower_expr lower_to_var cx env sp s k
  | IR.EValueQty (v, a, b, _) ->
      lower_value_qty lower_expr lower_to_var cx env sp v a b k
  | IR.EValueLovelace (v, _) ->
      lower_value_lovelace lower_expr lower_to_var cx env sp v k
  | IR.ERequire (c, _) -> lower_require lower_expr lower_to_var cx env sp c k
  | IR.EReject (_, msg, _) -> cerr cx sp msg

(** Evaluate [e] to a variable for [next]. A variable reference is its own
    result; anything else binds a continuation [kv] holding [next] (the
    rest of the validator) and lowers [e] against a [cirjoin_k_] join of
    it, so [e]'s branches never copy [next]. *)
and lower_to_var cx env e next =
  let sp = IR.span_of_expr e in
  match e with
  | IR.EVar (x, _) -> next (lookup_var cx sp env x)
  | _ ->
      let k = fresh cx "kv" in
      let x = fresh cx "v" in
      if may_multi_jump cx e then
        B.letcont sp k [ x ] (next x)
          (join cx sp k (fun jk -> lower_expr cx env e jk))
      else B.letcont sp k [ x ] (next x) (lower_expr cx env e k)

(** Binder evidence for Source Map v3: every user-level name with the
    span that introduced it. *)
let collect_binders prog =
  let start : D.loc =
    {
      filename = prog.IR.source_path;
      line_start = 1;
      line_end = 1;
      col_start = 0;
      col_end = 0;
    }
  in
  let acc = ref [] and seen = Hashtbl.create 128 in
  let add n (sp : IR.span) =
    if not (Hashtbl.mem seen n) then begin
      Hashtbl.add seen n ();
      acc := (n, aloc sp) :: !acc
    end
  in
  List.iter (fun (n, _) -> add n start) prog.IR.script_params;
  add "cir_ctx" start;
  let rec go e =
    match e with
    | IR.EInt _ | IR.EBytes _ | IR.EBool _ | IR.EUnit _ | IR.EVar _
    | IR.EOwnTxOutRef _ | IR.EOwnScriptHash _ | IR.EDatum _ | IR.ERedeemer _
    | IR.EScriptContext _ | IR.EScriptInfo _ | IR.EScriptSubject _ | IR.EScriptInfoArg _ | IR.ETxFee _ | IR.ETxId _
    | IR.ETxCerts _ | IR.ETxVotes _ | IR.ETxProposals _ | IR.ETxMintData _
    | IR.ETxInputs _ | IR.ETxRefInputs _ | IR.ETxOutputs _
    | IR.ETxWithdrawals _ | IR.ETxSignatories _ | IR.ETxRedeemers _
    | IR.ETxDatums _ | IR.EListNil _ | IR.EValidTime _ | IR.EEndpoint _ | IR.EReject _ ->
        ()
    | IR.ETxDatumLookup (e, _) | IR.ETxRedeemerLookup (e, _)
    | IR.EMapKeys (e, _) | IR.EMapEntries (e, _) | IR.EListRev (e, _) ->
        go e
    | IR.EListCons (a, b, _) | IR.EListAt (a, b, _) | IR.EMapAt (a, b, _) ->
        go a;
        go b
    | IR.EMatchList (s, sp) ->
        add s.IR.ml_head sp;
        add s.IR.ml_tail sp;
        go s.IR.ml_list;
        go s.IR.ml_nil;
        go s.IR.ml_cons
    | IR.EFoldTree (s, sp) ->
        go s.IR.ft_root;
        List.iter
          (fun (a : IR.tree_arm) ->
            List.iter
              (function
                | IR.TfLeaf (v, _) | IR.TfChild v | IR.TfChildList v -> add v sp)
              a.IR.ta_fields;
            go a.IR.ta_body)
          s.IR.ft_arms
    | IR.ELet (x, _, b, body, sp) ->
        add x sp;
        go b;
        go body
    | IR.ECall (_, args, _) -> List.iter go args
    | IR.EHalt (a, _) | IR.EUnop (_, a, _) -> go a
    | IR.EBinop (_, a, b, _) ->
        go a;
        go b
    | IR.ETernop (_, a, b, c, _) ->
        go a;
        go b;
        go c
    | IR.EIf (c, t, f, _) ->
        go c;
        go t;
        go f
    | IR.EDispatch (arms, _) ->
        List.iter (fun (a : IR.dispatch_arm) -> go a.IR.dispatch_body) arms
    | IR.EMakeRecord (_, fs, _) -> List.iter go fs
    | IR.EProject (e, _, _) -> go e
    | IR.EMakeVariant (_, _, fs, _) -> List.iter go fs
    | IR.EMatchVariant (e, arms, sp) ->
        go e;
        List.iter
          (fun a ->
            List.iter (fun (n, _) -> add n sp) a.IR.binders;
            go a.IR.arm_body)
          arms
    | IR.EFence (_, d, _) -> go d
    | IR.ETxOutProj (p, e, _) ->
        go e;
        List.iter go (IR.txout_payloads p)
    | IR.ETxInProj (p, e, _) -> (
        go e;
        match p with
        | IR.InTxOut q -> List.iter go (IR.txout_payloads q)
        | _ -> ())
    | IR.EWithdrawOf (c, _) -> go c
    | IR.EMintQty (a, b, _) -> go a; go b
    | IR.EListLen (e, _) -> go e
    | IR.EDataKind (e, _) -> go e
    | IR.EListMem (a, b, _) -> go a; go b
    | IR.EFold (s, sp) ->
        add s.IR.fold_acc sp;
        add s.IR.fold_elem sp;
        add s.IR.fold_index sp;
        (match s.IR.fold_coll with
        | IR.UserList e -> go e
        | _ -> ());
        go s.IR.fold_acc_init;
        (match s.IR.fold_pred with
        | Some p -> go p
        | None -> ());
        go s.IR.fold_body
    | IR.EFindUnique (s, sp) ->
        add s.IR.find_elem sp;
        add s.IR.find_index sp;
        (match s.IR.find_coll with
        | IR.UserList e -> go e
        | _ -> ());
        go s.IR.find_pred;
        go s.IR.find_body
    | IR.EMapLookup (m, key, _) ->
        go m;
        go key
    | IR.EForRange (s, sp) ->
        add s.IR.for_acc sp;
        add s.IR.for_index sp;
        go s.IR.for_lo;
        go s.IR.for_hi;
        go s.IR.for_acc_init;
        Option.iter (go) s.IR.for_stop;
        go s.IR.for_body
    | IR.EMapFold (s, sp) ->
        add s.IR.map_fold_acc sp;
        add s.IR.map_fold_key sp;
        add s.IR.map_fold_value sp;
        go s.IR.map_fold_map;
        go s.IR.map_fold_acc_init;
        go s.IR.map_fold_body
    | IR.EValueQty (v, a, b, _) -> go v; go a; go b
    | IR.EValueLovelace (v, _) -> go v
    | IR.ERequire (e, _) -> go e
  in
  List.iter (fun f -> go f.IR.fn_body) prog.IR.fns;
  go prog.IR.body;
  List.iter
    (fun f ->
      add f.IR.fn_name f.IR.fn_span;
      List.iter (fun (p, _) -> add p f.IR.fn_span) f.IR.fn_params)
    prog.IR.fns;
  List.rev !acc

(** Source Map v3 evidence: the source-level binder names plus every
    renamed CPS binder ([cx.bound]) with its introducing span. *)
let source_map_locs_of prog renamed : BI.source_map_locs =
  let binders = collect_binders prog @ List.rev renamed in
  {
    loc_map = binders;
    use_locs = binders;
    use_site_names = List.map fst binders;
    output_file = prog.IR.prog_name ^ ".uplc";
  }

let lower_with_locs ?(unit_result = false) ?debug_labels ?cabol_checks ?cabol_layout ?(context_free = false) prog =
  match IR.validate ~allow_self_recursion:(Option.is_some cabol_layout) prog with
  | Error ds -> Error ds
  | Ok () -> (
      let saved_language_id = !active_language_id in
      active_language_id := IR.effective_language_id prog;
      Fun.protect
        ~finally:(fun () -> active_language_id := saved_language_id)
        (fun () ->
      try
        (* An explicit unchecked policy (some class suppressed) keeps the
           compact guard forms at every level: passing [Some policy] must
           not drop sharing by falling back to the verbose guard walks
           that the default [None] build never emits. All-on policies
           keep the [d2]-keyed choice, so checked output is unchanged. *)
        let compact_guards = Option.fold ~none:true
          ~some:(fun (p : Checks.t) -> p.d2 || p.suppressed <> []) cabol_checks in
        let guard_unwraps = Option.fold ~none:false
          ~some:(fun (p : Checks.t) -> p.fault_guards && not p.d2) cabol_checks in
        let checked_spending_datum =
          not context_free && prog.IR.purpose = Some SC.Spending &&
          Option.fold ~none:false ~some:(fun (p : Checks.t) ->
            p.ledger_context && p.scriptinfo_payload && p.purpose && p.purpose_tag)
            cabol_checks in
        (* Step 2c gate: only an explicit unchecked policy (field-kinds
           or ledger-context off) may unlock the signer fast path. The
           default [None] build and an all-on policy stay checked. *)
        let unchecked_signers = match cabol_checks with
          | Some (p : Checks.t) -> not p.field_kinds || not p.ledger_context
          | None -> false in
        let elide_field_kinds = match cabol_checks with
          | Some (p : Checks.t) -> not p.field_kinds
          | None -> false in
        let elide_widths = match cabol_checks with
          | Some (p : Checks.t) -> not p.fault_guards || not p.payload_shape
          | None -> false in
        let elide_user_arity = elide_widths in
        let elide_ledger_arity = match cabol_checks with
          | Some (p : Checks.t) -> not p.ledger_context || not p.txinfo_arity
          | None -> false in
        let cx = mk_ctx ?debug_labels ~compact_guards ~guard_unwraps
            ~checked_spending_datum ~unchecked_signers
            ~elide_field_kinds ~elide_widths ~elide_user_arity
            ~elide_ledger_arity prog in
        let nd = compute_needs prog in
        let sp0 : D.loc =
          {
            filename = prog.IR.source_path;
            line_start = 1;
            line_end = 1;
            col_start = 0;
            col_end = 0;
          }
        in
        (* Typed params: the raw leading binder keeps the declared name
           (Apply_params contract); the decoded value gets a fresh name. *)
        let env0 =
          List.map
            (fun (n, t) -> (n, (t, rep_of_decoded_ty t, user_var cx sp0 n, [])))
            prog.IR.script_params
        in
        cx.penv <- env0;
        cx.fns <- analyze_fns cx prog env0;
        let rt_asset, rt_lookup, rt_pays, mint_fold, mint_groups, mint_cache =
          compute_rt_needs prog in
        cx.mint_fold <- mint_fold && not cx.debug_labels;
        cx.mint_groups <- cx.mint_fold && mint_groups;
        cx.mint_lookup_cache <- mint_cache && cx.mint_groups
          && cx.elide_ledger_arity && not cx.debug_labels;
        cx.rt_asset_qty <- rt_asset;
        cx.rt_lookup <- rt_lookup;
        cx.rt_pays <- rt_pays;
        let nd_global = compute_sink_plan cx prog nd in
        (* A declared lower bound already has to be checked on every
           path. Reuse that normalized value in the arms that read it. *)
        (match cabol_checks, cabol_layout with
         | Some p, Some plan when p.field_kinds && p.ledger_context
              && cx.sunk.n_lo && List.mem (7, Time_range) plan.tx_fields ->
             nd_global.n_lo <- true;
             cx.sunk.n_lo <- false
         | _ -> ());
        cx.apply_sunk <- Some (fun sp arm_nd inner -> apply_sunk_binds cx sp arm_nd inner);
        let kf = fresh cx "kfinal" in
        let uv = fresh cx "u" in
        let body_cps =
          B.letcont sp0 kf [ uv ]
            (* A proven unit can flow directly through the final
               continuation, including from a shared tail call. *)
            (B.halt sp0 (if unit_result then B.var sp0 uv else B.unit sp0))
            (lower_expr cx env0 prog.IR.body kf)
        in
        let core =
          bind_rt_prelude cx sp0 (bind_shared_fns
            ~report_sizes:(Option.is_some cabol_layout &&
              Cabol_common.Debug_env.is_enabled "CABOL_DEBUG_PERFORM_SIZES")
            lower_expr cx sp0 body_cps)
        in
        let entry = match cabol_layout with Some plan -> plan.entry | None -> sp0 in
        let full = with_preamble ?cabol_checks ?cabol_layout ~context_free cx entry nd_global nd core in
        let params = List.map fst prog.IR.script_params @ [ "cir_ctx" ] in
        Ok (B.program ~name:prog.IR.prog_name ~params ~body:full (), cx.bound)
      with
      | Lower_error d -> Error [ d ]
      | Failure msg ->
          Error
            [
              internal_error_diag ~language_id:!active_language_id
                "CIR-E-INTERNAL"
                ("internal compiler error during lowering: " ^ msg);
            ]
      | Invalid_argument msg ->
          Error
            [
              internal_error_diag ~language_id:!active_language_id
                "CIR-E-INTERNAL"
                ("internal compiler error during lowering: " ^ msg);
            ]
      | Assert_failure _ ->
          Error
            [
              internal_error_diag ~language_id:!active_language_id
                "CIR-E-INTERNAL"
                "internal compiler error during lowering: assertion failure";
            ]
      | Purpose_gate.Purpose_gate_error msg ->
          Error
            [
              internal_error_diag ~language_id:!active_language_id
                "CIR-E-INTERNAL"
                ("internal compiler error during lowering: " ^ msg);
            ]
      | _ ->
          Error
            [
              internal_error_diag ~language_id:!active_language_id
                "CIR-E-INTERNAL"
                "internal compiler error during lowering";
            ]))

let lower_program ?debug_labels ?cabol_checks ?cabol_layout ?context_free prog =
  match lower_with_locs ?debug_labels ?cabol_checks ?cabol_layout ?context_free prog with
  | Error ds -> Error ds
  | Ok (cps, _) -> Ok cps

let compile_inner ?requested_optimization ?params ?debug_labels ?cabol_checks ?cabol_layout ?context_free config prog =
  match IR.validate ~allow_self_recursion:(Option.is_some cabol_layout) prog with
  | Error ds -> Error ds
  | Ok () ->
      let declared = List.map fst prog.IR.script_params in
      let supplied = match params with
        | None -> []
        | Some l -> l
      in
      let unknown =
        List.find_opt
          (fun (n, _) -> not (List.mem n declared))
          supplied
      in
      (match unknown with
      | Some (n, _) ->
          Error
            [
              D.error ~code:"CIR-E-PARAM"
                ~message:("unknown script param '" ^ n ^ "'")
                ~origin:D.Lowering
                ~language_id:(IR.effective_language_id prog) ();
            ]
      | None ->
          let script_params_cfg =
            List.map
              (fun n -> { BC.sp_name = n; sp_data = List.assoc_opt n supplied })
              declared
          in
          let config =
            {
              config with
              BC.emit_source_map = true;
              script_params = script_params_cfg;
              (* Route id, deliberately not [prog.language_id]: the
                 backend's optimizer gates key on ["cardano-ir"] for
                 every IR-routed compile, and changing the emitted
                 id here changed artifacts (data round-trips off).
                 The owning frontend id is preserved where it is a
                 diagnostic label — validate/[fail_l]/[CIR-E-PARAM]
                 above via [IR.effective_language_id]. *)
              language_id = "cardano-ir";
              language_version = "1";
            }
          in
          (* EHalt can escape a helper with an arbitrary value instead
             of its declared unit. Keep such a program unchanged.
             At [-O2] and above, tail-position [ERequire]s are pushed
             to the leaves first (unit branches trap in place), then
             [-O3] effect specialization runs on the pushed form. *)
          let opt_level =
            Option.value requested_optimization ~default:config.optimization
          in
          let no_halt =
            not (contains_halt prog.IR.body)
            && not (List.exists (fun f -> contains_halt f.IR.fn_body) prog.IR.fns)
          in
          let pushed =
            if no_halt
               && Cabol_common.Optimization_level.rank opt_level >= 2
            then Cardano_ir_effects.pushdown_requires prog
            else prog
          in
          let lowered, unit_result =
            if opt_level = Cabol_common.Optimization_level.O3 && no_halt then
              Cardano_ir_effects.specialize ~mentions:expr_mentions_var pushed
            else pushed, false
          in
          let run policy threshold =
            (match lower_with_locs ~unit_result ?debug_labels ?cabol_layout
                     ?context_free ?cabol_checks:policy lowered with
            | Error ds -> Error ds
            | Ok (cps, renamed) ->
                let input : BI.t =
                  {
                    program = cps;
                    source_files =
                      [ { path = prog.IR.source_path; content = None } ];
                    field_strategy = BI.No_fields;
                    (* Route id (see the config note above). *)
                    language_id = "cardano-ir";
                    language_version = "1";
                    purpose = prog.IR.purpose;
                    source_map_locs = Some (source_map_locs_of prog renamed);
                  }
                in
                let outcome =
                  CC.compile_from_cps ?requested_optimization
                    ?size_rescue_threshold:threshold config input
                in
                let outcome =
                  match IR.unconditional_accept_warning prog with
                  | None -> outcome
                  | Some w ->
                      { outcome with diagnostics = w :: outcome.diagnostics }
                in
                Ok outcome)
          in
          (* The full nine-class [--unchecked] flag is a size
             optimization, never a correctness requirement: O3 size
             rescue also qualifies terms from 4 KiB (checked terms can
             be larger before rescue and cross 16 KiB where unchecked
             terms do not), and any residual layout-jitter regression
             falls back to the checked artifact, which is always a
             valid result for well-formed input. A subset policy is a
             semantic opt-out instead: the named classes must stay
             elided even when that costs bytes, so subset compiles
             take the single-run path with the default threshold.
             Checked compiles ([None] or all-on) likewise take the
             single-run path, byte-identical. The best-of fallback
             itself is scoped to the published size tracks, [-O0] and
             [-O3]; intermediate levels keep the organic elision. *)
          let full_unchecked =
            Option.fold ~none:false
              ~some:(fun (p : Checks.t) ->
                List.length (Checks.suppressed_classes p)
                = List.length Checks.all)
              cabol_checks
          in
          let level =
            Option.value requested_optimization ~default:config.optimization
          in
          let best_of =
            full_unchecked
            && (level = Cabol_common.Optimization_level.O0
                || level = Cabol_common.Optimization_level.O3)
          in
          if not full_unchecked then run cabol_checks None
          else if not best_of then run cabol_checks (Some 4096)
          else
            match run cabol_checks (Some 4096) with
            | Error _ as e -> e
            | Ok outcome_u -> (
                let flat_of o =
                  match o.CC.artifacts with
                  | None -> None
                  | Some a ->
                      Option.map Bytes.length
                        (Cabol_uplc.Flat_encode.encode_program
                           a.Backend_artifacts.uplc_program.version
                           a.Backend_artifacts.uplc_program.term)
                in
                (* The checked variant is the caller's default checked
                   build: CABOL (the only frontend passing a LINKAGE
                   layout) always lowers with an all-on policy, the
                   sibling frontends with [None]. *)
                let checked_policy =
                  match cabol_layout with
                  | Some _ ->
                      Option.map
                        (fun (p : Checks.t) ->
                          { Checks.all_on with d2 = p.d2 })
                        cabol_checks
                  | None -> None
                in
                match run checked_policy None with
                | Ok outcome_c -> (
                    match (flat_of outcome_u, flat_of outcome_c) with
                    | Some su, Some sc when sc < su ->
                        if
                          Cabol_common.Debug_env.getenv_opt
                            "CABOL_DEBUG_UNCHECKED_FALLBACK" = Some "1"
                        then
                          Printf.eprintf
                            "unchecked-fallback checked=%d unchecked=%d\n%!"
                            sc su;
                        Ok outcome_c
                    | _ -> Ok outcome_u)
                | Error _ -> Ok outcome_u))

(** [compile] with the internal-error safety net (Wave P0):
    unexpected [Failure]/[Invalid_argument]/[Assert_failure] (and the
    typed [Purpose_gate_error]) anywhere in validate/specialize/
    compile become a coded [CIR-E-INTERNAL] diagnostic carrying the
    frontend id, never a raw raise to the CLI/LSP/browser. *)
let compile ?requested_optimization ?params ?debug_labels ?cabol_checks
    ?cabol_layout ?context_free config prog =
  try
    compile_inner ?requested_optimization ?params ?debug_labels
      ?cabol_checks ?cabol_layout ?context_free config prog
  with
  | Failure msg ->
      Error
        [
          internal_error_diag
            ~language_id:(IR.effective_language_id prog)
            "CIR-E-INTERNAL"
            ("internal compiler error: " ^ msg);
        ]
  | Invalid_argument msg ->
      Error
        [
          internal_error_diag
            ~language_id:(IR.effective_language_id prog)
            "CIR-E-INTERNAL"
            ("internal compiler error: " ^ msg);
        ]
  | Assert_failure _ ->
      Error
        [
          internal_error_diag
            ~language_id:(IR.effective_language_id prog)
            "CIR-E-INTERNAL"
            "internal compiler error: assertion failure";
        ]
  | Purpose_gate.Purpose_gate_error msg ->
      Error
        [
          internal_error_diag
            ~language_id:(IR.effective_language_id prog)
            "CIR-E-INTERNAL"
            ("internal compiler error: " ^ msg);
        ]
  | _ ->
      Error
        [
          internal_error_diag
            ~language_id:(IR.effective_language_id prog)
            "CIR-E-INTERNAL"
            "internal compiler error";
        ]
