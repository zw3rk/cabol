(** Common Subexpression Elimination for UPLC.

    Detects structurally identical subterms that appear multiple times
    and lifts them into shared let-bindings at the outermost scope.

    This is particularly effective for ScriptContext field accesses:
    multiple references to txInfo.mint and txInfo.outputs each generate
    independent UnConstrData→SndPair→TailList→HeadList chains. CSE shares
    the common prefixes, yielding significant size savings.

    Alpha-equivalence: subterms that differ only in lambda-bound variable
    names (but have identical structure and free variables) are recognized
    as duplicates. This catches duplicate recursive functions like
    check_sig_3 and check_sig_110 that have identical structure but
    different internal names.

    Constraints:
    - Only pure terms (no Error) are candidates for sharing
    - Trivial terms (Var, Constant, Builtin) are excluded (sharing adds overhead)
    - Deterministic: uses ordered maps (Map.Make) not hash tables
    - Preserves UPLC evaluation semantics: shared terms are evaluated once *)

open Uplc_ast

(** Free variables in a UPLC term — needed to check that CSE candidates
    can be safely hoisted to outermost scope without capturing locally-bound
    variables. *)
module NameSet = Set.Make(struct
  type t = name
  let compare = Stdlib.compare
end)

let rec free_vars = function
  | TLocated (_, term) -> free_vars term
  | Var n -> NameSet.singleton n
  | Lambda (n, body) -> NameSet.remove n (free_vars body)
  | Apply (f, x) -> NameSet.union (free_vars f) (free_vars x)
  | Delay t -> free_vars t
  | Force t -> free_vars t
  | Case (scrutinee, branches) ->
      List.fold_left
        (fun acc branch -> NameSet.union acc (free_vars branch))
        (free_vars scrutinee) branches
  | Constant _ | Error | Builtin _ -> NameSet.empty

(** Structural comparison for UPLC terms — used as Map key.
    Free named variables compare by both display text and unique. Bound names
    become canonical DeBruijn names in [normalize_term], so alpha-equivalent
    terms still compare equal without conflating distinct free variables. *)
let rec compare_term a b =
  match (a, b) with
  | TLocated (_, a), b -> compare_term a b
  | a, TLocated (_, b) -> compare_term a b
  | Var (Name (s1, u1)), Var (Name (s2, u2)) ->
      let by_text = String.compare s1 s2 in
      if by_text <> 0 then by_text else Int.compare u1 u2
  | Var (DeBruijn i1), Var (DeBruijn i2) -> Int.compare i1 i2
  | Var (Name _), Var (DeBruijn _) -> -1
  | Var (DeBruijn _), Var (Name _) -> 1
  | Var _, _ -> -1 | _, Var _ -> 1
  | Constant c1, Constant c2 -> Stdlib.compare c1 c2
  | Constant _, _ -> -1 | _, Constant _ -> 1
  | Builtin b1, Builtin b2 -> Stdlib.compare b1 b2
  | Builtin _, _ -> -1 | _, Builtin _ -> 1
  | Error, Error -> 0
  | Error, _ -> -1 | _, Error -> 1
  | Lambda (Name (s1, u1), b1), Lambda (Name (s2, u2), b2) ->
      let by_text = String.compare s1 s2 in
      let by_name = if by_text <> 0 then by_text else Int.compare u1 u2 in
      if by_name <> 0 then by_name else compare_term b1 b2
  | Lambda (DeBruijn i1, b1), Lambda (DeBruijn i2, b2) ->
      let c = Int.compare i1 i2 in
      if c <> 0 then c else compare_term b1 b2
  | Lambda _, _ -> -1 | _, Lambda _ -> 1
  | Apply (f1, x1), Apply (f2, x2) ->
      let c = compare_term f1 f2 in
      if c <> 0 then c else compare_term x1 x2
  | Apply _, _ -> -1 | _, Apply _ -> 1
  | Delay t1, Delay t2 -> compare_term t1 t2
  | Delay _, _ -> -1 | _, Delay _ -> 1
  | Force t1, Force t2 -> compare_term t1 t2
  | Force _, _ -> -1 | _, Force _ -> 1
  | Case (c1, bs1), Case (c2, bs2) ->
      let c = compare_term c1 c2 in
      if c <> 0 then c else compare_branch_lists bs1 bs2

