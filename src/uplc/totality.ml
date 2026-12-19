(** Shared sound-totality analysis for the UPLC optimizer (r4).

    Single definition used by both [Optimize] and [Cse] (DEF-A-04
    precedent: [Builtin_domain] for [builtin_may_fail]), so the two
    copies cannot drift. A false "non-total" only declines a rewrite —
    safe; a false "total" lets beta2/dead-binding/CSE move or drop a
    failing term — unsound. Every rule below errs toward non-total.

    An application is total only when its head is known to evaluate to
    a function whose body is total for that argument, and a force only
    of a delay of a total term or of a legal builtin type
    instantiation. Unknown variables in head position (lambda
    parameters, case-branch binders, free names) are NOT total heads; a
    variable in argument or value position stays total (evaluating a
    variable never fails). Trace stays total (it never fails; the base
    pipeline already moves total traces under Delay and drops unused
    ones, so beta2 stays consistent with base). *)

open Uplc_ast

(** Early mirrors of the PV11 tables (kept in sync by construction):
    [total_builtin_type_vars] mirrors [Optimize.builtin_type_vars],
    [total_static_arity] mirrors [Optimize.static_arity]. *)
let total_builtin_type_vars = function
  | FstPair | SndPair | ChooseList -> 2
  | IfThenElse | ChooseUnit | Trace | MkCons | HeadList | TailList
  | NullList | DropList | ChooseData ->
      1
  | _ -> 0

let total_static_arity = function
  | LengthOfByteString | ComplementByteString | Sha2_256 | Sha3_256
  | Blake2b_256 | Blake2b_224 | Keccak_256 | EncodeUtf8 | DecodeUtf8
  | FstPair | SndPair | HeadList | TailList | NullList | MapData
  | ListData | IData | BData | UnConstrData | UnMapData | UnListData
  | UnIData | UnBData | MkNilData | MkNilPairData | SerialiseData
  | UnValueData
  | CountSetBits | FindFirstSetBit | Ripemd_160
  | Bls12_381_G1_neg | Bls12_381_G1_compress | Bls12_381_G1_uncompress
  | Bls12_381_G2_neg | Bls12_381_G2_compress | Bls12_381_G2_uncompress
  | FfiOpen | FfiAlloc | FfiFree | MemLoadI8 | MemLoadU8 | MemLoadI16
  | MemLoadU16 | MemLoadI32 | MemLoadU32 | MemLoadI64 ->
      Some 1
  | AddInteger | SubtractInteger | MultiplyInteger | DivideInteger
  | QuotientInteger | RemainderInteger | ModInteger | EqualsInteger
  | LessThanInteger | LessThanEqualsInteger | TestBitByteString
  | AppendByteString | ConsByteString | IndexByteString | EqualsByteString
  | LessThanByteString | LessThanEqualsByteString | ByteStringToInteger
  | ShiftByteString | RotateByteString | ReplicateByte | AppendString
  | EqualsString | ChooseUnit | Trace | MkCons | DropList | ConstrData
  | EqualsData | MkPairData | Bls12_381_G1_add | Bls12_381_G1_scalarMul
  | Bls12_381_G1_equal | Bls12_381_G1_hashToGroup | Bls12_381_G2_add
  | Bls12_381_G2_scalarMul | Bls12_381_G2_equal | Bls12_381_G2_hashToGroup
  | Bls12_381_millerLoop | Bls12_381_mulMlResult | Bls12_381_finalVerify
  | FfiSym | FfiRead | FfiWrite | FfiLoad32 | FfiLoadI8 | FfiLoadU8
  | FfiLoad16 | FfiLoad64 | F32Add | F32Sub | F32Mul | F32Div | F32Lt
  | F64Add | F64Sub | F64Mul | F64Div | F64Lt | MemStore8 | MemStore16
  | MemStore32 | MemStore64 | MemInit | I32Add | I32Sub | I32Mul | I32DivS
  | I32DivU | I32RemS | I32RemU | I32And | I32Or | I32Xor | I32Shl
  | I32ShrU | I32Sar | FixedMul16 | FixedDiv16 ->
      Some 2
  | ChooseData -> Some 6
  | SliceByteString | VerifyEd25519Signature
  | VerifyEcdsaSecp256k1Signature | VerifySchnorrSecp256k1Signature
  | AndByteString | OrByteString | XorByteString | WriteBitByteString
  | IntegerToByteString | ExpModInteger | LookupCoin
  | FfiCall | FfiStore32 | FfiStore8 | FfiStore16 | FfiStore64 | MemCopy
  | MemMove | MemSet | MemCmp ->
      Some 3
  | _ -> None

