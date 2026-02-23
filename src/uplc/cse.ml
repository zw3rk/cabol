(** Common Subexpression Elimination for UPLC.

    Detects structurally identical subterms that appear multiple times
    and lifts them into shared let-bindings at the outermost scope.

    This is particularly effective for ScriptContext field accesses:
    multiple references to txInfo.mint and txInfo.outputs each generate
    independent UnConstrData→SndPair→TailList→HeadList chains. CSE shares
    the common prefixes, yielding significant size savings.

    Constraints:
    - Only pure terms (no Error) are candidates for sharing
    - Trivial terms (Var, Constant, Builtin) are excluded (sharing adds overhead)
    - Deterministic: uses ordered maps (Map.Make) not hash tables
    - Preserves UPLC evaluation semantics: shared terms are evaluated once *)

open Uplc_ast

(** Structural comparison for UPLC terms — used as Map key.
    Compares names by string only (ignoring unique IDs) for CSE purposes,
    since structurally identical code should be shared regardless of
    the fresh name counter's state. *)
let rec compare_term a b =
  match (a, b) with
  | Var (Name (s1, _)), Var (Name (s2, _)) -> String.compare s1 s2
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
  | Lambda (Name (s1, _), b1), Lambda (Name (s2, _), b2) ->
      let c = String.compare s1 s2 in
      if c <> 0 then c else compare_term b1 b2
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

module TermMap = Map.Make(struct
  type t = term
  let compare = compare_term
end)

(** Check if a term is trivial (not worth sharing — the let-binding
    overhead exceeds the saving from deduplication). *)
let is_trivial = function
  | Var _ | Constant _ | Builtin _ | Error -> true
  | _ -> false

(** Check if a term is pure (contains no Error).
    Only pure terms can be safely shared — Error must execute at its
    original position to preserve validation semantics. *)
let rec is_pure = function
  | Error -> false
  | Apply (f, x) -> is_pure f && is_pure x
  | Lambda (_, body) -> is_pure body
  | Delay t -> is_pure t
  | Force t -> is_pure t
  | Var _ | Constant _ | Builtin _ -> true

(** Estimate the "weight" of a term (rough node count).
    Only share terms above a minimum weight threshold to avoid overhead
    from sharing tiny expressions where the let-binding costs more than
    the duplication. *)
let rec weight = function
  | Var _ | Constant _ | Builtin _ | Error -> 1
  | Lambda (_, body) -> 1 + weight body
  | Apply (f, x) -> 1 + weight f + weight x
  | Delay t -> 1 + weight t
  | Force t -> 1 + weight t

(** Minimum weight for a subterm to be a CSE candidate.
    Below this, the let-binding overhead outweighs the sharing benefit. *)
let min_cse_weight = 4

(** Phase 1: Count subterm occurrences.
    Walks the entire term tree, counting how many times each non-trivial
    pure subterm of sufficient weight appears. *)
let count_occurrences term =
  let counts = ref TermMap.empty in
  let rec walk term =
    (* Count this term if it's a candidate *)
    if not (is_trivial term) && is_pure term && weight term >= min_cse_weight then begin
      let cur = match TermMap.find_opt term !counts with
        | Some n -> n
        | None -> 0
      in
      counts := TermMap.add term (cur + 1) !counts
    end;
    (* Recurse into children *)
    match term with
    | Apply (f, x) -> walk f; walk x
    | Lambda (_, body) -> walk body
    | Delay t -> walk t
    | Force t -> walk t
    | Var _ | Constant _ | Builtin _ | Error -> ()
  in
  walk term;
  !counts

(** Phase 2: Select candidates — subterms that appear 2+ times. *)
let select_candidates counts =
  TermMap.fold (fun term count acc ->
    if count >= 2 then TermMap.add term count acc
    else acc
  ) counts TermMap.empty

(** Check if [haystack] contains [needle] as a subterm (recursive search). *)
let rec has_subterm haystack needle =
  if compare_term haystack needle = 0 then true
  else match haystack with
  | Apply (f, x) -> has_subterm f needle || has_subterm x needle
  | Lambda (_, body) -> has_subterm body needle
  | Delay t -> has_subterm t needle
  | Force t -> has_subterm t needle
  | Var _ | Constant _ | Builtin _ | Error -> false

(** Check if [haystack] contains [needle] as a PROPER subterm (not itself). *)
let contains_subterm haystack needle =
  if compare_term haystack needle = 0 then false
  else has_subterm haystack needle

(** Remove candidate entries that are subterms of other candidates.
    When a larger expression is shared, its subterms are automatically
    shared too, so binding both wastes a let slot.

    For example, if both `SndPair(UnConstrData(ctx))` and
    `UnConstrData(ctx)` are candidates, we prefer the larger one. *)
let remove_subsumed candidates =
  let is_subterm_of_any term =
    TermMap.exists (fun candidate _count ->
      candidate <> term && contains_subterm candidate term
    ) candidates
  in
  TermMap.filter (fun term _count ->
    not (is_subterm_of_any term)
  ) candidates

(** Phase 3: Replace shared subterms with variable references and
    wrap the term in let-bindings for each shared subterm. *)
let apply_cse term =
  let counts = count_occurrences term in
  let candidates = select_candidates counts in
  let candidates = remove_subsumed candidates in
  if TermMap.is_empty candidates then
    term  (* Nothing to share *)
  else begin
    (* Assign fresh names to each candidate *)
    let bindings = ref [] in
    let name_map = ref TermMap.empty in
    let counter = ref 0 in
    TermMap.iter (fun candidate _count ->
      let name = Name (Printf.sprintf "cse_%d" !counter, 0) in
      incr counter;
      name_map := TermMap.add candidate name !name_map;
      bindings := (name, candidate) :: !bindings
    ) candidates;
    let name_map = !name_map in
    let bindings = List.rev !bindings in

    (* Replace all occurrences of candidates with their variable *)
    let rec replace term =
      match TermMap.find_opt term name_map with
      | Some name -> Var name
      | None ->
          match term with
          | Apply (f, x) -> Apply (replace f, replace x)
          | Lambda (n, body) -> Lambda (n, replace body)
          | Delay t -> Delay (replace t)
          | Force t -> Force (replace t)
          | t -> t
    in
    let body = replace term in

    (* Wrap in let-bindings: Apply(Lambda(name, body), definition) *)
    List.fold_right (fun (name, defn) acc ->
      (* Also replace candidates within other candidates' definitions,
         since later candidates may reference earlier ones. *)
      let defn' = replace defn in
      Apply (Lambda (name, acc), defn')
    ) bindings body
  end