and compare_branch_lists bs1 bs2 =
  match (bs1, bs2) with
  | [], [] -> 0
  | [], _ -> -1
  | _, [] -> 1
  | b1 :: rest1, b2 :: rest2 ->
      let c = compare_term b1 b2 in
      if c <> 0 then c else compare_branch_lists rest1 rest2

module TermMap = Map.Make(struct
  type t = term
  let compare = compare_term
end)

(** Check if a term is trivial (not worth sharing — the let-binding
    overhead exceeds the saving from deduplication). *)
let rec is_trivial = function
  | TLocated (_, term) -> is_trivial term
  | Var _ | Constant _ | Builtin _ | Error -> true
  | _ -> false

(** Check if a term is pure (contains no Error).
    Only pure terms can be safely shared — Error must execute at its
    original position to preserve validation semantics. *)
let rec is_pure = function
  | TLocated (_, term) -> is_pure term
  | Error -> false
  | Apply (f, x) -> is_pure f && is_pure x
  | Lambda (_, body) -> is_pure body
  | Delay t -> is_pure t
  | Force t -> is_pure t
  | Case (scrutinee, branches) ->
      is_pure scrutinee && List.for_all is_pure branches
  | Var _ | Constant _ | Builtin _ -> true

(* DEF-A-04: the may-fail table used to be duplicated here byte-for-byte,
   linked to [Optimize.builtin_may_fail] only by a "kept in sync"
   comment. Both modules now re-export the single source of truth in
   [Builtin_domain] (a direct Cse -> Optimize edge would be a module
   cycle — Optimize already calls Cse). *)
let builtin_may_fail = Builtin_domain.may_fail

(** Sound totality (r3, mirrors [Optimize.is_total]): applications are
    total only for known-total heads (total builtin chains, syntactic
    total lambdas); unknown variables in head position and forces of
    non-delays are non-total. A false "non-total" only declines
    hoisting — safe. *)
let cse_builtin_type_vars = function
  | FstPair | SndPair | ChooseList -> 2
  | IfThenElse | ChooseUnit | Trace | MkCons | HeadList | TailList
  | NullList | DropList | ChooseData ->
      1
  | _ -> 0

let cse_static_arity = function
  | LengthOfByteString | ComplementByteString | Sha2_256 | Sha3_256
  | Blake2b_256 | Blake2b_224 | Keccak_256 | EncodeUtf8 | DecodeUtf8
  | FstPair | SndPair | HeadList | TailList | NullList | MapData
  | ListData | IData | BData | UnConstrData | UnMapData | UnListData
  | UnIData | UnBData | MkNilData | MkNilPairData | SerialiseData
  | Bls12_381_G1_neg | Bls12_381_G1_compress | Bls12_381_G1_uncompress
  | Bls12_381_G2_neg | Bls12_381_G2_compress | Bls12_381_G2_uncompress ->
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
  | Bls12_381_millerLoop | Bls12_381_mulMlResult | Bls12_381_finalVerify ->
      Some 2
  | ChooseData -> Some 6
  | SliceByteString | VerifyEd25519Signature
  | VerifyEcdsaSecp256k1Signature | VerifySchnorrSecp256k1Signature
  | AndByteString | OrByteString | XorByteString | WriteBitByteString
  | IntegerToByteString ->
      Some 3
  | _ -> None

let cse_strip_outer_loc term =
  let rec go outer = function
    | TLocated (loc, inner) ->
        let outer = match outer with None -> Some loc | Some _ -> outer in
        go outer inner
    | t -> (outer, t)
  in
  go None term

let cse_apply_spine term =
  let rec go args = function
    | TLocated (_, t) -> go args t
    | Apply (f, x) -> go (x :: args) f
    | head -> (head, args)
  in
  go [] term

let cse_forced_builtin_head term =
  let rec go n t =
    match cse_strip_outer_loc t with
    | (_, Force inner) -> go (n + 1) inner
    | (_, Builtin b) -> Some (b, n)
    | _ -> None
  in
  go 0 term

let rec is_total = function
  | TLocated (_, term) -> is_total term
  | Error -> false
  | Builtin b -> not (builtin_may_fail b)
  | Var _ | Constant _ -> true
  | Lambda (_, body) -> is_total body
  | Delay t -> is_total t
  | Force t -> is_total_force t
  | Apply _ as app ->
      let head, args = cse_apply_spine app in
      List.for_all is_total args && is_total_head head args
  | Case (scrutinee, branches) ->
      is_total scrutinee && List.for_all is_total branches