let strip_loc term =
  let rec go outer = function
    | TLocated (loc, inner) ->
        let outer = match outer with None -> Some loc | Some _ -> outer in
        go outer inner
    | t -> (outer, t)
  in
  go None term

let apply_spine term =
  let rec go args = function
    | TLocated (_, t) -> go args t
    | Apply (f, x) -> go (x :: args) f
    | head -> (head, args)
  in
  go [] term

let forced_builtin_head term =
  let rec go n t =
    match strip_loc t with
    | (_, Force inner) -> go (n + 1) inner
    | (_, Builtin b) -> Some (b, n)
    | _ -> None
  in
  go 0 term

(** Lane 34 round 7 (controller decision Y1): debug switch for the
    lane-34 precision rules. [CABOL_DEBUG_UPLC_DISABLE=totprec] (same
    comma-separated parsing as [Optimize.pass_enabled], read on every
    query and never cached) turns OFF exactly rules (a) and (b') below,
    so a disabled run reproduces the pre-lane-34 optimizer bytes. The
    front-end classifier (CBL-67 Data proofs) stays on: only the
    optimizer totality rules are gated. *)
let precision_enabled () =
  match Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_UPLC_DISABLE" with
  | None -> true
  | Some value ->
      let names =
        List.filter_map
          (fun name ->
            let name = String.trim name in
            if name = "" then None else Some name)
          (String.split_on_char ',' value)
      in
      not (List.mem "totprec" names)

(** Builtins statically known to return Bool. Every other builtin
    either returns a non-Bool value or is polymorphic (its result type
    is the branch type, not Bool). Single definition (moved here from
    [Optimize] in lane 34 so the totality rule and the PV11b static
    types cannot drift); [Optimize.bool_returning_builtin] re-exports
    it. *)
let bool_returning_builtin = function
  | EqualsInteger | LessThanInteger | LessThanEqualsInteger
  | EqualsByteString | LessThanByteString | LessThanEqualsByteString
  | EqualsString | EqualsData | NullList | TestBitByteString
  | VerifyEd25519Signature | VerifyEcdsaSecp256k1Signature
  | VerifySchnorrSecp256k1Signature
  | Bls12_381_G1_equal | Bls12_381_G2_equal | Bls12_381_finalVerify
  | F32Lt | F64Lt ->
      true
  | _ -> false

(** Runtime kinds of a Case scrutinee that the syntactic analysis can
    see. Only constants: every other shape — variables (redex-bound or
    free), applications (including constructor applications such as
    mkCons / mkPairData / constrData), ifThenElse results, forces,
    delays, nested cases, errors, bare builtins — is [KUnknown] and
    makes the Case non-total. Without the runtime kind we cannot know
    which branch is selected or how it is applied. *)
type scrut_kind =
  | KBool of bool
  | KInt of Z.t
  | KUnit
  | KPair
  | KListEmpty
  | KListNonEmpty
  | KConstr of int * int (* tag, field count *)
  | KReject
  | KUnknown

let scrut_kind = function
  | Constant (Bool b) -> KBool b
  | Constant (Integer z) -> KInt z
  | Constant Unit -> KUnit
  | Constant (Pair _) -> KPair
  | Constant (List (_, [])) -> KListEmpty
  | Constant (List (_, _ :: _)) -> KListNonEmpty
  | Constr (tag, fields) -> KConstr (tag, List.length fields)
  | Constant _ -> KReject
  | _ -> KUnknown

let rec is_total = function
  | TLocated (_, term) -> is_total term
  | Error -> false
  | Builtin b -> not (Builtin_domain.may_fail b)
  | Var _ | Constant _ -> true
  | Lambda (_, body) -> is_total body
  | Delay t -> is_total t
  | Force t -> is_total_force t
  | Apply _ as app ->
      let head, args = apply_spine app in
      List.for_all is_total args && is_total_head head args
  | Constr (tag, fields) ->
      (* CEK evaluates Constr fields strictly left-to-right; total
         only when tag is legal and every field is total. *)
      tag >= 0 && List.for_all is_total fields
  | Case (scrutinee, branches) -> is_total_case scrutinee branches

and is_total_force t =
  match strip_loc t with
  | (_, Delay u) -> is_total u
  | _ ->
      if precision_enabled () && is_total_forced_ifthenelse t then true
      else (
        match forced_builtin_head (Force t) with
        | Some (b, m) -> m >= 1 && m <= total_builtin_type_vars b
        | None -> false)

(** Rule (a) (lane 34; round 2 closes the round-1 precondition gap,
    DEBT-UPLC-TOTALITY-PRECISION-STRING,
    DEBT-UPLC-TOTALITY-WELL-TYPED-ASSUMPTION): Force of a saturated,
    fully forced [ifThenElse] whose condition is total AND known-Bool
    by shape — a Bool constant, or the same saturated
    bool-returning-builtin application [saturated_bool_app] accepts
    (exact forces, exact static arity) — and whose two value arguments
    are [Delay]s of total terms is total.

    SOUNDNESS (against [Eval_reference]): the head is exactly one
    [Force] over the [ifThenElse] builtin (its single ∀-binder)
    applied to exactly three value arguments. The known-Bool shape
    gives the result KIND only when the condition builtin SUCCEEDS:
    a Bool constant evaluates to itself, and a saturated
    bool-returning-builtin application — every argument total
    (gated by [is_total] inside [is_total_known_bool]), exact
    forces, exact static arity — evaluates to a Bool constant IF it
    evaluates successfully. SUCCESS of the condition builtin rests
    on the well-typed-builtin-argument precondition: [is_total] does
    not see an ill-typed-argument failure (e.g. r2 probe c0-halt
    [IF "a" = 1]: [equalsByteString] on a bytestring and an
    integer), so under ill-typed arguments the rule still fires and
    the optimizer may erase the failing condition — exactly as the
    base [check_arity] does for any saturated non-may-fail builtin.
    SUCCESS is therefore load-bearing on the front ends: CABOL
    comparison and condition type checks (lane 36; lane 34 rounds
    9-12 prove comparison-operand kinds — Int/Bytes/Data/Utxo with
    mismatch and Data-ordering refusals, binder/SELECT facts voided
    on program-wide case-insensitive writes and re-binds — and
    lower from the same kinds, loop-exit rest included (round 12:
    a MAP-loop rest lowers with the outer binder scope, so a
    post-loop read proves the outer item's kind), so a proven kind
    never reaches the wrong builtin);
    PasCard scalar IF/CASE gates (PASC-P5-E012/E010); AdaBasic typed
    conditions/comparisons (ABAS-E2208/E2206); Karda typed guards
    (KRD-07, E2213, KARD-E2304); CardaLog has no surface
    conditionals; CABOL VALIDATE/EP conditions are
    compiler-generated Bools. Whenever the precondition holds and
    the rule fires, the condition evaluates to a Bool constant —
    established by shape and verified in pluc, never assumed — and
    the reference evaluator returns the selected branch UNEVALUATED
    (a [VDelay]; it returns [th]/[el] as-is). The outer [Force] then
    evaluates that delay body — total by hypothesis. Anything else
    (non-total condition, a total but non-Bool-shaped condition
    such as an integer constant, a variable, or
    [lengthOfByteString], a non-[Delay] branch, a [Delay] of a
    non-total term, wrong force/argument counts, any other head)
    still declines. *)
and is_total_forced_ifthenelse t =
  let head, args = apply_spine t in
  match args with
  | [ cond; then_br; else_br ] -> (
      (match forced_builtin_head head with
      | Some (b, n) -> b = IfThenElse && n = total_builtin_type_vars b
      | None -> false)
      && is_total_known_bool cond
      && (match snd (strip_loc then_br) with Delay u -> is_total u | _ -> false)
      && (match snd (strip_loc else_br) with Delay u -> is_total u | _ -> false))
  | _ -> false

(** A total term of statically known Bool type: total AND known-Bool
    by shape (a Bool constant, or a saturated bool-returning-builtin
    application — which gives the Bool KIND only when the builtin
    SUCCEEDS; SUCCESS rests on the well-typed-builtin-argument
    precondition, exactly as base [check_arity], since [is_total]
    does not see ill-typed-argument failures).
    Shared by rule (a)'s condition; rule (b') reaches the same shape
    check through [saturated_bool_app] on its already-total-gated
    scrutinee. *)
and is_total_known_bool cond =
  is_total cond
  && (match snd (strip_loc cond) with
     | Constant (Bool _) -> true
     | _ -> saturated_bool_app cond)

and is_total_head head args =
  match strip_loc head with
  | (_, Builtin b) ->
      if total_builtin_type_vars b <> 0 then false
      else check_arity b args
  | _ -> (
      match forced_builtin_head head with
      | Some (b, n) ->
          if n <> total_builtin_type_vars b then false
          else check_arity b args
      | None -> (
          match strip_loc head with
          | (_, Lambda (_, body)) ->
              if List.length args = 1 then is_total body else false
          | (_, Var _) -> false
          | _ -> false))

and check_arity b args =
  let n = List.length args in
  (* The in-tree 7-argument chooseData emission is over-saturated by
     one: the selected branch is applied to the 7th argument. Total
     only when the scrutinee and the 7th argument are total and every
     one of the five branches is a syntactic lambda whose body is
     total (so applying it to the 7th argument cannot fail). The
     compiler's real emission (data plus six constant-returning
     lambdas) still qualifies; partially applied builtins (e.g.
     [divideInteger 1]) or constants as branches do not. *)
  if b = ChooseData && n = 7 then choose7_total args
  else
    match total_static_arity b with
    | None -> false
    | Some ar -> (
        if n < ar then true
        else if n = ar then not (Builtin_domain.may_fail b)
        else false)

