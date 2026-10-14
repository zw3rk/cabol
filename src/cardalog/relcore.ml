(** CardaLog Relational Core — M3 host prototype.

    A *finite, terminating* relational evaluator: typed ground facts,
    nonrecursive Horn rules over moded variables, one mode ([In]), and
    explicit det/set semantics. This is NOT a Prolog VM — there is no
    trail, no choicepoint stack, no search over unbound domains, and
    no on-chain interpreter (see S4-WITNESS-PLACEMENT.md and the
    dossier's §21.3 "No generic Prolog engine").

    What it does, host-side, to compile an accept/reject policy:
      1. evaluate a fixed, acyclic rule set against a finite fact base
         (extensional relations) by nested-loop join, deriving the
         intensional relations — terminating because every join ranges
         over an existing finite relation;
      2. reduce a goal relation to a boolean (holds / does-not-hold);
      3. hand the boolean to [Facts.decision_program] → CPS → UPLC via
         [Compile.compile_from_cps] under [No_fields].

    FORBIDDEN here: unbounded search, recursion, stratified-negation
    engine in UPLC/CPS. Negation-as-failure appears only as a host
    membership check on a fully-derived finite relation. *)

open Cabol_backend

(** {1 Types} *)

(** Typed ground term. Values are the small closed set the prototype
    reasons over; richer types arrive with the surface frontend. *)
type term =
  | TInt of int
  | TStr of string
  | TBool of bool

(** Pretty form used in witness labels and reject messages. *)
let term_to_string = function
  | TInt n -> string_of_int n
  | TStr s -> s
  | TBool true -> "true"
  | TBool false -> "false"

(** Structural equality on [term]. *)
let term_eq (a : term) (b : term) : bool =
  match (a, b) with
  | TInt x, TInt y -> x = y
  | TStr x, TStr y -> String.equal x y
  | TBool x, TBool y -> x = y
  | _ -> false

(** Predicate/policy name. *)
type pred = string

(** A ground atom: predicate applied to ground terms. *)
type atom = {
  pred : pred;
  args : term list;
}

(** Variable id used inside rule bodies/heads. *)
type var = string

(** A term position in a rule body: a ground constant or a variable. *)
type pattern =
  | PConst of term
  | PVar of var

type mode = In [@@warning "-37"]
(** Only [In] in M3: every body variable must be bound to a ground value
    by the time its atom is evaluated. There is no [Out] yet. *)

type determinism =
  | Det        (** exactly one solution, cannot fail *)
  | SemiDet    (** zero or one solution *)
  | Nondet     (** zero or more solutions *)

(** One body goal: predicate applied to patterns, with polarity.

    [g_neg = false] (default) is a positive goal. [g_neg = true] is a
    negated literal (negation-as-failure) of the shape
    [not pred(args)].

    CLOG-4 seed stratification is TRIVIAL by construction (see
    [join_goal] and the [check_mode] note): a negated literal must be
    FULLY GROUND at evaluation time — every variable in it was bound by
    an earlier POSITIVE goal in the same body. The [saturate] preflight
    additionally rejects negated predicates that are rule heads, so the
    legacy evaluator only performs NAF over EXTENSIONAL facts already in
    the base. No recursion, no choicepoints, no search: the negated check
    is a single closed-world membership test on a finite relation. *)
type goal = {
  g_pred : pred;
  g_args : pattern list;
  g_neg : bool;
}

(** Positive-goal constructor shorthand: [pos "p" [PVar "x"]]. *)
let pos (pred : pred) (args : pattern list) : goal =
  { g_pred = pred; g_args = args; g_neg = false }

(** Negated-goal constructor shorthand: [neg "p" [PVar "x"]] models
    [not p(x)]. Use only when [args] will be fully ground by the time
    the goal is reached (CLOG-4 seed stratification). *)
let neg (pred : pred) (args : pattern list) : goal =
  { g_pred = pred; g_args = args; g_neg = true }

(** A nonrecursive Horn rule: [head :- g1, g2, … ].
    Same arity on head and every goal that shares a variable. *)
type rule = {
  name : string;
  head : pred;
  head_args : pattern list;
  body : goal list;
  det : determinism;
}

(** Extensional fact base: predicate name → set of ground atoms.
    Stored as an association list; [pred_atoms] returns [] for unknown
    predicates, so the closed-world assumption holds by construction. *)
type fact_base = (pred * atom list) list

let empty_base : fact_base = []

let pred_atoms (base : fact_base) (p : pred) : atom list =
  match List.assoc_opt p base with Some xs -> xs | None -> []

(** Insert an atom honouring SET semantics (no duplicate tuples). *)
let assert_fact (base : fact_base) (a : atom) : fact_base =
  let exists =
    List.exists
      (fun (x : atom) ->
        String.equal x.pred a.pred
        && List.length x.args = List.length a.args
        && List.for_all2 term_eq x.args a.args)
      (pred_atoms base a.pred)
  in
  if exists then base
  else (a.pred, a :: pred_atoms base a.pred) :: base

(** {1 Mode / well-formedness} *)

(** M3 mode / range-restriction check, extended for CLOG-4 NAF.

    With one mode ([In]) and every body goal an enumerating call over a
    finite extensional relation, the sound safety condition is classical
    Datalog {e range-restriction}: every variable that appears in the
    [head] must also appear in a POSITIVE body atom. A variable that
    only appears in the head would let the rule invent values out of
    thin air — that is the M3-forbidden "unbound" case.

    CLOG-4 negation-as-failure adds two stratification safety rules,
    both of which a trivial seed enforces structurally:

      1. A NEGATED goal does not bind variables. A variable appearing
         ONLY in a negated literal (e.g. [not p(X)] with X unbound) is
         UNSAFE — negation cannot enumerate a domain to negate over.
         Such a rule is rejected.
      2. Therefore every negated literal is fully ground by the time it
         is reached: all of its variables were bound by earlier
         positive goals. The negated check then reduces to a single
         closed-world membership test on a finite relation — no search,
         no choicepoints, no recursion. The [saturate] preflight separately
         enforces that this relation is extensional, rather than a rule
         head; [check_mode] alone only establishes the grounding rule.

    (Positive goals are finite enumerators and may bind their variables. The
    source-order requirement is specifically that a negated goal may consume
    only variables bound by earlier positive goals. The plan is finite because
    every positive goal ranges over a finite relation; negated goals add no
    branches.) *)
let check_mode (rule : rule) : (unit, string) result =
  let head_vars =
    List.filter_map
      (function PVar v -> Some v | _ -> None)
      rule.head_args
  in
  let vars_in_goal (g : goal) =
    List.filter_map (function PVar v -> Some v | _ -> None) g.g_args
  in
  let rec check_body bound = function
    | [] ->
        let free_head =
          List.filter (fun v -> not (List.mem v bound)) head_vars
        in
        if free_head = [] then Ok ()
        else
          Error
            (Printf.sprintf
               "CLOG-E1004 rule %s: head variable(s) %s not bound by body"
               rule.name (String.concat "," free_head))
    | g :: rest ->
        let vars = vars_in_goal g in
        if g.g_neg then
          let unbound = List.filter (fun v -> not (List.mem v bound)) vars in
          if unbound <> [] then
            Error
              (Printf.sprintf
                 "CLOG-E1005 rule %s: negated literal variable(s) %s not bound \
                  by an earlier positive goal (unsafe negation)"
                 rule.name (String.concat "," unbound))
          else check_body bound rest
        else
          let bound' =
            List.fold_left
              (fun acc v -> if List.mem v acc then acc else v :: acc)
              bound vars
          in
          check_body bound' rest
  in
  check_body [] rule.body

(** Structural equality on ground atoms (predicate + args). *)
let atom_eq (a : atom) (b : atom) : bool =
  String.equal a.pred b.pred
  && List.length a.args = List.length b.args
  && List.for_all2 term_eq a.args b.args

(** Deduplicate a list of atoms (SET projection). Order is reverse-stable
    insert order — first occurrence wins relative to fold direction. *)
let distinct_atoms_list (atoms : atom list) : atom list =
  List.fold_left
    (fun acc a -> if List.exists (atom_eq a) acc then acc else a :: acc)
    [] atoms

(** {1 Finite join plan} *)

(** A substitution: variable → ground term. *)
type subst = (var * term) list

let lookup_subst (s : subst) (v : var) : term option = List.assoc_opt v s

(** Resolve a pattern against a substitution, if fully bound. *)
let resolve (s : subst) : pattern -> term option = function
  | PConst t -> Some t
  | PVar v -> lookup_subst s v

(** Evaluate a single POSITIVE goal against a finite relation under
    [subst], producing zero or more extended substitutions (nested-loop
    semijoin).

    Termination: the relation is finite, so this yields a finite list. *)
let join_goal_pos (base : fact_base) (s : subst) (g : goal) : subst list =
  List.filter_map
    (fun (fact : atom) ->
      (* Predicate name must match. *)
      if not (String.equal fact.pred g.g_pred) then None
      else if List.length fact.args <> List.length g.g_args then None
      else
        (* Unify each pattern against the fact's ground term, extending
           [subst]. A variable already bound must match. *)
        let rec unify s2 = function
          | [] -> Some s2
          | (pat, t) :: rest -> (
              match pat with
              | PConst c ->
                  if term_eq c t then unify s2 rest else None
              | PVar v -> (
                  match lookup_subst s2 v with
                  | Some bound ->
                      if term_eq bound t then unify s2 rest else None
                  | None -> unify ((v, t) :: s2) rest))
        in
        match unify s (List.combine g.g_args fact.args) with
        | Some s' -> Some s'
        | None -> None)
    (pred_atoms base g.g_pred)

(** Closed-world membership of a ground atom in [base] (SET semantics).

    Defined before [join_goal] so NAF can use it without a forward
    reference. [goal_holds] below is the public alias. *)
let atom_member (base : fact_base) ~(pred : pred) ~(args : term list) : bool =
  List.exists
    (fun (a : atom) ->
      String.equal a.pred pred
      && List.length a.args = List.length args
      && List.for_all2 term_eq a.args args)
    (pred_atoms base pred)

(** Evaluate a single goal against a finite relation under [subst].

    POSITIVE goals ([g_neg = false]) are the nested-loop semijoin
    [join_goal_pos].

    NEGATED goals ([g_neg = true], i.e. [not pred(args)]) are a
    closed-world membership FILTER: they succeed iff the ground atom
    does NOT hold. By the [check_mode] source-order rule, a negated
    literal is fully ground by the time it is reached (every variable
    bound by an earlier positive goal), so this is a single membership
    test — no enumeration, no search, no new substitutions. [saturate]
    preflight rejects rule-head callees before this legacy membership
    check runs. The substitution passes through unchanged when the test
    succeeds. *)
let join_goal (base : fact_base) (s : subst) (g : goal) : subst list =
  if not g.g_neg then join_goal_pos base s g
  else
    (* Negated literal: resolve every pattern (must be fully ground). *)
    let args = List.map (resolve s) g.g_args in
    if List.mem None args then
      (* Should be unreachable after [check_mode], but fail closed:
         an unbound negated variable means we cannot test membership, so
         the negated goal does not contribute a branch. *)
      []
    else
      let ground_args = List.filter_map (fun x -> x) args in
      if atom_member base ~pred:g.g_pred ~args:ground_args then []
      (* atom holds → [not pred(..)] fails *)
      else [ s ]

(** Full nested-loop join over a goal list. Returns the set of
    satisfying substitutions. Finitely terminating by induction on
    goal list length (each step ranges over a finite relation). *)
let rec join_all (base : fact_base) (s : subst) : goal list -> subst list =
  function
  | [] -> [ s ]
  | g :: rest ->
      let next = join_goal base s g in
      List.concat_map (fun s' -> join_all base s' rest) next

(** Derive the head atoms for one rule against [base]. Finitely many.
    Results are SET-projected (duplicate head propositions collapse). *)
let derive_rule (base : fact_base) (rule : rule) : atom list =
  match check_mode rule with
  | Error msg ->
      invalid_arg msg
  | Ok () ->
      let substs = join_all base [] rule.body in
      let raw =
        List.filter_map
          (fun s ->
            let args = List.filter_map (resolve s) rule.head_args in
            if List.length args = List.length rule.head_args then
              Some { pred = rule.head; args }
            else None)
          substs
      in
      distinct_atoms_list raw

(** CLOG-1 — determinism check against a finite base (dossier §7.2/§7.3).

    After a successful mode check, derive the head solutions and compare
    the DISTINCT head-atom count to the declared [det]:

      - [SemiDet]: zero or one distinct solution (CLOG-E1208 if > 1)
      - [Nondet]: zero or more distinct solutions
      - [Det]: exactly one distinct solution (CLOG-E1209 if 0 or > 1)

    This is the host-side duplicate-derivation guard: a rule declared
    [semidet] that invents two different head atoms on a base is rejected
    rather than silently treating the predicate as multi/nondet. Set
    projection in [derive_rule] already collapses identical propositions;
    this check fires only on genuinely distinct solutions. *)
let check_determinism (base : fact_base) (rule : rule) : (unit, string) result =
  match check_mode rule with
  | Error e -> Error e
  | Ok () ->
      let n = List.length (derive_rule base rule) in
      match rule.det with
      | SemiDet when n > 1 ->
          Error
            (Printf.sprintf
               "CLOG-E1208 rule %s: declared semidet but %d distinct solutions"
               rule.name n)
      | Det when n <> 1 ->
          Error
            (Printf.sprintf
               "CLOG-E1209 rule %s: declared det but got %d solutions" rule.name
               n)
      | Det | SemiDet | Nondet -> Ok ()

(** {1 Fixpoint — but bounded to nonrecursive layers} *)

(** Reject NAF over any predicate that is intensional in this rule set.

    [saturate_step] intentionally preserves legacy sequential folding, so
    allowing a rule-head predicate under NAF would make the result depend on
    rule order. The typed Planner owns actual stratification; this validator
    is only the conservative fail-closed boundary for legacy RelCore. *)
let validate_negated_dependencies (rules : rule list) : unit =
  let heads = List.sort_uniq String.compare (List.map (fun r -> r.head) rules) in
  let is_head pred = List.mem pred heads in
  let conflicts =
    List.concat_map
      (fun rule ->
        List.filter_map
          (fun goal ->
            if goal.g_neg && is_head goal.g_pred then
              Some (rule.head, goal.g_pred, rule.name)
            else None)
          rule.body)
      rules
  in
  let compare_conflicts (caller_a, callee_a, name_a)
      (caller_b, callee_b, name_b) =
    let by_caller = String.compare caller_a caller_b in
    if by_caller <> 0 then by_caller
    else
      let by_callee = String.compare callee_a callee_b in
      if by_callee <> 0 then by_callee else String.compare name_a name_b
  in
  match List.sort compare_conflicts conflicts with
  | [] -> ()
  | (caller, callee, rule_name) :: _ ->
      invalid_arg
        (Printf.sprintf
           "CLOG-E2201 rule %s: caller %s negates intensional callee %s; legacy RelCore.saturate requires extensional negated predicates"
           rule_name caller callee)

(** One saturation step: derive head atoms for every rule and add them
    to the base (set semantics). Returns [base, added] where [added] is
    the count of new atoms — used to prove termination. *)
let saturate_step (base : fact_base) (rules : rule list) :
    fact_base * int =
  List.fold_left
    (fun (b, count) rule ->
      let derived = derive_rule b rule in
      let b' = List.fold_left assert_fact b derived in
      let new_count =
        List.length (pred_atoms b' rule.head)
        - List.length (pred_atoms b rule.head)
      in
      (b', count + new_count))
    (base, 0) rules

(** Saturate the base by repeating [saturate_step] until a fixpoint.

    For NONRECURSIVE rules this terminates in one step with [added = 0]
    on the second. We cap iterations at [max_steps] as a hard
    termination guard; a recursive rule set that does not converge
    raises — this is the FORBIDDEN case (see S4 note). *)
let saturate ?(max_steps = 64) (base : fact_base) (rules : rule list) :
    fact_base =
  validate_negated_dependencies rules;
  let rec loop n b =
    if n <= 0 then
      (* Exceeded the iteration cap: a recursive/stratified engine is
         out of scope for M3. Fail loud rather than emit a partial
         derivation. *)
      failwith
        "CardaLog.RelCore.saturate: did not converge within max_steps \
         (recursive rule set? M3 forbids this — see S4-WITNESS-PLACEMENT)"
    else
      let b', added = saturate_step b rules in
      if added = 0 then b' else loop (n - 1) b'
  in
  loop max_steps base

(** {1 Goal relation / decision} *)

(** Holds query on a (possibly saturated) base: membership with SET
    semantics. Public alias of [atom_member]. *)
let goal_holds = atom_member

(** {1 CLOG-4 seed — negation-as-failure over finite extensional facts}

    Stratified negation as a HOST closed-world membership check:
    [not_holds] is literally [not (goal_holds …)]. Rule-based NAF is kept
    extensional by the [saturate] preflight; [check_mode] only checks that
    its variables are ground in source order. No Prolog VM, no choicepoints,
    no recursion. *)

(** Negation-as-failure: a ground atom does NOT hold in [base].

    This is classical closed-world [not (goal_holds base pred args)].
    Finitely terminating because [goal_holds] is a single finite
    membership test. *)
let not_holds (base : fact_base) ~(pred : pred) ~(args : term list) : bool =
  not (goal_holds base ~pred ~args)

(** {1 CLOG-3 — Host RelCore aggregates over finite relations}

    Aggregates are evaluated HOST-SIDE over the finite relation for a
    predicate. The on-chain residual stays a plain accept/reject program
    (see [compile_decision]); no aggregation runs in UPLC. *)

(** Cardinality of the finite relation for [pred] (SET semantics).

    Because [assert_fact] already dedups, this is just the size of
    [pred_atoms base pred]; duplicate tuples never inflate the count. *)
let count_atoms (base : fact_base) (p : pred) : int =
  List.length (pred_atoms base p)

(** Sum of the [TInt] values at argument index [col] over all atoms of [pred].

    Policy: FAIL LOUD. Raises [Invalid_argument] when:
      - [col] is out of range for some atom (arity mismatch), or
      - some atom's value at [col] is not a [TInt] (type mismatch).

    CardaLog is a typed relational core: silent skipping would hide a
    schema or type error in the fact base. The aggregate is only defined
    over a uniformly integer-typed column of a finite relation. *)
let sum_int_column (base : fact_base) (p : pred) ~(col : int) : int =
  List.fold_left
    (fun acc (a : atom) ->
      match List.nth_opt a.args col with
      | None ->
          invalid_arg
            (Printf.sprintf
               "CardaLog.RelCore.sum_int_column: pred %s col %d out of range \
                (atom arity %d)"
               p col (List.length a.args))
      | Some (TInt n) -> acc + n
      | Some other ->
          invalid_arg
            (Printf.sprintf
               "CardaLog.RelCore.sum_int_column: pred %s col %d is not TInt (%s)"
               p col (term_to_string other)))
    0 (pred_atoms base p)

(** {1 CLOG-3 bags — explicit multiset relations (dossier §8.2)}

    Default relations have SET semantics ([assert_fact] dedups). When
    multiplicity is the subject of a rule (e.g. three identical payment
    obligations), use [assert_bag_fact]: each insert appends even if a
    duplicate tuple already exists. [count_bag_atoms] counts with
    multiplicity; [distinct_of] projects a bag back to a set (the
    explicit bag→set conversion the dossier names). Aggregates over a
    bag base ([sum_int_column], [count_bag_atoms]) see every row.

    Residual still lowers via [compile_decision] — bag evaluation is
    host-side only. *)

(** Insert an atom under BAG semantics (always append; duplicates kept). *)
let assert_bag_fact (base : fact_base) (a : atom) : fact_base =
  (a.pred, a :: pred_atoms base a.pred) :: base

(** Cardinality under bag semantics — counts duplicate tuples. On a SET
    base this equals [count_atoms]; after [assert_bag_fact] dups inflate
    the count. *)
let count_bag_atoms (base : fact_base) (p : pred) : int =
  List.length (pred_atoms base p)

(** Project the bag for [pred] to a SET (distinct tuples). Explicit
    bag→set conversion; has its own cost in a future cost model. *)
let distinct_of (base : fact_base) (p : pred) : atom list =
  distinct_atoms_list (pred_atoms base p)

(** {1 Witness — host derivation label} *)

(** Build the stable witness label string for a goal atom against a
    saturated base. Mirrors [Facts.witness_label] but on typed terms.

      [witness:<pred>(a,b)]            when the atom holds
      [witness:missing:<pred>(a,b)]    when it does not *)
let witness_label (base : fact_base) ~(pred : pred) ~(args : term list) :
    string =
  let args_s = String.concat "," (List.map term_to_string args) in
  let atom_s = Printf.sprintf "%s(%s)" pred args_s in
  if goal_holds base ~pred ~args then "witness:" ^ atom_s
  else "witness:missing:" ^ atom_s

(** CLOG-0 explanation tree (host): finite lines describing saturation
    decision for a goal — not source-text heuristics. *)
let explain_goal (base : fact_base) (rules : rule list) ~(pred : pred)
    ~(args : term list) : string list =
  let base' = saturate base rules in
  let holds = goal_holds base' ~pred ~args in
  let atom_s =
    Printf.sprintf "%s(%s)" pred
      (String.concat "," (List.map term_to_string args))
  in
  let rule_lines =
    List.mapi
      (fun i (r : rule) ->
        Printf.sprintf "rule[%d] %s (body goals=%d det=%s)" i r.head
          (List.length r.body)
          (match r.det with
           | Det -> "det"
           | SemiDet -> "semidet"
           | Nondet -> "nondet"))
      rules
  in
  [ "goal " ^ atom_s ]
  @ rule_lines
  @ [
      Printf.sprintf "facts_after_saturate=%d" (List.length base');
      (if holds then "decision ACCEPT" else "decision REJECT");
      "witness " ^ witness_label base' ~pred ~args;
    ]

(** Host recheck invariant. Given a goal atom [(pred, args)] and the
    label produced for it, verify:

      - the label is the success form [witness:P(..)] (not [missing:]);
      - and [P(args)] currently holds in [base].

    This is the host-side statement of dossier §12.2 "On-chain witness":
    a label never carries trust by itself — acceptance is backed by a
    real derivation in the current base. The on-chain code re-derives
    the decision independently (see S4-WITNESS-PLACEMENT.md). *)
let witness_recheck (base : fact_base) ~(pred : pred) ~(args : term list)
    (label : string) : bool =
  let success_prefix = "witness:" in
  if not
       (String.length label > String.length success_prefix
       && String.starts_with ~prefix:success_prefix label)
  then false
  else
    let rest = String.sub label (String.length success_prefix)
        (String.length label - String.length success_prefix)
    in
    (* A "missing:" label is an explicit failure claim. *)
    if String.starts_with ~prefix:"missing:" rest then false
    else
      (* The label must name the same predicate we are rechecking, and
         the atom must actually hold. The full term rendering in the
         label is for humans; correctness rests on [goal_holds]. *)
      let label_pred =
        match String.index_opt rest '(' with
        | Some i -> String.sub rest 0 i
        | None -> rest
      in
      String.equal label_pred pred && goal_holds base ~pred ~args

(** {1 Relational accept policy → CPS} *)

let span_for (name : string) : Cps_builder.span =
  Cps_builder.synthetic_span ~filename:("cardalog-relcore:" ^ name) ()

(** CardaLog residual compile config. [emit_source_map = false] is the honest
    default: every residual in this module is hand-built with [Cps_builder]
    (see [span_for] → [synthetic_span]), so there is no source-text location
    table to emit — a Class-A source map would be empty theater. DEF-012:

    - [Backend_input.source_map_locs = None] on each residual compile is
      INTENTIONAL for the same reason — the residual CPS terms carry no
      real source positions, so [None] says "no map" honestly rather than
      fabricating an empty one.
    - Prefer [emit_source_map = true] only when a real source map exists
      (e.g. the substrate [Residual_list_rec] config sets it [true] under
      its own config; the DEF-009 N>8 path inherits that). Do NOT flip this
      to [true] for the hand-built residuals here without first supplying
      real [source_map_locs]. *)
let cardalog_config () : Backend_config.t =
  let c = Backend_config.default () in
  {
    c with
    language_id = "cardalog";
    language_version = "0.0.0";
    compiler_version = "cardalog-relcore";
    deterministic_seed = "cardalog-relcore";
    emit_source_map = false;
    residual_mode = Some Backend_artifacts.Host_fold;
  }

(** Residual list-walk / sum-threshold compiles (W8-004 honesty). *)
let cardalog_residual_config () : Backend_config.t =
  let c = cardalog_config () in
  { c with residual_mode = Some Backend_artifacts.Residual }

(** {1 Source-map honesty policy (DEF-012)

    Every residual compile in this module builds its CPS term with
    [Cps_builder] under a [synthetic_span] (see [span_for]): the terms are
    assembled programmatically, not lowered from CardaLog source text.
    Consequently the residuals carry NO Class-A source-position table.

    Honesty rules (applied uniformly below):
    - [Backend_input.source_map_locs] is set to [None] — not an empty map —
      so the compiler is told "there is no source map" rather than handed
      an empty one. An empty map would be theater: it would look like a
      source map (so a reviewer might trust it) but map nothing.
    - [cardalog_config] sets [emit_source_map = false] to match: emitting a
      map from synthetic spans would misrepresent the residual's origin.
    - When a real source map IS available — e.g. a substrate residual with
      its own config like [Residual_list_rec] (used by the DEF-009 N>8
      path) — [emit_source_map = true] is the right choice. The rule is
      "emit iff the locations are real", not "always/never". *)

(** Lower a host-derived boolean decision to a plain accept/reject CPS
    program and compile it.

    This is the shared residual shape for every CardaLog host policy
    (CLOG-2 goals, CLOG-3 aggregates, CLOG-4 NAF): the host evaluates
    the relational query to a single [bool], then this emits a
    [halt unit] (accept) or [error] (reject) program under [No_fields].
    On-chain code does no relational search. *)
let compile_decision_with ?requested_optimization ?config ~(name : string) ~(holds : bool)
    ~(reject_message : string) () : Compile.compile_outcome =
  let program =
    let sp = span_for name in
    let body =
      if holds then Cps_builder.halt sp (Cps_builder.unit sp)
      else Cps_builder.error sp reject_message
    in
    Cps_builder.program ~name ~params:[ "ctx" ] ~body ()
  in
  let config = Option.value config ~default:(cardalog_config ()) in
  let input : Backend_input.t =
    {
      program;
      source_files = [];
      field_strategy = No_fields;
      language_id = "cardalog";
      language_version = "0.0.0";
      purpose = Some Cabol_kernel.Script_context.Spending;
      (* DEF-012: [None], not an empty map — the residual CPS is hand-built
         (synthetic spans), so there is no Class-A source map to emit. See
         the "Source-map honesty policy" section above. *)
      source_map_locs = None;
    }
  in
  Compile.compile_from_cps ?requested_optimization config input

(** Compile an accept/reject decision from a saturated base and a goal.

    This is the C01/C02-style relational accept policy: the goal
    relation is derived host-side from the fact base + rule set, then a
    plain accept/reject program is compiled via [compile_decision] under
    [No_fields]. On-chain code does no relational search. *)
let compile_decision ?config ~name ~holds ~reject_message __p1 =
  compile_decision_with ?config ~name ~holds ~reject_message __p1

let compile_policy_with ?requested_optimization ?config ~(name : string) (base : fact_base) (rules : rule list)
    ~(goal_pred : pred) ~(goal_args : term list)
    ~(reject_message : string) : Compile.compile_outcome =
  let base' = saturate base rules in
  let holds = goal_holds base' ~pred:goal_pred ~args:goal_args in
  compile_decision_with ?requested_optimization ?config ~name ~holds ~reject_message ()

(** Same as [compile_policy] but the reject message embeds the witness
    label for the missing goal. *)
let compile_policy ?config ~name __p1 __p2 ~goal_pred ~goal_args ~reject_message =
  compile_policy_with ?config ~name __p1 __p2 ~goal_pred ~goal_args ~reject_message

let compile_policy_with_witness_with ?requested_optimization ?config ~(name : string) (base : fact_base)
    (rules : rule list) ~(goal_pred : pred) ~(goal_args : term list) :
    Compile.compile_outcome =
  let base' = saturate base rules in
  let holds = goal_holds base' ~pred:goal_pred ~args:goal_args in
  let reject =
    if holds then ""
    else "not proven: " ^ witness_label base' ~pred:goal_pred ~args:goal_args
  in
  compile_policy_with ?requested_optimization ?config ~name base rules ~goal_pred ~goal_args
    ~reject_message:reject

(** {1 M3 fixtures} *)

(** A two-body join rule with a SHARED variable — the M3 distinguishing
    feature over D2's single-arg-vector shape.

      signer_role(Role, Who) :- role_holder(Role, Who), signer(Who).

    [Who] is bound by the first goal and consumed by the second; this
    is a genuine (nested-loop, finite) join. *)
let compile_policy_with_witness ?config ~name __p1 __p2 ~goal_pred ~goal_args =
  compile_policy_with_witness_with ?config ~name __p1 __p2 ~goal_pred ~goal_args

let rule_signer_role : rule =
  {
    name = "signer_role";
    head = "signer_role";
    head_args = [ PVar "r"; PVar "w" ];
    body =
      [
        pos "role_holder" [ PVar "r"; PVar "w" ];
        pos "signer" [ PVar "w" ];
      ];
    det = SemiDet;
  }

(** Fact base fixture: alice holds admin and is a signer; bob holds
    admin but is NOT a signer → [signer_role(admin, alice)] derives,
    [signer_role(admin, bob)] does not. *)
let fixture_signer_role () : fact_base =
  empty_base
  |> fun b -> assert_fact b { pred = "role_holder"; args = [ TStr "admin"; TStr "alice" ] }
  |> fun b -> assert_fact b { pred = "role_holder"; args = [ TStr "admin"; TStr "bob" ] }
  |> fun b -> assert_fact b { pred = "signer"; args = [ TStr "alice" ] }

(** A det rule (exactly one solution) over an integer-keyed relation. *)
let rule_even_double : rule =
  {
    name = "even_double";
    head = "even_double";
    head_args = [ PVar "x"; PVar "y" ];
    body =
      [
        pos "even" [ PVar "x" ];
        pos "double" [ PVar "x"; PVar "y" ];
      ];
    det = Det;
  }

let fixture_even_double () : fact_base =
  empty_base
  |> fun b -> assert_fact b { pred = "even"; args = [ TInt 2 ] }
  |> fun b -> assert_fact b { pred = "even"; args = [ TInt 4 ] }
  |> fun b -> assert_fact b { pred = "double"; args = [ TInt 2; TInt 4 ] }
  |> fun b -> assert_fact b { pred = "double"; args = [ TInt 4; TInt 8 ] }

(** CLOG-2 recovery-vault style policy (host finite join → CPS).

    [vault_recover(Vault, Who)] holds when:
      authorized(Vault, Who) ∧ recovery_open(Vault)

    Facts encode a teaching recovery vault: vault [v1] open for [alice]
    only; [bob] authorized on a closed vault does not recover. *)
let rule_vault_recover : rule =
  {
    name = "vault_recover";
    head = "vault_recover";
    head_args = [ PVar "v"; PVar "w" ];
    body =
      [
        pos "authorized" [ PVar "v"; PVar "w" ];
        pos "recovery_open" [ PVar "v" ];
      ];
    det = SemiDet;
  }

let fixture_recovery_vault () : fact_base =
  empty_base
  |> fun b ->
  assert_fact b
    { pred = "authorized"; args = [ TStr "v1"; TStr "alice" ] }
  |> fun b ->
  assert_fact b
    { pred = "authorized"; args = [ TStr "v2"; TStr "bob" ] }
  |> fun b ->
  assert_fact b { pred = "recovery_open"; args = [ TStr "v1" ] }

(** Compile the recovery-vault accept policy for [(Vault, Who)]. *)
let compile_recovery_vault_with ?requested_optimization ?config ~(name : string) ~(vault : string)
    ~(who : string) () : Compile.compile_outcome =
  let base = fixture_recovery_vault () in
  compile_policy_with_witness_with ?requested_optimization ?config ~name base [ rule_vault_recover ]
    ~goal_pred:"vault_recover"
    ~goal_args:[ TStr vault; TStr who ]

(** CLOG-2 second finite policy — signer-role two-body join.

    A SECOND distinct policy on the shipped compile path, proving the
    substrate generalizes beyond the single recovery-vault fixture:
    [signer_role(Role, Who)] holds when [role_holder(Role, Who)] and
    [signer(Who)] both hold. This is the M3 distinguishing shape — a
    genuine nested-loop join with a SHARED variable ([Who]) bound by the
    first goal and consumed by the second. Accept/reject are compiled by
    the same [compile_policy_with_witness] lowering used for the vault. *)
let compile_recovery_vault ?config ~name ~vault ~who __p1 =
  compile_recovery_vault_with ?config ~name ~vault ~who __p1

let compile_signer_role_with ?requested_optimization ?config ~(name : string) ~(role : string)
    ~(who : string) () : Compile.compile_outcome =
  let base = fixture_signer_role () in
  compile_policy_with_witness_with ?requested_optimization ?config ~name base [ rule_signer_role ]
    ~goal_pred:"signer_role"
    ~goal_args:[ TStr role; TStr who ]

(** {1 CLOG-3 fixtures — aggregate policies}

    Host aggregates over a finite relation, then a plain accept/reject
    residual via [compile_decision]. On-chain code does no aggregation:
    the host computes the aggregate to a single boolean decision. *)

(** Fixture: a finite bag of payment amounts.

      payment(1, 100), payment(2, 40), payment(3, 60)

    Sum of the amount column (col 1) is [100 + 40 + 60 = 200]. Used by
    the count/sum aggregate tests. SET semantics: atoms are distinct by
    (id, amount). *)
let compile_signer_role ?config ~name ~role ~who __p1 =
  compile_signer_role_with ?config ~name ~role ~who __p1

let fixture_payments () : fact_base =
  empty_base
  |> fun b -> assert_fact b { pred = "payment"; args = [ TInt 1; TInt 100 ] }
  |> fun b -> assert_fact b { pred = "payment"; args = [ TInt 2; TInt 40 ] }
  |> fun b -> assert_fact b { pred = "payment"; args = [ TInt 3; TInt 60 ] }

(** Fixture: a finite set of score facts (single integer column).

      score(7), score(9)

    Sum = 16, count = 2. *)
let fixture_scores () : fact_base =
  empty_base
  |> fun b -> assert_fact b { pred = "score"; args = [ TInt 7 ] }
  |> fun b -> assert_fact b { pred = "score"; args = [ TInt 9 ] }

(** Aggregate-threshold accept policy on the payments fixture.

    Accepts iff [sum_int_column payments ~col:1 >= threshold]; rejects
    otherwise. The sum is computed host-side and the residual is a plain
    [compile_decision] accept/reject program. *)
let compile_payment_sum_threshold_with ?requested_optimization ?config ~(name : string) ~(threshold : int) ()
    : Compile.compile_outcome =
  let base = fixture_payments () in
  let total = sum_int_column base "payment" ~col:1 in
  let holds = total >= threshold in
  let reject_message =
    Printf.sprintf "payment sum %d below threshold %d" total threshold
  in
  compile_decision_with ?requested_optimization ?config ~name ~holds ~reject_message ()

(** Count-threshold accept policy on the payments fixture.

    Accepts iff [count_atoms payments >= needed]; rejects otherwise.
    Distinct from the sum policy: counts atoms (rows), not amounts. *)
let compile_payment_sum_threshold ?config ~name ~threshold __p1 =
  compile_payment_sum_threshold_with ?config ~name ~threshold __p1

let compile_payment_count_threshold_with ?requested_optimization ?config ~(name : string) ~(needed : int) ()
    : Compile.compile_outcome =
  let base = fixture_payments () in
  let n = count_atoms base "payment" in
  let holds = n >= needed in
  let reject_message =
    Printf.sprintf "payment count %d below needed %d" n needed
  in
  compile_decision_with ?requested_optimization ?config ~name ~holds ~reject_message ()

(** Fixture: a finite BAG of payment obligations with multiplicity.

      obligation(alice, 10) × 3, obligation(bob, 20) × 1

    Bag count of [obligation] = 4; distinct count = 2; bag sum of col 1
    = 10+10+10+20 = 50. Used by the CLOG-3 bag residual. *)
let compile_payment_count_threshold ?config ~name ~needed __p1 =
  compile_payment_count_threshold_with ?config ~name ~needed __p1

let fixture_obligation_bag () : fact_base =
  let row who amt =
    { pred = "obligation"; args = [ TStr who; TInt amt ] }
  in
  empty_base
  |> fun b -> assert_bag_fact b (row "alice" 10)
  |> fun b -> assert_bag_fact b (row "alice" 10)
  |> fun b -> assert_bag_fact b (row "alice" 10)
  |> fun b -> assert_bag_fact b (row "bob" 20)

(** Bag-count threshold policy: accept iff bag cardinality ≥ [needed].

    Host evaluates [count_bag_atoms] over [fixture_obligation_bag]; the
    residual is a plain [compile_decision] program (no bag engine in
    UPLC). *)
let compile_obligation_bag_count_threshold_with ?requested_optimization ?config ~(name : string)
    ~(needed : int) () : Compile.compile_outcome =
  let base = fixture_obligation_bag () in
  let n = count_bag_atoms base "obligation" in
  let holds = n >= needed in
  let reject_message =
    Printf.sprintf "obligation bag count %d below needed %d" n needed
  in
  compile_decision_with ?requested_optimization ?config ~name ~holds ~reject_message ()

(** {1 CLOG-3 — host all/any quantifiers over finite relations}

    A small host quantifier over a finite relation: a boolean flag column
    (argument index [col]) holds [TBool true]/[TBool false] per atom, and
    [all_holds]/[any_holds] reduce the relation to a single boolean — the
    dossier §8.3 aggregate-shape "all/any" over a typed relation.

    Closed-world, finite, det: no search, no recursion. The on-chain residual
    stays a plain accept/reject program (see [compile_quantifier]). Fails loud
    on a non-[TBool] flag column or an out-of-range [col], matching
    [sum_int_column]. *)

(** [all_holds base ~pred ~col] iff EVERY atom of [pred] has [TBool true] at
    [col]. Vacuously [true] on an empty relation (the closed-world reading:
    nothing contradicts the universal). *)
let compile_obligation_bag_count_threshold ?config ~name ~needed __p1 =
  compile_obligation_bag_count_threshold_with ?config ~name ~needed __p1

let all_holds (base : fact_base) ~(pred : pred) ~(col : int) : bool =
  List.for_all
    (fun (a : atom) ->
      match List.nth_opt a.args col with
      | None ->
          invalid_arg
            (Printf.sprintf
               "CardaLog.RelCore.all_holds: pred %s col %d out of range (arity %d)"
               pred col (List.length a.args))
      | Some (TBool b) -> b
      | Some other ->
          invalid_arg
            (Printf.sprintf
               "CardaLog.RelCore.all_holds: pred %s col %d is not TBool (%s)"
               pred col (term_to_string other)))
    (pred_atoms base pred)

(** [any_holds base ~pred ~col] iff SOME atom of [pred] has [TBool true] at
    [col]. Vacuously [false] on an empty relation. Short-circuits. *)
let any_holds (base : fact_base) ~(pred : pred) ~(col : int) : bool =
  List.exists
    (fun (a : atom) ->
      match List.nth_opt a.args col with
      | None ->
          invalid_arg
            (Printf.sprintf
               "CardaLog.RelCore.any_holds: pred %s col %d out of range (arity %d)"
               pred col (List.length a.args))
      | Some (TBool b) -> b
      | Some other ->
          invalid_arg
            (Printf.sprintf
               "CardaLog.RelCore.any_holds: pred %s col %d is not TBool (%s)"
               pred col (term_to_string other)))
    (pred_atoms base pred)

(** CLOG-3 all/any fixture — a finite relation of boolean flags:

      gate(a, true), gate(b, false), gate(c, true)

    [all_holds gate ~col:1] is [false] (b is false); [any_holds gate ~col:1]
    is [true]. Used by the all/any host + policy tests. *)
let fixture_gates () : fact_base =
  empty_base
  |> fun b -> assert_fact b { pred = "gate"; args = [ TStr "a"; TBool true ] }
  |> fun b -> assert_fact b { pred = "gate"; args = [ TStr "b"; TBool false ] }
  |> fun b -> assert_fact b { pred = "gate"; args = [ TStr "c"; TBool true ] }

(** Host-evaluate an all/any quantifier to a boolean, then lower to a plain
    accept/reject program via [compile_decision]. On-chain code does no
    quantification; the host reduces the relation to a single [bool].

    [kind = `All] → accept iff [all_holds]; [`Any] → accept iff [any_holds]. *)
let compile_quantifier_with ?requested_optimization ?config ~(name : string) (base : fact_base)
    ~(kind : [ `All | `Any ]) ~(pred : pred) ~(col : int) () :
    Compile.compile_outcome =
  let holds =
    match kind with `All -> all_holds base ~pred ~col | `Any -> any_holds base ~pred ~col
  in
  let reject_message =
    Printf.sprintf "quantifier %s %s/%d not satisfied"
      (match kind with `All -> "all" | `Any -> "any")
      pred col
  in
  compile_decision_with ?requested_optimization ?config ~name ~holds ~reject_message ()

(** {1 W6 — residual bag/relation sum under BE-009}

    The CLOG-3 aggregate policies above lower a HOST-computed boolean to a
    plain accept/reject program. That is honest but does no work on-chain:
    the sum itself never appears in UPLC. W6 advances the residual so the
    accept/reject OUTCOME is decided by residual UPLC that actually folds a
    [List Data] of [IData] integers and compares the sum to a threshold.

    Host may extract the amount list from a fact base (or bag); the decision
    must come from residual [Eval_reference] on the compiled UPLC, not from a
    host boolean. The list-walk CPS is built locally here (no [cabol.pascard]
    dependency) using BE-009 builtins: [PMkNilData]/[PIData]/[PMkCons] to build
    the list, [PHeadList]/[PTailList]/[PUnIData]/[PAdd] to fold it (unrolled,
    N ≤ [max_residual_sum_n]), and [PLte] for the threshold test. *)

(** Local alias so the residual builders below read like [Cps_builder.mli],
    which already uses [Cps_ast] unqualified (it does [open Cabol_cps]).
    This module does NOT open [Cabol_cps], so the alias scopes the name to
    the residual section only. *)
let compile_quantifier ?config ~name __p1 ~kind ~pred ~col __p2 =
  compile_quantifier_with ?config ~name __p1 ~kind ~pred ~col __p2

module Cps_ast = Cabol_cps.Cps_ast

(** Hard cap on the unrolled residual list-walk fold. Mirrors the bound in
    the WO ("unrolled N ≤ 8"); longer lists need a real on-chain engine,
    which is out of scope (see AUDIT-PREVIEW open items). *)
let max_residual_sum_n = 8

(** Threshold test continuation: [PLte threshold sum → unit | error].

    Shared by the empty-list and walked-list paths. The decision is made
    here, in residual UPLC, not host-side. *)
let residual_threshold_check (sp : Cps_builder.span) ~(reject_message : string)
    ~(threshold : int) (acc_var : string) : Cps_ast.term =
  let k_lte = "k_lte" in
  Cps_builder.letcont sp k_lte [ "ok" ]
    (Cps_builder.if_ sp (Cps_builder.var sp "ok")
       (Cps_builder.halt sp (Cps_builder.unit sp))
       (Cps_builder.error sp reject_message))
    (Cps_builder.prim sp Cps_ast.PLte
       [ Cps_builder.int sp threshold; Cps_builder.var sp acc_var ]
       k_lte)

(** Unrolled residual walk over a built [List Data].

    Each step: [headList lst], [tailList lst], [unIData head], [add acc i].
    No recursive letcont (codegen forbids a free recursive continuation); the
    unroll count is the finite list length. After [remain] steps the sum is
    in [acc_var] and we branch on the threshold. *)
let rec residual_walk_sum (sp : Cps_builder.span) ~(reject_message : string)
    ~(threshold : int) (lst_var : string) (acc_var : string) (remain : int) :
    Cps_ast.term =
  if remain = 0 then residual_threshold_check sp ~reject_message ~threshold acc_var
  else
    let k_head = Printf.sprintf "k_h_%d" remain in
    let k_tail = Printf.sprintf "k_t_%d" remain in
    let k_uni = Printf.sprintf "k_u_%d" remain in
    let k_add = Printf.sprintf "k_a_%d" remain in
    let hd = Printf.sprintf "hd_%d" remain in
    let tl = Printf.sprintf "tl_%d" remain in
    let i = Printf.sprintf "i_%d" remain in
    let acc2 = Printf.sprintf "acc_%d" remain in
    Cps_builder.letcont sp k_head [ hd ]
      (Cps_builder.letcont sp k_tail [ tl ]
         (Cps_builder.letcont sp k_uni [ i ]
            (Cps_builder.letcont sp k_add [ acc2 ]
               (residual_walk_sum sp ~reject_message ~threshold tl acc2
                  (remain - 1))
               (Cps_builder.prim sp Cps_ast.PAdd
                  [ Cps_builder.var sp acc_var; Cps_builder.var sp i ]
                  k_add))
            (Cps_builder.prim sp Cps_ast.PUnIData
               [ Cps_builder.var sp hd ] k_uni))
         (Cps_builder.prim sp Cps_ast.PTailList
            [ Cps_builder.var sp lst_var ] k_tail))
      (Cps_builder.prim sp Cps_ast.PHeadList
         [ Cps_builder.var sp lst_var ] k_head)

(** Build a fixed [List Data] of [IData] integers in CPS via [PMkNilData]/
    [PIData]/[PMkCons], then call [k_done] with the bound list variable. *)
let rec residual_build_list (sp : Cps_builder.span) (xs : int list) (i : int)
    (k_done : string -> Cps_ast.term) : Cps_ast.term =
  match xs with
  | [] ->
      let k_nil = Printf.sprintf "k_nil_%d" i in
      Cps_builder.letcont sp k_nil [ "nil" ] (k_done "nil")
        (Cps_builder.prim sp Cps_ast.PMkNilData [ Cps_builder.unit sp ] k_nil)
  | x :: rest ->
      let k_idata = Printf.sprintf "k_idata_%d" i in
      let k_cons = Printf.sprintf "k_cons_%d" i in
      let d = Printf.sprintf "d%d" i in
      residual_build_list sp rest (i + 1) (fun tail_var ->
          Cps_builder.letcont sp k_idata [ d ]
            (Cps_builder.letcont sp k_cons [ "l" ] (k_done "l")
               (Cps_builder.prim sp Cps_ast.PMkCons
                  [ Cps_builder.var sp d; Cps_builder.var sp tail_var ]
                  k_cons))
            (Cps_builder.prim sp Cps_ast.PIData [ Cps_builder.int sp x ]
               k_idata))

(** Build the residual list-walk sum + threshold body from an int list.

    Empty list sums to 0 (no [PAdd]); non-empty builds the [List Data] then
    unrolls the walk. The threshold comparison always runs in residual UPLC. *)
let residual_sum_threshold_body (sp : Cps_builder.span) ~(reject_message : string)
    ~(threshold : int) (amounts : int list) : Cps_ast.term =
  match amounts with
  | [] ->
      Cps_builder.let_ sp "acc0" (Cps_builder.int sp 0)
        (residual_threshold_check sp ~reject_message ~threshold "acc0")
  | _ ->
      let n = List.length amounts in
      residual_build_list sp amounts 0 (fun list_var ->
          Cps_builder.let_ sp "acc0" (Cps_builder.int sp 0)
            (residual_walk_sum sp ~reject_message ~threshold list_var "acc0" n))

(** Extract a finite list of integer amounts from a relation's column.

    Host-side projection only — this does NOT decide the policy. The amounts
    are handed to the residual builder so the sum + threshold test runs in
    UPLC. Fails loud on non-[TInt] values or out-of-range columns, matching
    [sum_int_column]. *)
let amounts_of_column (base : fact_base) (p : pred) ~(col : int) : int list =
  List.map
    (fun (a : atom) ->
      match List.nth_opt a.args col with
      | Some (TInt n) -> n
      | Some v ->
          invalid_arg
            (Printf.sprintf
               "CardaLog.RelCore.amounts_of_column: pred %s col %d is not \
                TInt (%s)"
               p col (term_to_string v))
      | None ->
          invalid_arg
            (Printf.sprintf
               "CardaLog.RelCore.amounts_of_column: pred %s col %d out of \
                range (arity %d)"
               p col (List.length a.args)))
    (pred_atoms base p)

(** Residual bag/relation sum-threshold policy under BE-009.

    The accept/reject outcome is decided by residual UPLC that folds a
    [List Data] of [IData] amounts and runs [PLte threshold sum]. The host
    only projects the amount column; it does NOT compute the boolean. N ≤
    [max_residual_sum_n] (unrolled walk); longer lists raise [Invalid_argument]
    rather than silently truncating or falling back to a host decision. *)
let compile_residual_sum_threshold_with ?requested_optimization ?config ~(name : string) (base : fact_base)
    ~(pred : pred) ~(col : int) ~(threshold : int) () : Compile.compile_outcome =
  let amounts = amounts_of_column base pred ~col in
  let n = List.length amounts in
  if n > max_residual_sum_n then
    invalid_arg
      (Printf.sprintf
         "CardaLog.RelCore.compile_residual_sum_threshold: N=%d exceeds \
          residual bound %d (pred %s col %d)"
         n max_residual_sum_n pred col);
  let sp = span_for name in
  let reject_message =
    Printf.sprintf "residual sum-threshold %s/%d: sum < %d" pred col threshold
  in
  let body =
    residual_sum_threshold_body sp ~reject_message ~threshold amounts
  in
  let program = Cps_builder.program ~name ~params:[ "ctx" ] ~body () in
  let config = Option.value config ~default:(cardalog_residual_config ()) in
  let input : Backend_input.t =
    {
      program;
      source_files = [];
      field_strategy = No_fields;
      language_id = "cardalog";
      language_version = "0.0.0";
      purpose = Some Cabol_kernel.Script_context.Spending;
      source_map_locs = None;
    }
  in
  Compile.compile_from_cps ?requested_optimization config input

(** {1 R4-P1 — deployment-parameter threshold (CLG-28 carrier, SUB-PARAM-1)}

    A declared deployment parameter ([Surface] [PARAM name/1.]) supplies the
    comparison bound as a LEADING CPS binder, per the shared compile-model
    law SUB-PARAM-1 (STYLE-GUIDE.md): the program's entry binders are
    [param; ctx]; the compile call's [Backend_config.script_params] must
    declare exactly [param] —
      - valued: [Compile] substitutes the binder PRE-optimize
        ([Apply_params.apply_leading]) and the APPLIED INSTANCE (leading
        binder removed, [λctx. …]) is the only deployable artifact, hashed
        after apply;
      - declared-unvalued: the full curried audit form ([λparam. λctx. …])
        is emitted with a [BE-PARAM-AUDIT] warning — not deployable.

    The walker is shape-identical to the frozen W6 walker above but the
    threshold operand is the leading binder variable, so after application
    the sidecar value genuinely decides the verdict (anti-theater: the
    value reaches the [PLte] as the applied constant; no host boolean).

    This module does NOT construct the [script_params] declaration — the
    surface's compile policy does (audit-default when the caller supplies
    none), so a param-bearing program can never compile as a plain,
    declaration-free artifact. *)

(** Parameter threshold test continuation: [PLte (unIData <param>) sum →
    unit | error].

    The bound operand is the leading binder [param_name]; after
    [Apply_params.apply_leading] it is the applied [con data (i N)] value.
    Deployment fact values are DATA (SUB-PARAM-1), so the comparison
    unwraps the integer with [PUnIData] — the same read every fact row gets
    in the walk above. A non-integer deployment value fails the [unIData]
    at evaluation (the policy's type expectation, not the channel's). *)
let compile_residual_sum_threshold ?config ~name __p1 ~pred ~col ~threshold __p2 =
  compile_residual_sum_threshold_with ?config ~name __p1 ~pred ~col ~threshold __p2

let residual_param_threshold_check (sp : Cps_builder.span)
    ~(reject_message : string) ~(param_name : string) (acc_var : string) :
    Cps_ast.term =
  let k_uni = "k_p_uni" in
  let k_lte = "k_lte" in
  Cps_builder.letcont sp k_uni [ "p_int" ]
    (Cps_builder.letcont sp k_lte [ "ok" ]
       (Cps_builder.if_ sp (Cps_builder.var sp "ok")
          (Cps_builder.halt sp (Cps_builder.unit sp))
          (Cps_builder.error sp reject_message))
       (Cps_builder.prim sp Cps_ast.PLte
          [ Cps_builder.var sp "p_int"; Cps_builder.var sp acc_var ]
          k_lte))
    (Cps_builder.prim sp Cps_ast.PUnIData
       [ Cps_builder.var sp param_name ] k_uni)

(** Unrolled residual walk ending in the parameter threshold check.

    Mirrors [residual_walk_sum] (head/tail/unIData/add unroll, N ≤
    [max_residual_sum_n]) but terminates in
    [residual_param_threshold_check]. The W6 walker itself stays frozen. *)
let rec residual_param_walk_sum (sp : Cps_builder.span)
    ~(reject_message : string) ~(param_name : string) (lst_var : string)
    (acc_var : string) (remain : int) : Cps_ast.term =
  if remain = 0 then
    residual_param_threshold_check sp ~reject_message ~param_name acc_var
  else
    let k_head = Printf.sprintf "k_h_%d" remain in
    let k_tail = Printf.sprintf "k_t_%d" remain in
    let k_uni = Printf.sprintf "k_u_%d" remain in
    let k_add = Printf.sprintf "k_a_%d" remain in
    let hd = Printf.sprintf "hd_%d" remain in
    let tl = Printf.sprintf "tl_%d" remain in
    let i = Printf.sprintf "i_%d" remain in
    let acc2 = Printf.sprintf "acc_%d" remain in
    Cps_builder.letcont sp k_head [ hd ]
      (Cps_builder.letcont sp k_tail [ tl ]
         (Cps_builder.letcont sp k_uni [ i ]
            (Cps_builder.letcont sp k_add [ acc2 ]
               (residual_param_walk_sum sp ~reject_message ~param_name tl acc2
                  (remain - 1))
               (Cps_builder.prim sp Cps_ast.PAdd
                  [ Cps_builder.var sp acc_var; Cps_builder.var sp i ]
                  k_add))
            (Cps_builder.prim sp Cps_ast.PUnIData
               [ Cps_builder.var sp hd ] k_uni))
         (Cps_builder.prim sp Cps_ast.PTailList
            [ Cps_builder.var sp lst_var ] k_tail))
      (Cps_builder.prim sp Cps_ast.PHeadList
         [ Cps_builder.var sp lst_var ] k_head)

(** Residual sum-threshold policy whose comparison bound is a declared
    deployment parameter (CLG-28 carrier; see the section header above).

    [param_name] must be a valid leading binder name (the surface parser
    only admits valid identifiers). The entry binders are exactly
    [[param_name; "ctx"]], so [Compile]'s binder-order law
    ([BE-PARAM-BINDER]) checks the caller's [config.script_params] against
    this shape: same sidecar → byte-identical applied instance (SUB-PARAM-1
    determinism); unvalued declaration → curried audit form.

    Same N ≤ [max_residual_sum_n] bound as the frozen W6 walker; longer
    amount lists raise [Invalid_argument] rather than truncating. *)
let compile_residual_param_threshold_with ?requested_optimization ?config ~(name : string)
    (base : fact_base) ~(pred : pred) ~(col : int) ~(param_name : string) () :
    Compile.compile_outcome =
  let amounts = amounts_of_column base pred ~col in
  let n = List.length amounts in
  if n > max_residual_sum_n then
    invalid_arg
      (Printf.sprintf
         "CardaLog.RelCore.compile_residual_param_threshold: N=%d exceeds \
          residual bound %d (pred %s col %d)"
         n max_residual_sum_n pred col);
  let sp = span_for name in
  let reject_message =
    Printf.sprintf "residual sum-threshold %s/%d: sum < parameter %s" pred col
      param_name
  in
  let body =
    match amounts with
    | [] ->
        Cps_builder.let_ sp "acc0" (Cps_builder.int sp 0)
          (residual_param_threshold_check sp ~reject_message ~param_name
             "acc0")
    | _ ->
        residual_build_list sp amounts 0 (fun list_var ->
            Cps_builder.let_ sp "acc0" (Cps_builder.int sp 0)
              (residual_param_walk_sum sp ~reject_message ~param_name list_var
                 "acc0" n))
  in
  let program = Cps_builder.program ~name ~params:[ param_name; "ctx" ] ~body () in
  let config = Option.value config ~default:(cardalog_residual_config ()) in
  let input : Backend_input.t =
    {
      program;
      source_files = [];
      field_strategy = No_fields;
      language_id = "cardalog";
      language_version = "0.0.0";
      purpose = Some Cabol_kernel.Script_context.Spending;
      (* DEF-012, unchanged: the param residual is hand-built (synthetic
         spans), so there is no Class-A source map to emit. *)
      source_map_locs = None;
    }
  in
  Compile.compile_from_cps ?requested_optimization config input

(** {1 DEF-009 — N>8 residual sum via recursive X6 (Tier-12 product-hard)}

    [compile_residual_sum_threshold] walks a host-built [List Data] with an
    UNROLLED continuation chain capped at [max_residual_sum_n] (8): longer
    amount lists raise [Invalid_argument] rather than silently truncating or
    falling back to a host decision. That honesty guard is correct, but it
    leaves CardaLog unable to compile a residual for any relation with more
    than 8 amounts.

    DEF-009 lifts that bound by delegating N>8 residuals to the substrate
    recursive Z-combinator fold [Residual_list_rec.compile_recursive_fold]
    (Tier-12 X6), which walks a [List Data] of [IData] integers with a
    recursive CEK loop (strict Z combinator + nullList/headList/tailList/
    unIData/addInteger) — the list length is NOT unrolled at compile time.

    [compile_sum_threshold_any_n] dispatches on the amount-list length:
      - N ≤ [max_residual_sum_n] (8): the proven W6 UNROLLED walker
        ([compile_residual_sum_threshold]) — keeps the N≤8 path frozen.
      - N > 8: the recursive X6 fold, re-stamped [language_id = "cardalog"]
        and emitted under the honest CardaLog no-map config. The residual is
        a Z-combinator loop, so UPLC size is O(1) in N while CEK steps scale
        O(N) (bound: [Eval_reference.max_steps]).

    Anti-theater: both paths decide accept/reject ON-CHAIN from a [List Data]
    fold + [PLte threshold sum]; neither host-decides the boolean. The N≤8
    and N>8 paths share the same amount→sum→threshold decision shape, so an
    observer cannot tell from the outcome which path ran. *)

(** Dispatch a residual sum-threshold policy for an arbitrary-length amount
    list, choosing the unrolled (N≤8) or recursive (N>8) walker.

    N≤8: [compile_residual_sum_threshold] (proven unrolled W6 walker).
    N>8: [Residual_list_rec.compile_recursive_fold] (recursive X6 Z-combinator,
    substrate residual under its own config). The host projects the amount
    column; it computes NO boolean — both paths decide accept/reject ON-CHAIN
    from a [List Data] fold + [PLte threshold sum]. The N>8 residual carries
    the substrate [language_id = "cabol"] (the X6 fold is a shared substrate
    residual, not CardaLog-specific); the N≤8 residual is CardaLog-stamped.
    This language-tag split is documented, not hidden: the decision shape
    (amount→sum→threshold) is identical on both paths. *)
let compile_residual_param_threshold ?config ~name __p1 ~pred ~col ~param_name __p2 =
  compile_residual_param_threshold_with ?config ~name __p1 ~pred ~col ~param_name __p2

let compile_sum_threshold_any_n_with ?requested_optimization ?config ~(name : string) (base : fact_base)
    ~(pred : pred) ~(col : int) ~(threshold : int) () : Compile.compile_outcome =
  let amounts = amounts_of_column base pred ~col in
  let n = List.length amounts in
  if n <= max_residual_sum_n then
    (* N≤8 path: the proven unrolled W6 walker, unchanged. *)
    compile_residual_sum_threshold_with ?requested_optimization ?config ~name base ~pred ~col ~threshold ()
  else
    (* N>8 path: recursive X6 Z-combinator fold (substrate residual). *)
    let reject_message =
      Printf.sprintf "residual sum-threshold (X6) %s/%d: sum < %d" pred col
        threshold
    in
    Residual_list_rec.compile_recursive_fold_with ?requested_optimization ~name ~reject_message ~threshold
      ~items:amounts ()

(** BE-009 observational (DEF-009 recursive N>8): evaluate the residual
    against a dummy Unit arg. The recursive fold closes the amount list into
    the program (no SC Data arg), so [Eval_reference.evaluate_validator] is
    the right entry. Used by the DEF-009 N=12 accept/reject tests. *)
let compile_sum_threshold_any_n ?config ~name __p1 ~pred ~col ~threshold __p2 =
  compile_sum_threshold_any_n_with ?config ~name __p1 ~pred ~col ~threshold __p2

let eval_sum_threshold_any_n_with ?requested_optimization ?config ~(name : string) (base : fact_base)
    ~(pred : pred) ~(col : int) ~(threshold : int) () :
    Compile.compile_outcome * Eval_reference.t =
  let out =
    compile_sum_threshold_any_n_with ?requested_optimization ?config ~name base ~pred ~col ~threshold ()
  in
  let ev =
    match out.artifacts with
    | None -> Eval_reference.Failure "CardaLog DEF-009 recursive compile failed"
    | Some arts -> Eval_reference.evaluate_validator arts
  in
  (out, ev)

(** {1 W7 — residual two-bag conservation / join-sum}

    W6 folds a single amount list and compares the on-chain sum to a HOST
    CONSTANT threshold. That advances past the CLOG-3 host boolean but still
    leaves one decision operand (the threshold) host-side. W7 advances the
    residual again so BOTH decision operands are folded on-chain from two
    amount lists, and the accept/reject OUTCOME is decided by a residual
    integer comparison between those two on-chain sums — not by a host
    boolean, and not by a host constant.

    Two modes ship:

    - **Conservation** ([compile_residual_conservation]): two amount lists
      (e.g. inputs vs. outputs) are each folded on-chain and compared with
      [PEq] ([equalsInteger]): accept iff [sum_in == sum_out].
    - **Join-sum obligation** ([compile_residual_join_obligation]): a host
      obligation list (a second amount bag, not a scalar constant) is folded
      on-chain and compared with [PLte] ([lessThanEqualsInteger]): accept iff
      [sum_obligation <= sum_out]. This is the two-bag generalisation of the
      W6 threshold — the threshold itself is now an on-chain fold result.

    Anti-theater: there is no [compile_decision] on either path. Both sums
    appear as [List Data] of [IData] integers in the UPLC, each with its own
    [mkCons]/[iData]/[mkNilData] build and [headList]/[tailList]/[unIData]/
    [addInteger] walk. The decision is the runtime outcome of [PEq] / [PLte]
    between two on-chain values, verified with [Eval_reference].

    The W7 walkers are fully self-contained and NAME-TAGGED (every bound
    continuation and variable carries a tag ["a"] or ["b"]) so two walks in
    one program never collide. They do NOT touch the proven W6 helpers
    ([residual_walk_sum] / [residual_build_list] /
    [residual_sum_threshold_body] / [compile_residual_sum_threshold]), which
    stay frozen. *)

(** Same hard cap as W6: two unrolled walks share the per-list bound. *)
let eval_sum_threshold_any_n ?config ~name __p1 ~pred ~col ~threshold __p2 =
  eval_sum_threshold_any_n_with ?config ~name __p1 ~pred ~col ~threshold __p2

let max_residual_join_n = max_residual_sum_n

(** Build a name-tagged fixed [List Data] of [IData] integers in CPS.

    Identical in SHAPE to [residual_build_list] (so the UPLC builtins and
    their textual form are the same), but every continuation/variable name
    carries [tag] (e.g. ["a"], ["b"]) so two builds in one program cannot
    shadow each other. Calls [k_done] with the bound list variable. *)
let rec residual_build_list_tagged (sp : Cps_builder.span) (tag : string)
    (xs : int list) (i : int) (k_done : string -> Cps_ast.term) :
    Cps_ast.term =
  match xs with
  | [] ->
      let k_nil = Printf.sprintf "k_nil_%s_%d" tag i in
      Cps_builder.letcont sp k_nil [ tag ^ "nil" ] (k_done (tag ^ "nil"))
        (Cps_builder.prim sp Cps_ast.PMkNilData [ Cps_builder.unit sp ] k_nil)
  | x :: rest ->
      let k_idata = Printf.sprintf "k_idata_%s_%d" tag i in
      let k_cons = Printf.sprintf "k_cons_%s_%d" tag i in
      let d = Printf.sprintf "d%s%d" tag i in
      residual_build_list_tagged sp tag rest (i + 1) (fun tail_var ->
          Cps_builder.letcont sp k_idata [ d ]
            (Cps_builder.letcont sp k_cons [ "l" ^ tag ] (k_done ("l" ^ tag))
               (Cps_builder.prim sp Cps_ast.PMkCons
                  [ Cps_builder.var sp d; Cps_builder.var sp tail_var ]
                  k_cons))
            (Cps_builder.prim sp Cps_ast.PIData [ Cps_builder.int sp x ]
               k_idata))

(** Unrolled, name-tagged walk over a built [List Data] that ACCUMULATES the
    sum into [acc_var] WITHOUT deciding.

    Same per-step shape as [residual_walk_sum] (headList/tailList/unIData/
    addInteger), but after [remain] steps it jumps to [k_finish] with the
    final accumulator variable instead of branching on a threshold. This lets
    W7 fold a list to a value, then feed that value to a comparison against
    ANOTHER folded value (conservation) or a host constant. *)
let rec residual_walk_sum_to_k (sp : Cps_builder.span) (tag : string)
    (lst_var : string) (acc_var : string) (remain : int)
    (k_finish : string -> Cps_ast.term) : Cps_ast.term =
  if remain = 0 then k_finish acc_var
  else
    let k_head = Printf.sprintf "k_h_%s_%d" tag remain in
    let k_tail = Printf.sprintf "k_t_%s_%d" tag remain in
    let k_uni = Printf.sprintf "k_u_%s_%d" tag remain in
    let k_add = Printf.sprintf "k_a_%s_%d" tag remain in
    let hd = Printf.sprintf "hd_%s_%d" tag remain in
    let tl = Printf.sprintf "tl_%s_%d" tag remain in
    let i = Printf.sprintf "i_%s_%d" tag remain in
    let acc2 = Printf.sprintf "acc_%s_%d" tag remain in
    Cps_builder.letcont sp k_head [ hd ]
      (Cps_builder.letcont sp k_tail [ tl ]
         (Cps_builder.letcont sp k_uni [ i ]
            (Cps_builder.letcont sp k_add [ acc2 ]
               (residual_walk_sum_to_k sp tag tl acc2 (remain - 1) k_finish)
               (Cps_builder.prim sp Cps_ast.PAdd
                  [ Cps_builder.var sp acc_var; Cps_builder.var sp i ]
                  k_add))
            (Cps_builder.prim sp Cps_ast.PUnIData
               [ Cps_builder.var sp hd ] k_uni))
         (Cps_builder.prim sp Cps_ast.PTailList
            [ Cps_builder.var sp lst_var ] k_tail))
      (Cps_builder.prim sp Cps_ast.PHeadList
         [ Cps_builder.var sp lst_var ] k_head)

(** Build+walk one tagged list into a single accumulator variable, then call
    [k_with_sum] with that accumulator's name. Empty list folds to 0 (no
    [PAdd]); non-empty builds the [List Data] then unrolls the walk. *)
let residual_fold_one (sp : Cps_builder.span) (tag : string)
    (amounts : int list) (k_with_sum : string -> Cps_ast.term) :
    Cps_ast.term =
  let acc0 = "acc0_" ^ tag in
  match amounts with
  | [] -> Cps_builder.let_ sp acc0 (Cps_builder.int sp 0) (k_with_sum acc0)
  | _ ->
      let n = List.length amounts in
      residual_build_list_tagged sp tag amounts 0 (fun list_var ->
          Cps_builder.let_ sp acc0 (Cps_builder.int sp 0)
            (residual_walk_sum_to_k sp tag list_var acc0 n k_with_sum))

(** Decision finish: accept iff [primop lhs rhs], with [reject_message] on
    the false branch. The primop is [PEq] ([equalsInteger]) for conservation
    and [PLte] ([lessThanEqualsInteger]) for join-obligation. *)
let residual_int_compare_finish (sp : Cps_builder.span)
    ~(reject_message : string) ~(primop : Cps_ast.primop)
    ~(lhs : Cps_ast.term) ~(rhs : Cps_ast.term) : Cps_ast.term =
  let k_cmp = "k_cmp" in
  Cps_builder.letcont sp k_cmp [ "ok" ]
    (Cps_builder.if_ sp (Cps_builder.var sp "ok")
       (Cps_builder.halt sp (Cps_builder.unit sp))
       (Cps_builder.error sp reject_message))
    (Cps_builder.prim sp primop [ lhs; rhs ] k_cmp)

(** Residual two-bag conservation policy under BE-009.

    Accepts iff [sum_in == sum_out], where BOTH sums are folded ON-CHAIN
    from two amount lists ([ins] and [outs]) via separate tagged list builds
    and walks, then compared with [PEq] ([equalsInteger]). The host only
    projects the two amount columns; it computes NO boolean and supplies NO
    threshold constant — neither decision operand is host-side.

    Each list is capped at [max_residual_join_n] (unrolled walk); longer
    lists raise [Invalid_argument] rather than silently truncating or
    falling back to a host decision. *)
let compile_residual_conservation_with ?requested_optimization ?config ~(name : string) (base : fact_base)
    ~(in_pred : pred) ~(in_col : int) ~(out_pred : pred) ~(out_col : int) () :
    Compile.compile_outcome =
  let ins = amounts_of_column base in_pred ~col:in_col in
  let outs = amounts_of_column base out_pred ~col:out_col in
  let check_len label p c n =
    if n > max_residual_join_n then
      invalid_arg
        (Printf.sprintf
           "CardaLog.RelCore.compile_residual_conservation: %s list N=%d \
            exceeds residual bound %d (pred %s col %d)"
           label n max_residual_join_n p c)
  in
  check_len "in" in_pred in_col (List.length ins);
  check_len "out" out_pred out_col (List.length outs);
  let sp = span_for name in
  let reject_message =
    Printf.sprintf "residual conservation: sum %s/%d != sum %s/%d" in_pred
      in_col out_pred out_col
  in
  (* Fold [ins] on-chain into [sum_in], then fold [outs] on-chain into
     [sum_out], then compare with [PEq]. Both folds run in residual UPLC. *)
  let body =
    residual_fold_one sp "a" ins (fun sum_in ->
        residual_fold_one sp "b" outs (fun sum_out ->
            residual_int_compare_finish sp ~reject_message
              ~primop:Cps_ast.PEq ~lhs:(Cps_builder.var sp sum_in)
              ~rhs:(Cps_builder.var sp sum_out)))
  in
  let program = Cps_builder.program ~name ~params:[ "ctx" ] ~body () in
  let config = Option.value config ~default:(cardalog_residual_config ()) in
  let input : Backend_input.t =
    {
      program;
      source_files = [];
      field_strategy = No_fields;
      language_id = "cardalog";
      language_version = "0.0.0";
      purpose = Some Cabol_kernel.Script_context.Spending;
      source_map_locs = None;
    }
  in
  Compile.compile_from_cps ?requested_optimization config input

(** Residual two-bag join-sum obligation policy under BE-009.

    Accepts iff [sum_obligation <= sum_out], where BOTH the obligation and
    the paid-out sums are folded ON-CHAIN from two amount lists
    ([obligations] and [outs]) and compared with [PLte]
    ([lessThanEqualsInteger]). This is the two-bag generalisation of the W6
    threshold: the threshold itself is now an on-chain fold result, not a
    host constant. The host only projects the two amount columns.

    Each list is capped at [max_residual_join_n] (unrolled walk); longer
    lists raise [Invalid_argument] rather than silently truncating or
    falling back to a host decision. *)
let compile_residual_conservation ?config ~name __p1 ~in_pred ~in_col ~out_pred ~out_col __p2 =
  compile_residual_conservation_with ?config ~name __p1 ~in_pred ~in_col ~out_pred ~out_col __p2

let compile_residual_join_obligation_with ?requested_optimization ?config ~(name : string)
    (base : fact_base) ~(obl_pred : pred) ~(obl_col : int)
    ~(out_pred : pred) ~(out_col : int) () : Compile.compile_outcome =
  let obligations = amounts_of_column base obl_pred ~col:obl_col in
  let outs = amounts_of_column base out_pred ~col:out_col in
  let check_len label p c n =
    if n > max_residual_join_n then
      invalid_arg
        (Printf.sprintf
           "CardaLog.RelCore.compile_residual_join_obligation: %s list N=%d \
            exceeds residual bound %d (pred %s col %d)"
           label n max_residual_join_n p c)
  in
  check_len "obligation" obl_pred obl_col (List.length obligations);
  check_len "out" out_pred out_col (List.length outs);
  let sp = span_for name in
  let reject_message =
    Printf.sprintf "residual join-obligation: sum %s/%d > sum %s/%d" obl_pred
      obl_col out_pred out_col
  in
  let body =
    residual_fold_one sp "a" obligations (fun sum_obl ->
        residual_fold_one sp "b" outs (fun sum_out ->
            residual_int_compare_finish sp ~reject_message
              ~primop:Cps_ast.PLte ~lhs:(Cps_builder.var sp sum_obl)
              ~rhs:(Cps_builder.var sp sum_out)))
  in
  let program = Cps_builder.program ~name ~params:[ "ctx" ] ~body () in
  let config = Option.value config ~default:(cardalog_residual_config ()) in
  let input : Backend_input.t =
    {
      program;
      source_files = [];
      field_strategy = No_fields;
      language_id = "cardalog";
      language_version = "0.0.0";
      purpose = Some Cabol_kernel.Script_context.Spending;
      source_map_locs = None;
    }
  in
  Compile.compile_from_cps ?requested_optimization config input

(** {1 W9 — residual NAF stand-in (sum-threshold AND forbidden-bag null check)}

    W6/W7 residual paths each test ONE property on-chain. A real Datalog
    negation-as-failure rule like [ok :- payment(X), X >= 10, not
    forbidden(_).] would require a full rule/variable surface (see
    AUDIT-PREVIEW §5 open items: no rule syntax [:-], no variables, no
    multi-stratum scheduler, no on-chain relational engine). Rather than
    ship a partial Datalog surface, this slice stands the rule's TWO
    decision operands in as residual checks and decides BOTH on-chain:

      1. **Allow bag sum ≥ threshold** — a W6-style fold ([PLte threshold
         sum]) over the projected allow column, exactly as
         [compile_residual_sum_threshold].
      2. **Forbidden bag is empty** — a second [List Data] build of the
         projected forbid column followed by a [PNullList] null check:
         accept iff the list is empty (closed-world "not forbidden"
         membership test, residualised as a list null test).

    The accept/reject outcome is decided by the CONJUNCTION of the two
    residual checks. Neither operand is host-side: the host only projects
    the two columns ([amounts_of_column]); it computes no boolean, decides
    no membership. Anti-theater: the allow fold builtins AND the forbid
    build + [PNullList] appear on both accept and reject paths (the
    decision is the runtime outcome of the two residual checks).

    The forbid null check reuses [PNullList] ([nullList] → [Bool] true
    iff the list is empty), verified with [Eval_reference]. This is a
    SECOND LIST WALK of a different bag than W7's two-sum comparison: it
    proves a list is empty rather than comparing two sums.

    Each list is capped at [max_residual_sum_n] (unrolled walk/build);
    longer lists raise [Invalid_argument] rather than silently truncating
    or falling back to a host decision. *)

(** Build a tagged [List Data] of the forbid amounts then run [PNullList]
    on it: accept iff empty, else [error]. Uses the name-tagged builder
    [residual_build_list_tagged] so a forbid build never collides with
    the allow walk's ["a"]-tagged names. Empty list builds [nil] then
    null-checks it (the build + [nullList] still appear in UPLC). *)
let compile_residual_join_obligation ?config ~name __p1 ~obl_pred ~obl_col ~out_pred ~out_col __p2 =
  compile_residual_join_obligation_with ?config ~name __p1 ~obl_pred ~obl_col ~out_pred ~out_col __p2

let residual_forbid_null_check (sp : Cps_builder.span) ~(reject_message : string)
    (forbids : int list) : Cps_ast.term =
  match forbids with
  | [] ->
    Cps_builder.letcont sp "k_fn" [ "fb0" ]
      (Cps_builder.letcont sp "k_null" [ "ok_forbid" ]
         (Cps_builder.if_ sp (Cps_builder.var sp "ok_forbid")
            (Cps_builder.halt sp (Cps_builder.unit sp))
            (Cps_builder.error sp reject_message))
         (Cps_builder.prim sp Cps_ast.PNullList
            [ Cps_builder.var sp "fb0" ] "k_null"))
      (Cps_builder.prim sp Cps_ast.PMkNilData [ Cps_builder.unit sp ] "k_fn")
  | _ ->
    residual_build_list_tagged sp "f" forbids 0 (fun forbid_var ->
        Cps_builder.letcont sp "k_null" [ "ok_forbid" ]
          (Cps_builder.if_ sp (Cps_builder.var sp "ok_forbid")
             (Cps_builder.halt sp (Cps_builder.unit sp))
             (Cps_builder.error sp reject_message))
          (Cps_builder.prim sp Cps_ast.PNullList
             [ Cps_builder.var sp forbid_var ] "k_null"))

(** Residual NAF stand-in under BE-009.

    Accepts iff [sum_allow >= threshold] AND [forbid bag is empty], where
    BOTH the allow-sum and the forbid-emptiness are decided ON-CHAIN: the
    allow column is folded via the tagged W6-style walker
    ([residual_fold_one] tag ["a"]) + [PLte threshold sum], and on the
    sum-pass branch the forbid column is built as a [List Data] and tested
    with [PNullList]. The host only projects the two columns; it computes
    no boolean and supplies no membership verdict.

    Each list is capped at [max_residual_sum_n] (unrolled walk/build);
    longer lists raise [Invalid_argument] rather than silently truncating
    or falling back to a host decision. *)
let compile_residual_naf_stand_in_with ?requested_optimization ?config ~(name : string) (base : fact_base)
    ~(allow_pred : pred) ~(allow_col : int) ~(threshold : int)
    ~(forbid_pred : pred) ~(forbid_col : int) () : Compile.compile_outcome =
  let allows = amounts_of_column base allow_pred ~col:allow_col in
  let forbids = amounts_of_column base forbid_pred ~col:forbid_col in
  let check_len label p c n =
    if n > max_residual_sum_n then
      invalid_arg
        (Printf.sprintf
           "CardaLog.RelCore.compile_residual_naf_stand_in: %s list N=%d \
            exceeds residual bound %d (pred %s col %d)"
           label n max_residual_sum_n p c)
  in
  check_len "allow" allow_pred allow_col (List.length allows);
  check_len "forbid" forbid_pred forbid_col (List.length forbids);
  let sp = span_for name in
  let reject_sum =
    Printf.sprintf "residual NAF sum %s/%d < %d" allow_pred allow_col threshold
  in
  let reject_forbid =
    Printf.sprintf "residual NAF forbid-bag non-empty %s/%d" forbid_pred forbid_col
  in
  (* Fold the allow bag on-chain into [sum_a]; on the [PLte threshold sum]
     pass-branch, build + null-check the forbid bag (conjunction); on the
     fail-branch, reject. [residual_fold_one] handles the empty-allow case
     (sum 0) uniformly. *)
  let body =
    residual_fold_one sp "a" allows (fun sum_a ->
        let k_lte = "k_lte_naf" in
        Cps_builder.letcont sp k_lte [ "ok_sum" ]
          (Cps_builder.if_ sp (Cps_builder.var sp "ok_sum")
             (residual_forbid_null_check sp ~reject_message:reject_forbid forbids)
             (Cps_builder.error sp reject_sum))
          (Cps_builder.prim sp Cps_ast.PLte
             [ Cps_builder.int sp threshold; Cps_builder.var sp sum_a ] k_lte))
  in
  let program = Cps_builder.program ~name ~params:[ "ctx" ] ~body () in
  let config = Option.value config ~default:(cardalog_residual_config ()) in
  let input : Backend_input.t =
    {
      program;
      source_files = [];
      field_strategy = No_fields;
      language_id = "cardalog";
      language_version = "0.0.0";
      purpose = Some Cabol_kernel.Script_context.Spending;
      source_map_locs = None;
    }
  in
  Compile.compile_from_cps ?requested_optimization config input

(** {1 L2 — SC-residual sum-threshold under BE-009 (Tier-12 W1)}

    The W6/W7/W9 residuals fold a HOST-BUILT [List Data] of integers and
    decide accept/reject on-chain. That is honest but the amount list is a
    host constant: the residual never reads the [ScriptContext]. L2 advances
    the residual to project the SC redeemer axis (a fixture field) out of the
    shared [Sc_fixture] ScriptContext Data blob AT UPLC RUNTIME and compare
    it to a threshold — the decision term reads the redeemer off the Data via
    BE-009 primops, so two SC blobs with different redeemer fields yield
    opposite outcomes (the anti-theater bar for field-dependent CEK). This is
    the CardaLog SC residual relations path (parity with the AdaBasic
    C01-residual-SC and the CABOL product [Residual_c01], but stamped
    [language_id = "cardalog"] and shaped as a CardaLog sum-threshold).

    Teaching convention (see [Kernel.Sc_fixture.to_script_context_data] /
    Tier-12 X1): SC = [Constr 0 [TxInfo; redeemer; scriptInfo]], redeemer =
    [I redeemer_int]. Primop walk (BE-009 fragment only):

{v
PUnConstrData ctx → Pair(0, [txInfo; redeemer; scriptInfo])
PSndPair           → [txInfo; redeemer; scriptInfo]
PTailList          → [redeemer; scriptInfo]        skip txInfo
PHeadList          → redeemer = I redeemer_int
PUnIData           → redeemer_int : Integer
PLte [threshold; redeemer_int] → ok   accept iff threshold ≤ redeemer
TIf ok (halt unit) (error reject_message)
v}

    Uses only primops already in the BE-009 CEK fragment
    ([UnConstrData]/[SndPair]/[HeadList]/[TailList]/[UnIData]/
    [lessThanEqualsInteger]/[ifThenElse]) — the same fragment the W6/W7
    folds and the CABOL product [Residual_c01] rely on. Accept iff the
    fixture's redeemer reaches [threshold] (a CardaLog sum-threshold shape
    where the single projected integer is the "sum" of the redeemer column). *)

(** Build the SC-redeemer-residual CPS body. Accept iff the redeemer integer
    projected from the SC Data blob at UPLC runtime satisfies
    [threshold ≤ redeemer_int]. *)

let compile_residual_naf_stand_in ?config ~name __p1 ~allow_pred ~allow_col ~threshold ~forbid_pred ~forbid_col __p2 =
  compile_residual_naf_stand_in_with ?config ~name __p1 ~allow_pred ~allow_col ~threshold ~forbid_pred ~forbid_col __p2

let residual_sc_redeemer_body (sp : Cps_builder.span) ~(reject_message : string)
    ~(threshold : int) : Cps_ast.term =
  Cps_builder.letcont sp "k_l2_sc_uc" [ "sc_pair" ]
    (* sc_pair → [txInfo; redeemer; scriptInfo] *)
    (Cps_builder.letcont sp "k_l2_sc_snd" [ "sc_fields" ]
       (* skip txInfo → [redeemer; scriptInfo] *)
       (Cps_builder.letcont sp "k_l2_skip_txinfo" [ "after_txinfo" ]
          (* redeemer = I redeemer_int *)
          (Cps_builder.letcont sp "k_l2_red_data" [ "redeemer_data" ]
             (* redeemer Data → Integer *)
             (Cps_builder.letcont sp "k_l2_red_int" [ "have" ]
                (* accept iff threshold ≤ redeemer_int *)
                (Cps_builder.letcont sp "k_l2_le" [ "ok" ]
                   (Cps_builder.if_ sp (Cps_builder.var sp "ok")
                      (Cps_builder.halt sp (Cps_builder.unit sp))
                      (Cps_builder.error sp reject_message))
                   (Cps_builder.prim sp Cps_ast.PLte
                      [ Cps_builder.int sp threshold;
                        Cps_builder.var sp "have" ]
                      "k_l2_le"))
                (Cps_builder.prim sp Cps_ast.PUnIData
                   [ Cps_builder.var sp "redeemer_data" ] "k_l2_red_int"))
             (Cps_builder.prim sp Cps_ast.PHeadList
                [ Cps_builder.var sp "after_txinfo" ] "k_l2_red_data"))
          (Cps_builder.prim sp Cps_ast.PTailList
             [ Cps_builder.var sp "sc_fields" ] "k_l2_skip_txinfo"))
       (Cps_builder.prim sp Cps_ast.PSndPair
          [ Cps_builder.var sp "sc_pair" ] "k_l2_sc_snd"))
    (Cps_builder.prim sp Cps_ast.PUnConstrData
       [ Cps_builder.var sp "ctx" ] "k_l2_sc_uc")

(** Compile a residual that projects the redeemer off the shared SC Data blob
    AT UPLC RUNTIME and accepts iff [threshold ≤ redeemer_int]. The host does
    NOT fold the redeemer; the decision term is residual (every primop is
    reduced by BE-009 [Eval_reference]). Stamped [language_id = "cardalog"]. *)
let compile_residual_sc_sum_threshold_with ?requested_optimization ?config ~(name : string) ~(threshold : int)
    () : Compile.compile_outcome =
  let sp = span_for name in
  let reject_message =
    Printf.sprintf "residual sc-redeemer: redeemer < threshold %d" threshold
  in
  let body = residual_sc_redeemer_body sp ~reject_message ~threshold in
  let program = Cps_builder.program ~name ~params:[ "ctx" ] ~body () in
  let config = Option.value config ~default:(cardalog_residual_config ()) in
  let input : Backend_input.t =
    {
      program;
      source_files = [];
      field_strategy = No_fields;
      language_id = "cardalog";
      language_version = "0.0.0";
      purpose = Some Cabol_kernel.Script_context.Spending;
      source_map_locs = None;
    }
  in
  Compile.compile_from_cps ?requested_optimization config input

(** BE-009 observational (L2 SC residual relations): compile the SC-redeemer
    residual then evaluate it against a [Sc_fixture.t] ScriptContext [Data]
    blob via [Eval_reference.evaluate_validator_with_data].

    Accept iff the fixture's redeemer reaches [threshold], both projected at
    UPLC runtime. Returns the compile outcome and the CEK result. Unlike the
    host-folded W6 sum-threshold (which builds a [List Data] of host
    integers), this residual reads the redeemer off the SC [Data] blob at
    UPLC runtime — the CardaLog SC residual relations path. *)
let compile_residual_sc_sum_threshold ?config ~name ~threshold __p1 =
  compile_residual_sc_sum_threshold_with ?config ~name ~threshold __p1

let eval_residual_sc_sum_threshold_with ?requested_optimization ?config ~(name : string) ~(threshold : int)
    (fx : Cabol_kernel.Sc_fixture.t) :
    Compile.compile_outcome * Eval_reference.t =
  let out = compile_residual_sc_sum_threshold_with ?requested_optimization ?config ~name ~threshold () in
  let ev =
    match out.artifacts with
    | None -> Eval_reference.Failure "CardaLog SC residual compile failed"
    | Some arts ->
        let ctx = Cabol_kernel.Sc_fixture.to_script_context_data fx in
        Eval_reference.evaluate_validator_with_data arts ctx
  in
  (out, ev)

(** {1 DEF-003 / OX-H12 — residual SC outputs-list ADA SUM}

    L2 projects the SC REDEEMER axis and compares it to a threshold; that is
    "redeemer-only". DEF-003 advances the CardaLog SC residual to project the
    TxInfo OUTPUTS LIST off the shared ScriptContext Data blob at UPLC
    runtime and SUM every output's canonical ADA, then accept iff
    [need ≤ sum_outs]. OX-H12 repairs the walk:

    - Value is only [Map CurrencySymbol (Map TokenName Integer)];
    - ScriptContext / TxInfo / TxOut / Spending shapes are exact and taken
      from [Cabol_kernel.Script_context.Layout] (no private ledger table);
    - [max_outputs] is required; omitted → [CLOG-E2830], negative →
      [CLOG-E2831], no unbounded live path;
    - the full output list is preflighted before semantic success;
    - duplicate outputs and matching ADA entries use Bag/list sum.

    Artifact size is O(1) in [max_outputs]: the bound is a runtime counter,
    not an unrolled residual.

    The pre-H12 inferred helpers remain as fail-closed compatibility stubs.
    They keep the old signatures and never teach Constr Values or walk an
    unbounded outputs list. The live bounded walk lives in the private
    [Residual_sc_outputs_sum_cps] module. *)

let eval_residual_sc_sum_threshold ?config ~name ~threshold __p1 =
  eval_residual_sc_sum_threshold_with ?config ~name ~threshold __p1

let residual_sc_outputs_list (sp : Cps_builder.span)
    (k_list : string -> Cps_ast.term) : Cps_ast.term =
  ignore k_list;
  Cps_builder.error sp
    "residual sc-outputs-list: teaching and unbounded walks are closed"

let residual_txout_lovelace (sp : Cps_builder.span) ~(txout_var : string)
    (k_continue : string -> Cps_ast.term) : Cps_ast.term =
  ignore txout_var;
  ignore k_continue;
  Cps_builder.error sp
    "residual txout-lovelace: teaching Constr Value walks are closed"

let residual_sc_outputs_sum_body (sp : Cps_builder.span)
    ~(reject_message : string) ~(threshold : int) : Cps_ast.term =
  ignore reject_message;
  ignore threshold;
  Cps_builder.error sp
    "residual sc-outputs-sum: unbounded body is closed; compile with max_outputs"

(** Compile a residual that walks canonical V3 nested-Map Value, enforces
    exact ScriptContext/TxInfo/TxOut/Spending shapes, preflights
    [max_outputs], and accepts iff [threshold ≤ ADA sum]. Omitted
    [max_outputs] is [CLOG-E2830]; a negative bound is [CLOG-E2831]. *)
let compile_residual_sc_outputs_sum_with ?requested_optimization ?config ?max_outputs ~(name : string)
    ~(threshold : int) () : Compile.compile_outcome =
  let bound_error ~code ~message () : Compile.compile_outcome =
    {
      artifacts = None;
      diagnostics =
        [
          Diagnostic.error ~code ~message ~primary:(span_for name)
            ~origin:Diagnostic.Domain ~language_id:"cardalog" ();
        ];
    }
  in
  match max_outputs with
  | None ->
      bound_error ~code:"CLOG-E2830"
        ~message:
          "max_outputs is required for the residual ScriptContext \
           outputs-sum path; omitted bound produces no artifact"
        ()
  | Some n when n < 0 ->
      bound_error ~code:"CLOG-E2831"
        ~message:
          "max_outputs must be non-negative; negative bound produces no \
           artifact"
        ()
  | Some max_outputs ->
      let sp = span_for name in
      let reject_message =
        Printf.sprintf
          "residual sc-outputs-sum: outputs sum < threshold %d" threshold
      in
      let body =
        Residual_sc_outputs_sum_cps.body sp ~reject_message ~threshold
          ~max_outputs
      in
      let program = Cps_builder.program ~name ~params:[ "ctx" ] ~body () in
      let config = Option.value config ~default:(cardalog_residual_config ()) in
      let input : Backend_input.t =
        {
          program;
          source_files = [];
          field_strategy = No_fields;
          language_id = "cardalog";
          language_version = "0.0.0";
          purpose = Some Cabol_kernel.Script_context.Spending;
          source_map_locs = None;
        }
      in
      Compile.compile_from_cps ?requested_optimization config input

(** BE-009 observational (DEF-003 / OX-H12 SC outputs-list ADA sum). *)
let compile_residual_sc_outputs_sum ?config ?max_outputs ~name ~threshold __p1 =
  compile_residual_sc_outputs_sum_with ?config ?max_outputs ~name ~threshold __p1

let eval_residual_sc_outputs_sum_with ?requested_optimization ?config ?max_outputs ~(name : string)
    ~(threshold : int) (fx : Cabol_kernel.Sc_fixture.t)
    ~(output_lovelaces : int list) :
    Compile.compile_outcome * Eval_reference.t =
  let out =
    compile_residual_sc_outputs_sum_with ?requested_optimization ?config ?max_outputs ~name ~threshold ()
  in
  let ev =
    match out.artifacts with
    | None ->
        Eval_reference.Failure
          "CardaLog SC outputs-sum residual compile failed"
    | Some arts ->
        let ctx =
          Cabol_kernel.Sc_fixture.to_script_context_data ~output_lovelaces fx
        in
        Eval_reference.evaluate_validator_with_data arts ctx
  in
  (out, ev)

(** {1 CLOG-4 seed — stratified NOT over finite extensional facts}

    Host rule with a positive enumerating goal and a negative literal
    over an extensional predicate:

      safe(Who) :- person(Who), not blocked(Who).

    Stratification is trivial: [blocked] is only ever asserted as an
    extensional fact (never derived as an intensional head in this
    stratum). The negative check is a single closed-world membership
    test after [Who] is bound by [person]. The UPLC residual remains a
    plain accept/reject program — no NAF engine on-chain. *)

let eval_residual_sc_outputs_sum ?config ?max_outputs ~name ~threshold __p1 ~output_lovelaces =
  eval_residual_sc_outputs_sum_with ?config ?max_outputs ~name ~threshold __p1 ~output_lovelaces

let rule_safe : rule =
  {
    name = "safe";
    head = "safe";
    head_args = [ PVar "w" ];
    body =
      [
        pos "person" [ PVar "w" ];
        neg "blocked" [ PVar "w" ];
      ];
    det = SemiDet;
  }

(** Fact base: alice and bob are persons; only bob is blocked.
    → [safe(alice)] derives; [safe(bob)] does not. *)
let fixture_safe_people () : fact_base =
  empty_base
  |> fun b -> assert_fact b { pred = "person"; args = [ TStr "alice" ] }
  |> fun b -> assert_fact b { pred = "person"; args = [ TStr "bob" ] }
  |> fun b -> assert_fact b { pred = "blocked"; args = [ TStr "bob" ] }

(** Compile the CLOG-4 NAF policy for [safe(Who)].

    Host saturates [rule_safe] over [fixture_safe_people], then lowers
    the membership decision via [compile_policy_with_witness]. *)
let compile_safe_with ?requested_optimization ?config ~(name : string) ~(who : string) () :
    Compile.compile_outcome =
  let base = fixture_safe_people () in
  compile_policy_with_witness_with ?requested_optimization ?config ~name base [ rule_safe ]
    ~goal_pred:"safe" ~goal_args:[ TStr who ]

(** CLOG-4 second stratified NAF policy — distinct from [safe/1].

    [eligible(Who) :- member(Who), not banned(Who).]

    A SECOND NAF rule proving the substrate generalizes beyond one fixture:
    distinct predicate names, the same trivial stratification. [banned] is
    extensional only (never an intensional head), so negation ranges over
    finite facts; [Who] is bound by [member] before the negated [banned]
    literal consumes it, so the negated check is a single closed-world
    membership test. The UPLC residual stays a plain accept/reject program. *)
let compile_safe ?config ~name ~who __p1 =
  compile_safe_with ?config ~name ~who __p1

let rule_eligible : rule =
  {
    name = "eligible";
    head = "eligible";
    head_args = [ PVar "w" ];
    body =
      [
        pos "member" [ PVar "w" ];
        neg "banned" [ PVar "w" ];
      ];
    det = SemiDet;
  }

(** Fact base: alice and bob are members; only bob is banned.
    → [eligible(alice)] derives; [eligible(bob)] does not. *)
let fixture_members () : fact_base =
  empty_base
  |> fun b -> assert_fact b { pred = "member"; args = [ TStr "alice" ] }
  |> fun b -> assert_fact b { pred = "member"; args = [ TStr "bob" ] }
  |> fun b -> assert_fact b { pred = "banned"; args = [ TStr "bob" ] }

(** Compile the CLOG-4 NAF policy for [eligible(Who)].

    Host saturates [rule_eligible] over [fixture_members], then lowers the
    membership decision via [compile_policy_with_witness]. Mirrors
    [compile_safe] on a distinct fixture/predicate set. *)
let compile_eligible_with ?requested_optimization ?config ~(name : string) ~(who : string) () :
    Compile.compile_outcome =
  let base = fixture_members () in
  compile_policy_with_witness_with ?requested_optimization ?config ~name base [ rule_eligible ]
    ~goal_pred:"eligible" ~goal_args:[ TStr who ]

(** {1 CLOG-5 — bounded transitive closure on a finite graph}

    The ONE intentionally recursive form CardaLog permits: BFS over a
    FINITE [edge_pred/2] relation, capped at an explicit [max_depth] hop
    count. This is not a generic Prolog engine — recursion ranges only
    over nodes already present as arguments of a finite extensional edge
    relation, and the hop count is hard-capped, so the work is
    [O(max_depth * |edges|)] and terminates structurally. No term
    generation, no unbound search, no on-chain graph interpreter.

    Host-side only. The on-chain residual stays a plain accept/reject
    program (see [compile_decision]); no graph search runs in UPLC. *)

(** Convergence status of a bounded closure.

    [`Converged] — the BFS frontier emptied (or leads nowhere new) within
    the depth cap; the returned set is the full closure.
    [`HitBound] — the BFS stopped at the depth cap while the
    last-discovered frontier still had an outgoing edge to an
    UNDISCOVERED node, so more nodes may lie beyond the bound. The flag
    is honest: a post-loop probe reports [`HitBound] only when further
    reachable nodes genuinely exist past the cap. *)
let compile_eligible ?config ~name ~who __p1 =
  compile_eligible_with ?config ~name ~who __p1

type closure_status = [ `Converged | `HitBound ]

(** [bounded_reachability ~max_depth base ~edge_pred ~from] returns the
    set of nodes reachable from [from] via 1..[max_depth] hops over the
    finite [edge_pred/2] relation, plus the convergence status.

    The result list is deduped and sorted by [term_to_string] for
    determinism. [from] itself is excluded unless a non-trivial cycle
    returns to it. [max_depth <= 0] yields the empty set with
    [`Converged]. *)
let bounded_reachability ~(max_depth : int) (base : fact_base)
    ~(edge_pred : pred) ~(from : term) : term list * closure_status =
  if max_depth <= 0 then ([], `Converged)
  else
    (* Out-neighbours of [x] over the finite edge relation. *)
    let edges_of x =
      List.filter_map
        (fun (a : atom) ->
          (* edge(X, Y): first arg must be [x]; yield the second. *)
          match a.args with
          | [ src; dst ] when term_eq src x -> Some dst
          | _ -> None)
        (pred_atoms base edge_pred)
    in
    (* Two-set BFS. [expanded] holds nodes whose edges we have followed
       (each node is expanded at most once — this terminates cycles).
       [reached] holds nodes arrived at via ≥1 edge: it EXCLUDES the
       seed [from] unless a cycle genuinely returns to it, which is the
       honest transitive-closure semantic. *)
    let expanded = ref [] in
    let reached = ref [] in
    let frontier = ref [ from ] in
    let depth = ref 0 in
    while !depth < max_depth && !frontier <> [] do
      incr depth;
      let next = ref [] in
      List.iter
        (fun n ->
          (* Expand [n] at most once: dedup on [expanded] terminates
             cycles without inventing an infinite frontier. *)
          if not (List.exists (fun e -> term_eq e n) !expanded) then begin
            expanded := n :: !expanded;
            List.iter
              (fun y ->
                (* Every neighbour is arrived-at via an edge. *)
                reached := y :: !reached;
                (* Queue for expansion only if not already expanded. *)
                if
                  not (List.exists (fun e -> term_eq e y) !expanded)
                then next := y :: !next)
              (edges_of n)
          end)
        !frontier;
      frontier := !next
    done;
    (* Honest status: [HitBound] iff we stopped at the depth cap while
       the last frontier still has an outgoing edge to an UNDISCOVERED
       node (one not already in [reached]). [Converged] otherwise —
       including the natural case where the frontier emptied. *)
    let status =
      let frontier_leads_astray =
        List.exists
          (fun n ->
            List.exists
              (fun y ->
                not (List.exists (fun r -> term_eq r y) !reached))
              (edges_of n))
          !frontier
      in
      if !depth >= max_depth && !frontier <> [] && frontier_leads_astray then
        `HitBound
      else `Converged
    in
    let reached_sorted =
      (* Dedup [reached] (a node may be arrived at via several paths). *)
      reached :=
        List.sort_uniq
          (fun a b -> compare (term_to_string a) (term_to_string b))
          !reached;
      !reached
    in
    (reached_sorted, status)

(** [bounded_closure ~max_depth base ~edge_pred ~reach_pred] materializes
    the bounded transitive closure of [edge_pred/2] into [reach_pred/2]:
    for every distinct source node [X] appearing in the first column of
    [edge_pred], [reach_pred(X, Y)] is asserted for each [Y] reachable
    from [X] within [max_depth] hops. Returns the extended base and the
    aggregate status ([`HitBound] if ANY source's BFS hit the bound, else
    [`Converged]).

    Unlike the non-recursive [saturate] (which raises on non-convergence),
    this always returns: the depth cap is a hard stop, not an error. *)
let bounded_closure ~(max_depth : int) (base : fact_base)
    ~(edge_pred : pred) ~(reach_pred : pred) :
    fact_base * closure_status =
  let sources =
    List.sort_uniq
      (fun a b -> compare (term_to_string a) (term_to_string b))
      (List.filter_map
         (fun (a : atom) ->
           if String.equal a.pred edge_pred then
             match a.args with [ x; _ ] -> Some x | _ -> None
           else None)
         (pred_atoms base edge_pred))
  in
  let base_ref = ref base in
  let status = ref `Converged in
  List.iter
    (fun src ->
      let reachable, st =
        bounded_reachability ~max_depth base ~edge_pred ~from:src
      in
      if st = `HitBound then status := `HitBound;
      List.iter
        (fun dst ->
          base_ref :=
            assert_fact !base_ref
              { pred = reach_pred; args = [ src; dst ] })
        reachable)
    sources;
  (!base_ref, !status)

(** CLOG-5 fixture — a finite delegation graph:

      delegates(alice, bob), delegates(bob, carol)

    A simple chain alice → bob → carol. Within depth ≥ 2, carol is
    reachable from alice; within depth 1 it is not (only bob is). *)
let fixture_delegation () : fact_base =
  empty_base
  |> fun b ->
  assert_fact b { pred = "delegates"; args = [ TStr "alice"; TStr "bob" ] }
  |> fun b ->
  assert_fact b { pred = "delegates"; args = [ TStr "bob"; TStr "carol" ] }

(** CLOG-5 residual — delegation-reachability accept/reject policy.

    Host runs the BOUNDED closure [bounded_closure] on the delegation
    fixture up to [max_depth], then asks whether [reachable(From, Target)]
    holds; the boolean is lowered to a plain accept/reject program via
    [compile_decision]. A too-tight bound (e.g. [max_depth = 1] for
    alice → bob → carol) honestly REJECTS the reach goal: the on-chain
    residual reports the miss, it never performs a partial graph search. *)
let compile_delegation_reach_with ?requested_optimization ?config ~(name : string) ~(max_depth : int)
    ~(from : string) ~(target : string) () : Compile.compile_outcome =
  let base = fixture_delegation () in
  let base', _status =
    bounded_closure ~max_depth base ~edge_pred:"delegates"
      ~reach_pred:"reachable"
  in
  let holds =
    goal_holds base' ~pred:"reachable" ~args:[ TStr from; TStr target ]
  in
  let reject_message =
    Printf.sprintf "not reachable within depth %d: %s -> %s" max_depth from
      target
  in
  compile_decision_with ?requested_optimization ?config ~name ~holds ~reject_message ()

(** {1 CLOG-6 seed — planner string over a rule set}

    A stable, non-empty planner string describing a rule set for tooling:
    head name, head arity, body goal count, determinism, the body goal
    predicates in left-to-right (join) order with a [not_] marker for
    negated literals, the rule [name] field, and a per-rule mode-check
    marker ([mode=ok] / [mode=err:<code>] / [mode=reject]). This is NOT a
    cost model — it is a deterministic surface a planner/LSP seed can read
    to know the shape and join order of a policy without re-deriving it,
    and whether each rule passes [check_mode]. Mirrors [explain_goal]
    (which describes one goal's decision tree); this describes the whole
    plan.

    [mode_marker] is the short, stable per-rule mode-check marker used by
    [explain_plan]. [check_mode] emits stable [CLOG-EXXXX] error codes;
    this surfaces the code (not the whole message) so a plan line stays
    short while still distinguishing ok from fail. Falls back to a generic
    [reject] marker when no code token is found. *)
let compile_delegation_reach ?config ~name ~max_depth ~from ~target __p1 =
  compile_delegation_reach_with ?config ~name ~max_depth ~from ~target __p1

let mode_marker (r : rule) : string =
  match check_mode r with
  | Ok () -> "mode=ok"
  | Error msg ->
    let prefix = "CLOG-E" in
    let plen = String.length prefix in
    let len = String.length msg in
    let rec find i =
      if i + plen > len then None
      else if String.sub msg i plen = prefix then begin
        let j = ref (i + plen) in
        while !j < len && msg.[!j] >= '0' && msg.[!j] <= '9' do incr j done;
        Some (String.sub msg i (!j - i))
      end
      else find (i + 1)
    in
    match find 0 with
    | Some code -> "mode=err:" ^ code
    | None -> "mode=reject"

let explain_plan (rules : rule list) : string =
  let goal_shape (g : goal) =
    Printf.sprintf "%s%s/%d" (if g.g_neg then "not_" else "") g.g_pred
      (List.length g.g_args)
  in
  let header =
    Printf.sprintf "plan: rules=%d" (List.length rules)
  in
  let lines =
    List.mapi
      (fun i (r : rule) ->
        let goals =
          String.concat "," (List.map goal_shape r.body)
        in
        Printf.sprintf "plan: rule[%d] %s/%d body=%d det=%s goals=[%s] name=%s %s"
          i r.head (List.length r.head_args) (List.length r.body)
          (match r.det with
           | Det -> "det"
           | SemiDet -> "semidet"
           | Nondet -> "nondet")
          goals r.name (mode_marker r))
      rules
  in
  String.concat "\n" (header :: lines)

(* ========================================================================== *)
(* {1 L5 — pluc ledger-cost measurement on residual UPLC (Tier-12 W1)}        *)
(* ========================================================================== *)

(** Ledger execution cost reported by [pluc] (CPU steps + memory units).

    These are the Cardano execution units [pluc] reports via
    [--costs-stdout] — the metric CABOL performance is measured in (see
    [AGENTS.md] Performance Measurement: CPU steps + memory units, not
    wall-clock compile time). [None] fields when [pluc] is absent or the
    output could not be parsed. Mirrors the PasCard / AdaBasic / Karda
    [pluc_cost] conventions so the four-family lanes share one shape. *)
type pluc_cost = {
  cpu : int option;
  mem : int option;
}

(** Is [pluc] on [PATH]? Honesty gate: cost measurement is only asserted when
    this is true — pluc-dependent tests skip (not fail) on machines without
    pluc, mirroring the family [pluc_on_path] convention. *)
let pluc_on_path () : bool =
  Sys.command "command -v pluc >/dev/null 2>&1" = 0

(** Parse a [pluc] [--costs-stdout] line of the form [({cpu: N | mem: N})]
    into a [pluc_cost].

    Returns [{cpu = None; mem = None}] when the line does not match, so
    callers can tell "pluc ran but produced no costs" from a parse failure.
    Hand-rolled (no [Str] dependency) — scans for the [cpu:] / [mem:]
    markers and reads the following run of digits. *)
let parse_pluc_cost (line : string) : pluc_cost =
  let len = String.length line in
  let find_int_after (prefix : string) : int option =
    let plen = String.length prefix in
    let rec scan i =
      if i + plen > len then None
      else if String.sub line i plen = prefix then begin
        let j = ref (i + plen) in
        while !j < len && (line.[!j] = ' ' || line.[!j] = '\t') do incr j done;
        let start = !j in
        while !j < len && line.[!j] >= '0' && line.[!j] <= '9' do incr j done;
        if !j > start then
          (* DEF-K-05 (defect packet 2026-09-27): the digit run comes from
             pluc output; a corrupted or adversarially long run used to raise
             Failure from int_of_string. Parse it defensively — an
             out-of-range cost reads as missing cost data, not a crash. *)
          int_of_string_opt (String.sub line start (!j - start))
        else None
      end
      else scan (i + 1)
    in
    scan 0
  in
  { cpu = find_int_after "cpu:"; mem = find_int_after "mem:" }

(** Measure the ledger cost of [uplc_text] via [pluc --costs-stdout].

    Writes the UPLC to a temp file and runs pluc through the shared
    substrate runner [Pluc_process.run_contained] (M45, defect campaign
    2026-09-13: this route used to shell out with [Sys.command] — no wall
    clock bound, stderr discarded to /dev/null). The residual is a
    [program (lam ctx body)], so pluc is given [--arg '(con unit ())'] — a
    dummy argument to run the walk (the host-built-list residual ignores
    [ctx]; the SC-residual below reads a Data blob but pluc supplies a unit
    arg, which still parses + reduces the constant builtins). Returns
    [Error] when [pluc] is missing, is killed, exceeds its 20s wall clock,
    or emits no cost line — a failing run's captured stderr is quoted into
    the diagnostic. Callers must guard with [pluc_on_path]. Mirrors the
    Karda / AdaBasic semantics (reimplemented under cardalog, not
    imported). *)
let pluc_cost_of_uplc ?(apply : string option) ?(program : string = "pluc")
    ?(wall_seconds : float = 20.0) (uplc_text : string) :
    (pluc_cost, string) result =
  let module Pluc = Pluc_process in
  let arg = Option.value apply ~default:"(con unit ())" in
  let outcome =
    Pluc.with_temp_files ~prefix:"cardalog_cost_"
      (fun input _output ->
        match Pluc.try_write_text input uplc_text with
        | Error message -> Error message
        | Ok () -> (
            match
              Pluc.run_contained ~program
                ~argv:(Array.of_list (program :: Pluc.argv_costs_stdout ~arg ~input))
                ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
                ~stdin:Pluc.Dev_null_stdin ~wall_seconds
                ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
                ~output_bytes:Pluc.max_output_bytes
            with
            | Error failure ->
                Error (Pluc.contained_failure_message failure)
            | Ok result -> (
                match result.Pluc.status with
                | Pluc.Exited 0 ->
                    let text = Bytes.to_string result.Pluc.stdout in
                    (match Pluc.cost_line_of_output text with
                     | Some cost -> Ok cost
                     | None -> Error "pluc ran but emitted no cost line")
                | Pluc.Exited code ->
                    let stderr = String.trim (Bytes.to_string result.Pluc.stderr) in
                    Error
                      (Printf.sprintf
                         "pluc --costs-stdout failed (exit %d)%s; ensure pluc \
                          on PATH"
                         code
                         (if stderr = "" then ""
                          else Printf.sprintf "; stderr: %s" stderr))
                | Pluc.Signaled signal ->
                    let stderr = String.trim (Bytes.to_string result.Pluc.stderr) in
                    Error
                      (Printf.sprintf
                         "pluc --costs-stdout was killed by signal %d%s; ensure \
                          pluc on PATH"
                         signal
                         (if stderr = "" then ""
                          else Printf.sprintf "; stderr: %s" stderr)))))
  in
  match outcome with
  | Error message -> Error message
  | Ok { Pluc.cpu; mem } -> Ok { cpu = Some cpu; mem = Some mem }

(** Flat-encode [uplc_text] via [pluc --echo --output-format flat] through
    the shared substrate runner [Pluc_process.run_contained] (M45: the fc03
    C7 / fc05 C6b serialization routes used to shell out with
    [timeout 30 pluc … 2>/dev/null] — GNU-[timeout]-only, no captured
    stderr, and an unbounded run wherever [timeout] is absent). [None] when
    pluc is missing, fails, is killed, or exceeds its 30s wall clock — the
    Option contract the C7/C6b evidence suites pin. Callers must guard with
    [pluc_on_path]. *)
let pluc_flat_encode ?(prefix : string = "cardalog_flat_")
    ?(program : string = "pluc") ?(wall_seconds : float = 30.0)
    (uplc_text : string) : Bytes.t option =
  let module Pluc = Pluc_process in
  (* No [pluc_on_path] pre-guard: a missing pluc fails inside the contained
     runner as [Program_missing] and maps to the same [None] the old PATH
     guard produced. *)
  let result =
      Pluc.with_temp_files ~prefix (fun input _output ->
          match Pluc.try_write_text input uplc_text with
          | Error _ -> Ok None
          | Ok () -> (
              match
                Pluc.run_contained ~program
                  ~argv:(Array.of_list (program :: Pluc.argv_echo_flat ~input))
                  ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
                  ~stdin:Pluc.Dev_null_stdin ~wall_seconds
                  ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
                  ~output_bytes:Pluc.max_output_bytes
              with
              | Error _ -> Ok None
              | Ok result -> (
                  match result.Pluc.status with
                  | Pluc.Exited 0 when Bytes.length result.Pluc.stdout > 0 ->
                      Ok (Some result.Pluc.stdout)
                  | _ -> Ok None))
          )
    in
    match result with Ok flat -> flat | Error _ -> None

(** Measure the ledger cost of a residual compile outcome's UPLC via [pluc].

    The residual is [program (lam ctx body)] so the unit apply-arg is passed
    (matches the family convention). [Error] when [artifacts = None] or
    [pluc] fails (see [pluc_cost_of_uplc]). *)
let pluc_cost_of_outcome ?(apply : string option) (out : Compile.compile_outcome)
    : (pluc_cost, string) result =
  match out.artifacts with
  | None -> Error "no artifacts (compile failed before pluc)"
  | Some arts ->
      let apply = Option.value apply ~default:"(con unit ())" in
      pluc_cost_of_uplc ~apply arts.uplc_text

(** Measure the ledger cost of the CardaLog residual {b conservation} policy —
    the canonical residual sum/conservation program for L5. Compiles the
    two-bag conservation residual (W7 shape: two on-chain folds compared
    with [PEq]) and measures it under [pluc]. This is the L5 deliverable:
    a measured {cpu; mem} pair for a residual sum/conservation program,
    proving the UPLC the backend emits parses + reduces under pluc (real
    UPLC, not just bracket text). Mirrors [pluc_cost_of_residual] in Karda /
    AdaBasic. Returns [Error] when [pluc] is missing or the compile failed. *)
let pluc_cost_of_residual_with ?requested_optimization ?name ?(apply : string option) (base : fact_base)
    ~(in_pred : pred) ~(in_col : int) ~(out_pred : pred) ~(out_col : int) () :
    (pluc_cost, string) result =
  let name = Option.value name ~default:"cardalog-L5-conservation" in
  let out =
    compile_residual_conservation_with ?requested_optimization ~name base ~in_pred ~in_col ~out_pred
      ~out_col ()
  in
  let apply = Option.value apply ~default:"(con unit ())" in
  pluc_cost_of_outcome ~apply out

(** Render a measured cost as ["cpu=N mem=N"], or ["?"] when both axes are
    [None] (when both are [None]). Pure; pairs with [pluc_cost_of_residual].
    Mirrors [string_of_pluc_cost] in Karda / AdaBasic. *)
let pluc_cost_of_residual ?name ?apply __p1 ~in_pred ~in_col ~out_pred ~out_col __p2 =
  pluc_cost_of_residual_with ?name ?apply __p1 ~in_pred ~in_col ~out_pred ~out_col __p2

let string_of_pluc_cost (c : pluc_cost) : string =
  match (c.cpu, c.mem) with
  | Some cpu, Some mem -> Printf.sprintf "cpu=%d mem=%d" cpu mem
  | Some cpu, None -> Printf.sprintf "cpu=%d mem=?" cpu
  | None, Some mem -> Printf.sprintf "cpu=? mem=%d" mem
  | None, None -> "?"