and is_total_force t =
  match cse_strip_outer_loc t with
  | (_, Delay u) -> is_total u
  | _ -> (
      match cse_forced_builtin_head (Force t) with
      | Some (b, m) -> m >= 1 && m <= cse_builtin_type_vars b
      | None -> false)

and is_total_head head args =
  match cse_strip_outer_loc head with
  | (_, Builtin b) ->
      if cse_builtin_type_vars b <> 0 then false
      else cse_check_arity b args
  | _ -> (
      match cse_forced_builtin_head head with
      | Some (b, n) ->
          if n <> cse_builtin_type_vars b then false
          else cse_check_arity b args
      | None -> (
          match cse_strip_outer_loc head with
          | (_, Lambda (_, body)) ->
              if List.length args = 1 then is_total body else false
          | (_, Var _) -> false
          | _ -> false))

and cse_check_arity b args =
  let n = List.length args in
  if b = ChooseData && n = 7 then true
  else
    match cse_static_arity b with
    | None -> false
    | Some ar -> (
        if n < ar then true
        else if n = ar then not (builtin_may_fail b)
        else false)

module TermSet = Set.Make (struct
  type t = term
  let compare = compare_term
end)

(** Does the exact variable [name] occur anywhere in [term]? Shared
    [cse_N] names are globally fresh, so no binder in the traversed
    term can shadow them and a plain occurrence check is
    scope-precise. *)
let rec uses_name name = function
  | TLocated (_, term) -> uses_name name term
  | Var n -> n = name
  | Lambda (_, body) -> uses_name name body
  | Apply (f, x) -> uses_name name f || uses_name name x
  | Delay t -> uses_name name t
  | Force t -> uses_name name t
  | Case (scrutinee, branches) ->
      uses_name name scrutinee || List.exists (uses_name name) branches
  | Constant _ | Error | Builtin _ -> false

(** Order shared bindings so that a definition referencing another
    shared variable is nested INSIDE that variable's binding.

    Why this is needed (PV11b): candidates are keyed by
    DeBruijn-canonicalized forms whose indices are relative to each
    candidate's own root, so the subsumption check above misses
    containment whenever the inner candidate sits under additional
    binders inside the outer one (the canonical indices shift — case
    branches binding [h]/[t] or [a]/[b] are one systematic source).
    Both nested candidates are then kept, and expanding the outer
    definition substitutes [Var inner] inside it. Wrapping the lets in
    map order can place the outer binding OUTSIDE the inner's, leaving
    the outer definition referencing the inner variable out of scope
    ([post-opt] "Free variable (compiler bug): cse_N"). Nesting each
    definition inside the bindings it references restores scope;
    containment is acyclic (a proper subterm is strictly smaller), so
    a dependency-free definition always exists. Tie-broken by the
    incoming map order, so programs without nested candidates keep
    byte-identical output. *)
let order_nested expanded =
  let deps_of name defn =
    List.filter_map
      (fun (other, _) ->
        if other <> name && uses_name other defn then Some other else None)
      expanded
  in
  let remaining =
    ref
      (List.map (fun (name, defn) -> (name, defn, deps_of name defn)) expanded)
  in
  let ordered = ref [] in
  while !remaining <> [] do
    match List.find_opt (fun (_, _, deps) -> deps = []) !remaining with
    | Some (name, defn, _) ->
        ordered := (name, defn) :: !ordered;
        remaining :=
          List.filter_map
            (fun (n, d, deps) ->
              if n = name then None
              else Some (n, d, List.filter (fun m -> m <> name) deps))
            !remaining
    | None ->
        (* Unreachable (containment is acyclic): emit the rest in
           order rather than hang. *)
        ordered :=
          List.rev_map (fun (n, d, _) -> (n, d)) !remaining @ !ordered;
        remaining := []
  done;
  List.rev !ordered

(** Estimate the "weight" of a term (rough node count).
    Only share terms above a minimum weight threshold to avoid overhead
    from sharing tiny expressions where the let-binding costs more than
    the duplication. *)
let rec weight = function
  | TLocated (_, term) -> weight term
  | Var _ | Constant _ | Builtin _ | Error -> 1
  | Lambda (_, body) -> 1 + weight body
  | Apply (f, x) -> 1 + weight f + weight x
  | Delay t -> 1 + weight t
  | Force t -> 1 + weight t
  | Case (scrutinee, branches) ->
      1 + weight scrutinee
      + List.fold_left (fun acc branch -> acc + weight branch) 0 branches