and choose7_total = function
  | [ scrut; b0; b1; b2; b3; b4; extra ] ->
      is_total scrut && is_total extra
      && List.for_all (fun b -> branch_total_at_arity b 1) [ b0; b1; b2; b3; b4 ]
  | _ -> false

(** A branch applied to [k] component values is total only when it is
    a syntactic lambda chain of length [k] with a total body. A
    variable branch (a redex parameter, a case-bound name, a free name)
    is never total at [k > 0]: it may be bound to a partial function.
    At [k = 0] the branch is evaluated directly, so plain totality
    suffices. *)
and branch_total_at_arity branch k =
  if k = 0 then is_total branch
  else
    match snd (strip_loc branch) with
    | Lambda (_, rest) -> branch_total_at_arity rest (k - 1)
    | _ -> false

(** CASE RULE (branch counts and per-branch fields mirror
    [Eval_reference]: a case evaluates its scrutinee and applies the
    selected branch to the kind's component values; anything else
    fails):

    kind              branches accepted   fields per branch
    Bool False        1 or 2              0 (branch evaluated directly)
    Bool True         exactly 2           0
    Integer i         i in 0..n-1         0, every branch
    Unit              exactly 1           0
    Pair              exactly 1           2 (both components)
    List, empty       exactly 2           branch 0: 2 (dead here, still
                                          required), branch 1: 0
    List, non-empty   1 or 2              branch 0: 2, branch 1
                                          (if any): 0 (dead here)
    other constant    none                always fails (String/Data/…)
    non-constant      none                kind unknown: NOT total *)