(** Minimum weight for a subterm to be a CSE candidate.
    Below this, the let-binding overhead outweighs the sharing benefit. *)
let min_cse_weight = 4

(** Check if [haystack] contains [needle] as a subterm (recursive search). *)
let rec has_subterm haystack needle =
  if compare_term haystack needle = 0 then true
  else match haystack with
  | TLocated (_, term) -> has_subterm term needle
  | Apply (f, x) -> has_subterm f needle || has_subterm x needle
  | Lambda (_, body) -> has_subterm body needle
  | Delay t -> has_subterm t needle
  | Force t -> has_subterm t needle
  | Case (scrutinee, branches) ->
      has_subterm scrutinee needle
      || List.exists (fun branch -> has_subterm branch needle) branches
  | Var _ | Constant _ | Builtin _ | Error -> false

(** Normalize a term by renaming all lambda-bound variables to canonical
    form (_0, _1, ...) in binding order. Two alpha-equivalent terms will
    produce identical normalized forms. Free variables keep their original
    names, so only terms with the same free variable structure match. *)
let normalize_term term =
  let counter = ref 0 in
  let rec go env = function
    | TLocated (loc, term) -> TLocated (loc, go env term)
    | Var (Name _ as name) ->
        (match List.assoc_opt name env with
         | Some canonical -> Var (DeBruijn canonical)
         | None -> Var name)
    | Var (DeBruijn i) -> Var (DeBruijn i)
    | Lambda ((Name _ as name), body) ->
        let canonical = !counter in
        incr counter;
        Lambda (DeBruijn canonical, go ((name, canonical) :: env) body)
    | Lambda (db, body) -> Lambda (db, go env body)
    | Apply (f, x) -> Apply (go env f, go env x)
    | Delay t -> Delay (go env t)
    | Force t -> Force (go env t)
    | Case (scrutinee, branches) ->
        Case (go env scrutinee, List.map (go env) branches)
    | t -> t
  in
  go [] term

(** Normalized forms of subterms that lie on the program "spine": the
    positions reached from the validator body through strict
    constructors only (Apply operands/functions and Force bodies), after
    stripping the leading parameter lambdas — i.e. positions evaluated
    in every execution. Delay and (inner) Lambda bodies are deferred and
    so are excluded. A non-total candidate is safe to hoist only if it
    occurs here, because then it is already evaluated unconditionally. *)
let spine_norms term =
  let rec strip = function
    | TLocated (_, term) -> strip term
    | Lambda (_, b) -> strip b
    | t -> t
  in
  let acc = ref TermSet.empty in
  let rec walk t =
    acc := TermSet.add (normalize_term t) !acc;
    match t with
    | TLocated (_, term) -> walk term
    | Apply (Lambda (_, body), x) ->
        (* A let-binding `(\x. body) arg`: in strict UPLC the argument and
           the let-body are both always evaluated, so both stay on the
           spine. (A bare, unapplied Lambda body is NOT — that is the
           [Lambda _ -> ()] case below.) *)
        walk body; walk x
    | Apply (f, x) -> walk f; walk x
    | Force t -> walk t
    (* PV11: a case scrutinee is always evaluated; branches are
       conditional like Delay/Lambda bodies, so they stay off the spine. *)
    | Case (scrutinee, _) -> walk scrutinee
    | Delay _ | Lambda _ | Var _ | Constant _ | Error | Builtin _ -> ()
  in
  walk (strip term);
  !acc

(** Replace shared subterms with variable references and wrap in let-bindings.

    Uses alpha-equivalence: subterms that differ only in lambda-bound
    variable names (but have identical structure and free variables)
    are recognized as duplicates and shared.

    Count-aware subsumption: a candidate is only removed if ALL its
    occurrences are within occurrences of a larger candidate. This
    preserves intermediate TailList positions for field chaining. *)
let apply_cse term =
  (* Phase 1: Count occurrences using normalized forms as keys.
     For each normalized key, track (count, first_original_term). *)
  let norm_counts = ref TermMap.empty in
  let rec walk term =
    if not (is_trivial term) && is_pure term && weight term >= min_cse_weight then begin
      let norm = normalize_term term in
      let (count, orig) = match TermMap.find_opt norm !norm_counts with
        | Some (n, orig) -> (n + 1, orig)
        | None -> (1, term)
      in
      norm_counts := TermMap.add norm (count, orig) !norm_counts
    end;
    match term with
    | TLocated (_, inner) -> walk inner
    | Apply (f, x) -> walk f; walk x
    | Lambda (_, body) -> walk body
    | Delay t -> walk t
    | Force t -> walk t
    | Case (scrutinee, branches) ->
        walk scrutinee;
        List.iter walk branches
    | Var _ | Constant _ | Builtin _ | Error -> ()
  in
  walk term;
  (* Phase 2: Select candidates — normalized terms appearing 2+ times *)
  let candidates = TermMap.filter (fun _ (count, _) -> count >= 2) !norm_counts in
  (* Remove subsumed candidates: a candidate whose normalized form is a
     proper subterm of another candidate is redundant — when the larger
     expression is shared, its subterms are automatically shared too. *)
  let candidates =
    let is_subterm_of_any norm =
      TermMap.exists (fun other_norm _ ->
        compare_term other_norm norm <> 0 && has_subterm other_norm norm
      ) candidates
    in
    TermMap.filter (fun norm _ -> not (is_subterm_of_any norm)) candidates
  in
  (* Scope-safety: only hoist candidates whose free variables are all free
     in the whole program. A candidate referencing a locally-bound variable
     (e.g. VESTING_DATUM) cannot be lifted to the outermost scope. *)
  let program_fvs = free_vars term in
  let candidates =
    TermMap.filter (fun _norm (_count, orig) ->
      NameSet.subset (free_vars orig) program_fvs
    ) candidates
  in
  (* Strictness-safety: a candidate is hoisted to the always-evaluated
     outermost scope. For a non-total candidate (one that can abort,
     e.g. a UnConstrData/headList ScriptContext-access chain) that is
     only sound if it is already evaluated on every execution — i.e. it
     occurs on the program spine. Otherwise hoisting could turn a
     conditional abort into an unconditional one and reject a valid
     transaction. Total candidates are always safe. *)
  let spine = spine_norms term in
  let candidates =
    TermMap.filter (fun norm (_count, orig) ->
      is_total orig || TermSet.mem norm spine
    ) candidates
  in
  if TermMap.is_empty candidates then
    term
  else begin
    (* Assign fresh names to each candidate *)
    let bindings = ref [] in
    let name_map = ref TermMap.empty in
    let counter = ref 0 in
    TermMap.iter (fun norm (_count, orig) ->
      let name = fresh_name (Printf.sprintf "cse_%d" !counter) in
      incr counter;
      name_map := TermMap.add norm name !name_map;
      bindings := (name, orig) :: !bindings
    ) candidates;
    let name_map = !name_map in
    let bindings = List.rev !bindings in

    (* Replace all occurrences of alpha-equivalent candidates with Var.
       At each node, normalize and check against the CSE map. *)
    let rec replace term =
      if not (is_trivial term) && weight term >= min_cse_weight then
        let norm = normalize_term term in
        match TermMap.find_opt norm name_map with
        | Some name -> Var name
        | None -> replace_children term
      else replace_children term
    and replace_children = function
      (* A wrapper is the same semantic node, so keep walking in
         [replace_children] mode. Calling [replace] here could match the
         enclosing candidate through location-insensitive comparison and
         create a self-referential CSE definition. *)
      | TLocated (loc, term) -> TLocated (loc, replace_children term)
      | Apply (f, x) -> Apply (replace f, replace x)
      | Lambda (n, body) -> Lambda (n, replace body)
      | Delay t -> Delay (replace t)
      | Force t -> Force (replace t)
      | Case (scrutinee, branches) ->
          Case (replace scrutinee, List.map replace branches)
      | t -> t
    in
    let body = replace term in

    (* Wrap in let-bindings: Apply(Lambda(name, body), definition).
       Use replace_children on definitions to avoid self-referential bindings:
       we want to replace other CSE candidates within a definition, but NOT
       replace the definition itself with its own variable. Each expanded
       definition may then reference another shared variable (missed
       subsumption across binder depths — see [order_nested]), so nest
       the lets dependency-first: every definition lands inside the
       bindings it references. *)
    let expanded =
      List.map (fun (name, defn) -> (name, replace_children defn)) bindings
    in
    let ordered = order_nested expanded in
    List.fold_right
      (fun (name, defn) acc -> Apply (Lambda (name, acc), defn))
      ordered body
  end