and is_total_case scrutinee branches =
  if not (is_total scrutinee) then false
  else
    let n = List.length branches in
    match scrut_kind (snd (strip_loc scrutinee)) with
    | KBool false ->
        (n = 1 || n = 2) && List.for_all (fun b -> branch_total_at_arity b 0) branches
    | KBool true ->
        n = 2 && List.for_all (fun b -> branch_total_at_arity b 0) branches
    | KInt z ->
        Z.sign z >= 0 && Z.fits_int z
        && (let i = Z.to_int z in i < n)
        && List.for_all (fun b -> branch_total_at_arity b 0) branches
    | KUnit ->
        n = 1 && List.for_all (fun b -> branch_total_at_arity b 0) branches
    | KPair -> (
        match branches with
        | [ branch ] -> branch_total_at_arity branch 2
        | _ -> false)
    | KListEmpty -> (
        match branches with
        | [ cons_branch; empty_branch ] ->
            branch_total_at_arity cons_branch 2
            && branch_total_at_arity empty_branch 0
        | _ -> false)
    | KListNonEmpty -> (
        match branches with
        | [ cons_branch ] -> branch_total_at_arity cons_branch 2
        | [ cons_branch; empty_branch ] ->
            branch_total_at_arity cons_branch 2
            && branch_total_at_arity empty_branch 0
        | _ -> false)
    | KConstr (tag, arity) ->
        tag >= 0 && tag < n
        && branch_total_at_arity (List.nth branches tag) arity
    | KReject -> false
    | KUnknown ->
        precision_enabled ()
        && n = 2 && saturated_bool_app scrutinee
        && List.for_all (fun b -> branch_total_at_arity b 0) branches

(** Rule (b') (lane 34; round 2 restates the precondition split,
    DEBT-UPLC-TOTALITY-PRECISION-STRING,
    DEBT-UPLC-TOTALITY-WELL-TYPED-ASSUMPTION): a [Case] on a TOTAL
    scrutinee of statically known Bool type is total when it has
    exactly two branches, both total at arity 0 — whichever Bool
    value the scrutinee yields, the branch count is legal and the
    selected branch is evaluated directly.

    SOUNDNESS (against [Eval_reference], which evaluates only the
    chosen branch): the scrutinee is total (gated in
    [is_total_case]), so it evaluates without failure — subject to
    the precondition below. Kind knowledge comes only from a
    saturated application of a [bool_returning_builtin] — exactly
    its ∀-binders forced, exactly its static arity applied
    (anything else fails in pluc or returns a non-Bool) — which
    gives the result KIND (Bool) only when the scrutinee builtin
    SUCCEEDS. SUCCESS rests on the well-typed-builtin-argument
    precondition: [is_total] does not see an ill-typed-argument
    failure (e.g. r2 probe c1-halt [IF WS-N = "a"]: [equalsInteger]
    on an integer and a bytestring), so under ill-typed arguments
    the rule still fires and the optimizer may erase the failing
    scrutinee — exactly as the base [check_arity] does for any
    saturated non-may-fail builtin. SUCCESS is therefore
    load-bearing on the front ends: CABOL comparison and condition
    type checks (lane 36; lane 34 rounds 9-10 prove
    comparison-operand kinds — Int/Bytes/Data/Utxo with mismatch and
    Data-ordering refusals, binder/SELECT facts voided on writes
    and re-binds — and lower from the same kinds, so a proven kind
    never reaches the wrong builtin); PasCard scalar
    IF/CASE gates
    (PASC-P5-E012/E010); AdaBasic typed conditions/comparisons
    (ABAS-E2208/E2206); Karda typed guards (KRD-07, E2213,
    KARD-E2304); CardaLog has no surface conditionals; CABOL
    VALIDATE/EP conditions are compiler-generated Bools. Bool accepts exactly
    the 2-branch shape on both values (False: 1 or 2, True: exactly
    2), and arity-0 branches take no fields, so no application can
    fail. Constants keep their value-known rows; a 1-branch case on
    an unknown Bool still declines (True would fail). *)
and saturated_bool_app scrutinee =
  let head, args = apply_spine scrutinee in
  match forced_builtin_head head with
  | Some (b, n) ->
      bool_returning_builtin b
      && n = total_builtin_type_vars b
      && (match total_static_arity b with
         | Some ar -> List.length args = ar
         | None -> false)
  | None -> false

(** Instrumentation for lane 34 (DEBT-UPLC-TOTALITY-PRECISION-STRING):
    default-off counting of [is_total] queries that return false, by
    asking pass and by decline-reason class, plus — for each such
    query — whether the pre-lane-33 analysis would still have called
    the term total (i.e. the old analysis would have let the
    totality-gated rewrite through). Enable with
    [CABOL_TOTALITY_TRACE=1]; the table goes to stderr at process
    exit. When the variable is unset, [asked] is exactly [is_total]
    (one [getenv] probe, no counting).

    Shape classes mirror the work-order taxonomy:
    - [VarHead]: application whose spine head is a variable
      (redex parameter, case binder, free name).
    - [ForceNonDelay]: [Force] of anything but a [Delay]
      (variables, builtin instantiations, applications…).
    - [CaseNonConst]: [Case] on a non-constant scrutinee
      (kind unknown, so no branch can be selected soundly).
    - [CaseBranchArity]: [Case] on a constant scrutinee whose
      branches fail the kind's shape (wrong count, a variable
      branch applied to fields, a non-total body; includes the
      always-failing String/Data/… scrutinees).
    - [ChooseData7]: the in-tree 7-argument [chooseData] emission
      (builtin head, 6+ value arguments) declined by [choose7_total].
    - [Other]: anything else (a [Lambda] with a non-total body, a
      [Delay] of a non-total term, a failing builtin application,
      [Error], …).

    The pre-lane-33 reference below is the analysis as of
    [7158dfc47~1]: structural recursion treating [Apply]/[Force]/[Case]
    as total when all children are total. It is NEVER used for a
    rewrite decision — trace comparison only. *)

type false_class =
  | VarHead
  | ForceNonDelay
  | CaseNonConst
  | CaseBranchArity
  | ChooseData7
  | LambdaHead
  | DelayHead
  | CaseHead
  | BuiltinHead
  | ForceHead
  | Other

let string_of_false_class = function
  | VarHead -> "var_head"
  | ForceNonDelay -> "force_non_delay"
  | CaseNonConst -> "case_nonconst_scrut"
  | CaseBranchArity -> "case_branch_arity"
  | ChooseData7 -> "choosedata_7"
  | LambdaHead -> "lambda_head"
  | DelayHead -> "delay_head"
  | CaseHead -> "case_head"
  | BuiltinHead -> "builtin_head"
  | ForceHead -> "force_head"
  | Other -> "other"

(** Decline-reason classification: names the rule that makes [is_total]
    answer false, not the query's top shape. When an argument (or the
    scrutinee, or a delay/lambda body) is already non-total, the reason
    lies inside it and we recurse; otherwise the head/branch rule
    declined. Only called on terms with [is_total term = false]. *)
let rec classify_decline term =
  match snd (strip_loc term) with
  | Apply _ as app -> (
      let head, args = apply_spine app in
      match List.find_opt (fun arg -> not (is_total arg)) args with
      | Some bad -> classify_decline bad
      | None -> classify_head head args)
  | Force t -> (
      match snd (strip_loc t) with Delay u -> classify_decline u | _ -> ForceNonDelay)
  | Lambda (_, body) -> classify_decline body
  | Delay t -> classify_decline t
  | Constr (_, fields) -> (
      match List.find_opt (fun f -> not (is_total f)) fields with
      | Some bad -> classify_decline bad
      | None -> Other)
  | Case (scrutinee, _) ->
      if not (is_total scrutinee) then classify_decline scrutinee
      else
        (match snd (strip_loc scrutinee) with
        | Constant _ -> CaseBranchArity
        | _ -> CaseNonConst)
  | _ -> Other

and classify_head head args =
  match forced_builtin_head head with
  | Some (b, _) when b = ChooseData && List.length args >= 6 -> ChooseData7
  | Some _ -> BuiltinHead
  | _ -> (
      match snd (strip_loc head) with
      | Var _ -> VarHead
      | Lambda _ -> LambdaHead
      | Delay _ -> DelayHead
      | Case _ -> CaseHead
      | Force _ -> ForceHead
      | _ -> Other)

let classify_false = classify_decline

(** Pre-lane-33 reference analysis (trace comparison only, never a
    rewrite decision): [7158dfc47~1], with [builtin_may_fail] as
    [Builtin_domain.may_fail]. *)
let rec is_total_pre33 = function
  | TLocated (_, term) -> is_total_pre33 term
  | Error -> false
  | Builtin b -> not (Builtin_domain.may_fail b)
  | Apply (f, x) -> is_total_pre33 f && is_total_pre33 x
  | Lambda (_, body) -> is_total_pre33 body
  | Delay t -> is_total_pre33 t
  | Force t -> is_total_pre33 t
  | Case (scrutinee, branches) ->
      is_total_pre33 scrutinee && List.for_all is_total_pre33 branches
  | Constr (_, fields) -> List.for_all is_total_pre33 fields
  | Var _ | Constant _ -> true

type trace_counters = {
  mutable false_n : int;
  mutable old_would_perform_n : int;
}

let trace_table : (string * false_class, trace_counters) Hashtbl.t = Hashtbl.create 64

let trace_active () = Cabol_common.Debug_env.getenv_opt "CABOL_TOTALITY_TRACE" <> None

(** Term sampling for the measurement step: when
    [CABOL_TOTALITY_TRACE_TERMS=1] (and tracing is active), the first
    [max_term_samples] old-would-perform terms per (asker, class) are
    printed to stderr, truncated to [term_sample_len] characters, so
    the measurement can see which shapes the old analysis let
    through. Sampling never affects a rewrite decision. *)
let max_term_samples = 3

let term_sample_len = 2000

let term_samples : (string * false_class, int) Hashtbl.t = Hashtbl.create 64

let maybe_sample_term asker class_ term =
  if Cabol_common.Debug_env.getenv_opt "CABOL_TOTALITY_TRACE_TERMS" = None then ()
  else
    let key = (asker, class_) in
    let n = match Hashtbl.find_opt term_samples key with Some n -> n | None -> 0 in
    if n < max_term_samples then begin
      Hashtbl.replace term_samples key (n + 1);
      let s = Uplc_pp.string_of_term term in
      let s = if String.length s > term_sample_len then String.sub s 0 term_sample_len ^ "…" else s in
      Printf.eprintf "[CABOL_TOTALITY_TRACE] sample %s/%s old-would-perform: %s\n" asker
        (string_of_false_class class_) s
    end

let record_false asker term =
  let class_ = classify_false term in
  let key = (asker, class_) in
  let counters =
    match Hashtbl.find_opt trace_table key with
    | Some counters -> counters
    | None ->
        let counters = { false_n = 0; old_would_perform_n = 0 } in
        Hashtbl.add trace_table key counters;
        counters
  in
  counters.false_n <- counters.false_n + 1;
  if is_total_pre33 term then begin
    counters.old_would_perform_n <- counters.old_would_perform_n + 1;
    maybe_sample_term asker class_ term
  end

let dump_trace_stats () =
  let rows = Hashtbl.fold (fun key counters acc -> (key, counters) :: acc) trace_table [] in
  let rows =
    List.sort
      (fun ((asker_a, class_a), _) ((asker_b, class_b), _) ->
        let c = String.compare asker_a asker_b in
        if c <> 0 then c
        else
          String.compare (string_of_false_class class_a) (string_of_false_class class_b))
      rows
  in
  Printf.eprintf "[CABOL_TOTALITY_TRACE] false is_total queries by (asker, class):\n";
  Printf.eprintf "%-20s %-20s %10s %10s\n" "asker" "class" "false" "old_would";
  List.iter
    (fun ((asker, class_), counters) ->
      Printf.eprintf "%-20s %-20s %10d %10d\n" asker (string_of_false_class class_)
        counters.false_n counters.old_would_perform_n)
    rows;
  flush stderr

let () = at_exit (fun () -> if trace_active () then dump_trace_stats ())

(** Traced [is_total] entry point for the optimizer gates. [asker]
    names the asking pass: ["beta_strict"] (beta_reduce strictness),
    ["beta_profit"] (beta_reduce multi-use profitability),
    ["deadbind"] (eliminate_dead_bindings keep),
    ["float"] (float_lets_inward), ["cse"] (cse hoist),
    ["keeper_verdict"] (beta_inline_verdict mirror). *)
let asked asker term =
  let result = is_total term in
  if (not result) && trace_active () then record_false asker term;
  result
