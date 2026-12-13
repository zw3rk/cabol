(** Shared pure CPS sweep machinery.

    Extracted from the retired PERFORM-statement lowering: the
    continuation-sharing sweep ([sweep_shared_continuations]), the
    CPS size/depth metrics, the halt-erasure guard
    ([assert_no_halt_erase] / [may_halt]), and the continuation
    statistics attribution used by the optimizer, the backend, UPLC
    codegen and the tests. This module depends only on [Cps_ast],
    [Transform_utils] and [Transform_error]; it contains no AST
    (source-language) lowering. *)

open Cps_ast

module Utils = Transform_utils
module Error = Transform_error

let fresh_cont = Utils.fresh_cont

module VarSet = Set.Make (String)
module VarMap = Map.Make (String)

(** Source locations are transparent to codegen and budgets. *)
let rec strip_located_term = function
  | TLocated (_, t) -> strip_located_term t
  | t -> t

(** If [e] is a loop fixpoint application [(fix (lambda self. ...))],
    return the self binder name. Loops are the only producers of
    [fix] applications. Deliberately NOT matched through [TLocated]
    at head/binder positions (lane 42 r10, F1): no front end wraps
    [fix]/[lambda] values or self binders (CardaLog FC03 builds them
    with a raw local helper; only application nodes made by
    [Cps_builder] carry wrappers), and widening here could newly
    refuse other front ends' wrapped fix spines. See
    [tail_applies_var] for the occurring shape.
    Lane 42 r11, B1: the exemption is sound only when the fix
    application provably yields a deferred closure — the self-lambda's
    body (through [TLocated]) is itself a [lambda] application, the
    loop-kernel shape the transform (varying/until/map) and the front
    ends (e.g. FC03's nested parameter lambdas) produce. A self-lambda
    whose body halts immediately [(fix (lambda self. THalt ...))]
    runs that halt when the fix is evaluated, so it may halt and must
    be refused.
    Lane 42 r12, B1 residual (REVIEW-R5): the inner [lambda]
    application constructs a closure only for the two shapes codegen
    lowers to [Lambda] ([codegen_textual.ml]) — zero arguments (the
    marker itself, an identity closure) and exactly [[param; body]]
    with [param] a variable through [TLocated]. Any other arity, or a
    non-variable first argument, lowers to strict identity application,
    which evaluates its arguments when the fix is evaluated: an
    ordinary strict application, not a loop, and never eligible for
    the loop exemption. *)
let loop_self_of e =
  match strip_located_term e with
  | TApp (TValue (VBuiltin "fix"), [ selflam ]) -> (
      match strip_located_term selflam with
      | TApp (TValue (VBuiltin "lambda"), [ TVar self; body ]) -> (
          match strip_located_term body with
          | TApp (TValue (VBuiltin "lambda"), []) -> Some self
          | TApp (TValue (VBuiltin "lambda"), [ p; _ ]) -> (
              match strip_located_term p with
              | TVar _ -> Some self
              | _ -> None)
          | _ -> None)
      | _ -> None)
  | _ -> None

(** True iff [tail] invokes the loop bound by [TLet (lv, fix, tail)]:
    a direct application, possibly under the loop-exit join
    [TLetCont] that lane 44 binds around the whole loop application
    (the invocation sits in the join's continuation body; the join
    argument is the exit code, never the invocation, so it is not
    scanned — scanning it would let a halting kernel hidden in the
    argument slip past the guard). A fix spine is a closure value,
    so recognising the invocation keeps the guard's loop-binding
    precision. Also possibly under the VARYING-IN-MAP variant's
    [PUnMapData] bind. The applied head is matched through
    [TLocated] (lane 42 r10, F1): [Cps_builder.app] wraps the head
    variable, so without this the guard misreads a genuine loop tail
    call as a non-loop binding and refuses a tree that satisfies the
    invariant. *)
let rec tail_applies_var lv t =
  match strip_located_term t with
  | TApp (f, _) -> (
      match strip_located_term f with TVar v -> v = lv | _ -> false)
  | TLetCont (_, _, cont_body, _) -> tail_applies_var lv cont_body
  | _ -> false

(** True iff [tail] applies a variable other than [lv] as its head,
    possibly under the loop-exit join [TLetCont] (mirroring
    [tail_applies_var]): the lane 42 r10/r11 negative control — a
    fix-spine binding whose tail invokes a different variable is
    sequencing after a may-halt term, not the loop invocation, and
    must still refuse even though the spine is a closure value
    (lane 86 r26 exemption in [assert_no_halt_erase]). *)
let rec tail_applies_other_var lv t =
  match strip_located_term t with
  | TApp (f, _) -> (
      match strip_located_term f with TVar v -> v <> lv | _ -> false)
  | TLetCont (_, _, cont_body, _) -> tail_applies_other_var lv cont_body
  | _ -> false

let perform_marker_prefix = "__cabol_perform_"

(** True iff [v] is a paragraph-call sentinel; returns the paragraph
    name when so. *)
let perform_marker_name (v : string) =
  let p = perform_marker_prefix in
  let pl = String.length p in
  if String.length v > pl && String.sub v 0 pl = p
  then Some (String.sub v pl (String.length v - pl))
  else None

(** Conservative halt reachability (lane 41 r9, H1 invariant): true if
    any [THalt] (GOBACK / ACCEPT / STOP-style halt) can execute when
    [term] runs. Descends through [TLet] bodies and right-hand sides
    (a halt there is strict: it executes, and codegen erases it in
    value position), [TLetCont] continuations and arguments, [TIf]
    arms (EVALUATE lowers to [TIf], so case arms are covered),
    selections, loop fixpoint spines (kernel lambdas, bodies, and
    exit rests at any nesting depth), and pasted paragraph bodies; an
    unresolved paragraph-call marker counts as halting (its body is
    unknown here — resolution sites recheck once it resolves).
    Descending stops only inside ordinary (non-kernel) lambdas: a
    closure value's body does not run at the binding point, and the
    pipeline produces no applied non-kernel lambdas. Applications,
    continuation applications, and primops take operands only
    (values: halts arise in statement positions, never inside
    operands). [TError] (REJECT) is not a halt: it compiles to a
    failing [Error] term that propagates past any sequenced rest, so
    it never erases. [branch_halts]/[reaches_thalt] answer the
    loop-aware "every/some path" questions for the precise drop
    paths; this predicate is the conservative backstop behind every
    fallback that sequences a rest after a term. A [fix]-headed
    application that is not a recognized loop spine ([loop_self_of])
    strictly applies its self-lambda at binding time, so it is
    conservatively may-halt (lane 42 r12, REVIEW-R5 residual:
    non-closure marker applications evaluate their arguments). *)
let rec may_halt_in in_kernel t =
  match t with
  | TLocated (_, t) -> may_halt_in in_kernel t
  | THalt _ -> true
  | TError _ | TValue _ -> false
  | TVar v -> perform_marker_name v <> None
  | TLet (_, e, b) -> may_halt_in in_kernel b || may_halt_in in_kernel e
  | TLetCont (_, _, c, a) ->
      may_halt_in in_kernel c || may_halt_in in_kernel a
  | TIf (c, th, el) ->
      may_halt_in in_kernel c || may_halt_in in_kernel th
      || may_halt_in in_kernel el
  | TSelect (e, _) -> may_halt_in in_kernel e
  | TApp (TValue (VBuiltin "fix"), [ selflam ]) as fixapp -> (
      (* Lane 42 r12, B1 residual (REVIEW-R5): only a recognized loop
         spine evaluates to a deferred closure without running anything.
         Any other [fix]-headed application strictly applies its
         self-lambda, evaluating a non-closure marker application at
         binding time — conservatively may-halt, so the guard refuses
         rather than exempting it as a loop. *)
      match loop_self_of fixapp with
      | Some _ -> may_halt_in true selflam
      | None -> true)
  | TApp (TValue (VBuiltin "fix"), _) -> true
  | TApp (TValue (VBuiltin "lambda"), [ TVar _; inner ]) ->
      in_kernel && may_halt_in true inner
  | TConstr _ | TCase _ -> false
  | TApp _ | TContApp _ | TPrimApp _ -> false

let may_halt t = may_halt_in false t

(** Exact alpha-equality (lane 42 W4, pairing fixed lane 42 R3):
    simultaneous traversal pairing bound value variables and bound
    continuation names positionally; free names must be identical;
    locations transparent. Guards the hash groups against collisions
    before any sharing. *)
let alpha_equal_terms_full t1 t2 =
  (* Positional binder lookup (lane 42 R3): [pairs] maps pattern
     binders to candidate binders, most recent (innermost) first. A
     name occurrence is identified by the index of its innermost
     binder: the first pair whose fst (pattern side) or snd
     (candidate side) spells the name. *)
  let pos_fst x pairs =
    let rec go i = function
      | [] -> None
      | (a, _) :: rest -> if a = x then Some i else go (i + 1) rest
    in
    go 0 pairs
  in
  let pos_snd y pairs =
    let rec go i = function
      | [] -> None
      | (_, b) :: rest -> if b = y then Some i else go (i + 1) rest
    in
    go 0 pairs
  in
  (* Bijective binder pairing (lane 42 R3): two occurrences are the
     same variable iff both sides are free (no innermost binder on
     either side) and spelled the same, or both bound at the same
     pair position. The one-directional test this replaces accepted
     a free pattern name against a same-spelled bound candidate
     name (and the [Some] branch never checked the candidate side
     was bound innermost), so a loop over the WS item I matched a
     loop binding I as its counter and the shared jump read the
     wrong value (review B1). Same rule governs value names
     ([pairs]) and continuation names ([pairs_c]). *)
  let same_at pairs x y =
    match (pos_fst x pairs, pos_snd y pairs) with
    | None, None -> x = y
    | Some i, Some j -> i = j
    | _ -> false
  in
  let rec eq pairs pairs_c t1 t2 =
    match (t1, t2) with
    | TLocated (_, t1), _ -> eq pairs pairs_c t1 t2
    | _, TLocated (_, t2) -> eq pairs pairs_c t1 t2
    | TValue v1, TValue v2 -> v1 = v2
    | TVar x, TVar y -> same_at pairs x y
    | TError e1, TError e2 -> e1 = e2
    | TLet (x, e, b), TLet (x', e', b') ->
        eq pairs pairs_c e e' && eq ((x, x') :: pairs) pairs_c b b'
    | TLetCont (k, ps, c, a), TLetCont (k', ps', c', a') -> (
        match
          (try
             List.fold_left2
               (fun acc p p' ->
                 match acc with None -> None | Some l -> Some ((p, p') :: l))
               (Some []) ps ps'
           with Invalid_argument _ -> None)
        with
        | None -> false
        | Some ppairs ->
            eq (ppairs @ pairs) ((k, k') :: pairs_c) c c'
            && eq pairs ((k, k') :: pairs_c) a a')
    | TApp (TValue (VBuiltin "lambda"), [ TVar v; inner ]), TApp
        ( TValue (VBuiltin "lambda"),
          [ TVar v'; inner' ] ) ->
        eq ((v, v') :: pairs) pairs_c inner inner'
    | TApp (f, args), TApp (f', args') -> (
        match
          List.fold_left2
            (fun acc a a' -> acc && eq pairs pairs_c a a')
            true args args'
        with
        | res -> res && eq pairs pairs_c f f'
        | exception Invalid_argument _ -> false)
    | TContApp (k, args), TContApp (k', args') ->
        same_at pairs_c k k'
        &&
        (try List.for_all2 (eq pairs pairs_c) args args'
         with Invalid_argument _ -> false)
    | TPrimApp (op, args, k), TPrimApp (op', args', k') ->
        op = op'
        && same_at pairs_c k k'
        &&
        (try List.for_all2 (eq pairs pairs_c) args args'
         with Invalid_argument _ -> false)
    | TIf (c, th, el), TIf (c', th', el') ->
        eq pairs pairs_c c c' && eq pairs pairs_c th th'
        && eq pairs pairs_c el el'
    | TSelect (e, f), TSelect (e', f') -> f = f' && eq pairs pairs_c e e'
    | THalt t, THalt t' -> eq pairs pairs_c t t'
    | _ -> false
  in
  eq [] [] t1 t2

(* Lane-42 R5 physical-identity shortcut: [t1] and [t2] are compared
   under the empty environment here, and identical traversal of the
   same object pairs every binder with itself, so [same_at] holds at
   every occurrence and the result is [true] — exactly what the full
   traversal below would compute, in O(1). In particular the sweep's
   [replace_occurrences] always re-tests a group's [sample1] against
   the body site it was scanned from (the same object); that hit now
   costs nothing. No decision changes: the returned boolean is the
   same, only faster. *)
let alpha_equal_terms t1 t2 =
  if t1 == t2 then true else alpha_equal_terms_full t1 t2

(** CPS node count. [TLocated] is transparent so source maps do not
    move the budget; every other node counts 1 plus its children.
    (Moved up from the pasted-size section: the lane-42 statistics
    wrapper below needs it, and OCaml needs the definition first.) *)
let rec cps_node_count term =
  let sum counts = List.fold_left ( + ) 0 counts in
  match term with
  | TLocated (_, t) -> cps_node_count t
  | TValue _ | TVar _ | TError _ -> 1
  | TLet (_, e, b) -> 1 + cps_node_count e + cps_node_count b
  | TLetCont (_, _, c, a) -> 1 + cps_node_count c + cps_node_count a
  | TApp (f, args) -> 1 + cps_node_count f + sum (List.map cps_node_count args)
  | TContApp (_, args) -> 1 + sum (List.map cps_node_count args)
  | TPrimApp (_, args, _) -> 1 + sum (List.map cps_node_count args)
  | TIf (c, t, e) -> 1 + cps_node_count c + cps_node_count t + cps_node_count e
  | TSelect (e, _) -> 1 + cps_node_count e
  | TConstr (_, fields) ->
      1 + List.fold_left (fun acc f -> acc + cps_node_count f) 0 fields
  | TCase (s, branches) ->
      1 + cps_node_count s
      + List.fold_left (fun acc b -> acc + cps_node_count b) 0 branches
  | THalt t -> 1 + cps_node_count t

(* {1 Continuation-sharing statistics (lane 42 W1)}

   Default-off per-compile diagnostic ([CABOL_DEBUG_CONT_STATS=1]):
   the sweep reports one [cont-stats sweep ...] line per
   [sweep_shared_continuations] call, and callers report per-stage
   CPS node counts. Output goes to stderr; normal builds (flag
   unset) are unaffected: the counters ride on the existing
   traversal and the tree is built identically. *)

let cont_stats_enabled () =
  Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_CONT_STATS" = Some "1"

(** Sweep phase timers (lane 42 R4 P1): accumulated [Sys.time] CPU
    seconds per [sweep_shared_continuations] invocation ([scan]:
    [scan_subtrees]; [groups]: group filter/sort; [trial]: each
    [try_groups] trial including its node counts; [share]:
    [share_after_at_top] within a trial; [replace]:
    [replace_occurrences] (structural prefilter plus exact test)
    within a share; [total]: the whole sweep).
    Reset at sweep entry, printed only under [CABOL_DEBUG_CONT_STATS=1].
    When the flag is unset the clock is never read and no line is
    printed, so the tree is built identically. *)
let sweep_t_scan = ref 0.0
let sweep_t_groups = ref 0.0
let sweep_t_trial = ref 0.0
let sweep_t_share = ref 0.0
let sweep_t_replace = ref 0.0
let sweep_t_total = ref 0.0
let sweep_n_trials = ref 0

let sweep_timeit r f =
  if not (cont_stats_enabled ()) then f ()
  else
    let t0 = Sys.time () in
    let y = f () in
    r := !r +. (Sys.time () -. t0);
    y

let sweep_timers_reset () =
  sweep_t_scan := 0.0;
  sweep_t_groups := 0.0;
  sweep_t_trial := 0.0;
  sweep_t_share := 0.0;
  sweep_t_replace := 0.0;
  sweep_t_total := 0.0;
  sweep_n_trials := 0

(** First source line in preorder with a real filename, or 0 for
    fully synthesized terms (e.g. a loop's recursive call). Used for
    the lane-42 statistics attribution. *)
let rec cont_stats_line term =
  let rec find = function
    | [] -> 0
    | t :: rest -> ( match cont_stats_line t with 0 -> find rest | n -> n)
  in
  match term with
  | TLocated (loc, t) ->
      if loc.filename <> "" then loc.line_start else cont_stats_line t
  | TLet (_, a, b) -> find [ a; b ]
  | TLetCont (_, _, c, b) -> find [ c; b ]
  | TApp (f, args) -> find (f :: args)
  | TContApp (_, args) -> find args
  | TPrimApp (_, args, _) -> find args
  | TIf (c, t, e) -> find [ c; t; e ]
  | TSelect (r, _) -> cont_stats_line r
  | THalt t -> cont_stats_line t
  | TConstr (_, fields) -> find fields
  | TCase (s, branches) -> find (s :: branches)
  | TValue _ | TVar _ | TError _ -> 0

(** Refuse a halt-erasing fallback (lane 41 r9, H1 option (b)): the
    sequenced term may halt, the caller continues, and no completion
    point could be found to thread the rest through. Never silently
    wrap: wrapping would erase the halt in value position. Carries
    the paragraph name when the site knows it (marker arms); the
    location is the call site when the term carries one, else the
    statement currently being transformed, else unlocated (still a
    refusal, via the generic unsupported-pattern rendering). *)

let refuse_halt_erase ?para ?(site = "?") locs =
  (match Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_REFUSAL_SITE" with
   | Some "1" -> Printf.eprintf "REFUSAL-SITE %s\n%!" site
   | _ -> ());
  let msg =
    match para with
    | Some p ->
        Printf.sprintf
          "cannot lower PERFORM of %s: it may halt and the caller \
           continues; please restructure"
          p
    | None ->
        "cannot lower PERFORM: it may halt and the caller continues; \
         please restructure"
  in
  let loc =
    match locs with [] -> !Utils.current_stmt_loc | loc :: _ -> Some loc
  in
  Error.raise_located loc msg

(** Always-on H1 guard (lane 41 r10, K4; REVIEW-R3 N11): no [TLet]
    may sequence a rest after a term that may halt — codegen lowers
    [THalt t] to just [t] (codegen_textual.ml), so any [TLet (x, e, b)]
    with [may_halt e] erases the halt, whatever [b] is. There are no
    exemptions. A loop binding [TLet (lv, fix, app)] where [fix] is the
    fix spine ([loop_self_of]) and [app] invokes it ([tail_applies_var])
    is not sequencing: [fix] is a closure value whose kernel halts run
    only when [app] runs, so it is skipped here (precision, not an
    exemption — the r9 unit/bare-call/payload-agreement exemptions are
    deleted). Kernel closure bodies ([fix]/[lambda] builtins) run when
    invoked, so they are walked in tail position; all other operands
    are walked out of tail. Any violation raises the located H1 refusal
    (with the paragraph name when known), never silently erases. *)
let assert_no_halt_erase ?para term =
  let rec walk tail t =
    match t with
    | TLocated (_, inner) -> walk tail inner
    | TLet (x, e, b) ->
        let is_loop_binding =
          match loop_self_of e with
          | Some _ -> tail_applies_var x b
          | None -> false
        in
        (* Lane 86 r26 (review r22 B5b): binding a closure value
           sequences nothing — a lambda or a recognized loop spine
           (deferred closure, lane 42 r12) never halts at the binding
           point; the halt its body may contain runs only when the
           closure is invoked (the walk below still checks the body,
           in tail position for lambdas). Without this a shared call
           inside a pasted loop kernel — whose return continuation is
           a lambda reaching the program rest — falsely trips the
           guard. Plain variables stay checked (a surviving marker
           must still fire here); non-spine [fix] applications run at
           the binding point and stay checked. *)
        let is_value_binding =
          match strip_located_term e with
          | TValue _ -> true
          | TApp (f, _) -> (
              match strip_located_term f with
              | TValue (VBuiltin "lambda") -> true
              (* Wave 3f-4a: the fix-spine clause must not exempt a
                 tail applying a different variable (lane 42 r10/r11
                 negative control, test_located_cps case (b)); lambda-
                 headed continuation tails (lane 86 r26 shape) and the
                 genuine loop invocation stay exempt. *)
              | TValue (VBuiltin "fix") ->
                  loop_self_of e <> None && not (tail_applies_other_var x b)
              | _ -> false)
          | _ -> false
        in
        if may_halt e && not is_loop_binding && not is_value_binding then
          refuse_halt_erase ?para ~site:"final-guard" []
        else begin
          walk false e;
          walk tail b
        end
    | TLetCont (_, _, c, a) ->
        walk true c;
        walk tail a
    | TApp (TValue (VBuiltin "fix"), [ selflam ]) ->
        walk true selflam
    | TApp (TValue (VBuiltin "lambda"), [ TVar _; inner ]) ->
        walk true inner
    | TApp (f, args) ->
        walk false f;
        List.iter (walk false) args
    | TContApp (_, args) -> List.iter (walk false) args
    | TPrimApp (_, args, _) -> List.iter (walk false) args
    | TIf (c, th, el) ->
        walk false c;
        walk tail th;
        walk tail el
    | TSelect (e, _) -> walk false e
    | THalt inner ->
        if not tail then refuse_halt_erase ?para ~site:"final-guard" []
        else walk false inner
    | TConstr _ | TCase _ -> ()
    | TValue _ | TVar _ | TError _ -> ()
  in
  walk true term

(** Final-tree hash-cons groups (lane 42 W4). Push-time recording
    proved stale: pushed continuations are rewritten beyond
    recognition before the end of lowering (CU-213: every push with
    copies>=2 reaches the sweep with occ=0 AND alpha_occ=0 —
    paragraph substitution and chunk/function assembly rewrite pushed
    regions, so the recorded pre-rewrite term never matches the final
    tree, while the final copies match EACH OTHER). The sweep
    therefore groups what is ACTUALLY repeated in the final tree:
    one bottom-up pass hashes every subtree (bound value/continuation
    names by de Bruijn depth, free names by string, locations
    transparent), counts occurrences per hash, and retains two sample
    terms per group for an exact alpha-equality check before sharing
    (hash collisions must never merge different terms). O(size) per
    pass; passes repeat only after an actual share (each share
    strictly decreases CPS nodes, so the loop terminates). *)
type hash_group = {
  mutable count : int;
  mutable sample1 : term;
  mutable sample2 : term option;
}

let combine_hash h1 h2 = h1 * 65599 + h2

(** Bottom-up alpha-insensitive hash with occurrence recording. The
    [TApp (lambda, [var; inner])] shape binds [var] in [inner] (loop
    accumulator/counter lambdas), like [TLet]. NOTE (lane 42 R4): this
    hash is context-sensitive — a variable bound outside the visited
    subtree hashes by its enclosing depth — so textually identical
    copies at different nesting depths land in different groups (seen
    on CU-044: eight alpha-equal 5204-node groups). The sweep's groups
    are therefore only trial triggers; the replaced set is decided by
    the matcher over the whole body (see [replace_occurrences]), and
    occurrence counts keep their lane-42 R3 meaning (a [TLocated]
    wrapper and its inner term register as two occurrences, as before:
    deduping them flips the profit estimate and loses shares whose
    delta is genuinely negative, so the R3 choice is kept).

    Lane 86 r32 (review r30 B4): sequence-number environments. The old
    association lists re-incremented every entry per binder and scanned
    per variable — O(depth) each, O(n·d) on deep nests (13 s of the f10
    sweep). Each map stores the binder's sequence number; the current
    sequence rides alongside, so depth is [current - bound] with no
    per-binder rewalk: O(log U) per operation. Value and continuation
    namespaces keep separate sequences (binders in one never shifted
    the other's depths before, and still don't). Shadowing keeps the
    latest binding exactly as the cons-cell version did; every depth
    value produced is identical to the old walk's, so hashes, groups
    and shares are unchanged. *)
let scan_subtrees table body =
  let rec scan sv sc vm cm t =
    let h =
      match t with
      | TLocated (_, t) -> scan sv sc vm cm t
      | TValue v -> combine_hash 1 (Hashtbl.hash v)
      | TVar v -> (
          match VarMap.find_opt v vm with
          | Some b -> combine_hash 2 (sv - b)
          | None -> combine_hash 3 (Hashtbl.hash v))
      | TError e -> combine_hash 4 (Hashtbl.hash e)
      | TLet (x, e, b) ->
          let he = scan sv sc vm cm e in
          combine_hash he (scan (sv + 1) sc (VarMap.add x (sv + 1) vm) cm b)
      | TLetCont (k, ps, c, a) ->
          let sc1 = sc + 1 in
          let cm1 = VarMap.add k sc1 cm in
          let sv1, vm1 =
            List.fold_left
              (fun (s, m) p -> (s + 1, VarMap.add p (s + 1) m))
              (sv, vm) ps
          in
          combine_hash (scan sv1 sc1 vm1 cm1 c) (scan sv sc1 vm cm1 a)
      | TApp (TValue (VBuiltin "lambda"), [ TVar v; inner ]) ->
          combine_hash 11 (scan (sv + 1) sc (VarMap.add v (sv + 1) vm) cm inner)
      | TApp (f, args) ->
          List.fold_left
            (fun acc a -> combine_hash acc (scan sv sc vm cm a))
            (scan sv sc vm cm f)
            args
      | TContApp (k, args) ->
          let hk =
            match VarMap.find_opt k cm with
            | Some b -> combine_hash 5 (sc - b)
            | None -> combine_hash 6 (Hashtbl.hash k)
          in
          List.fold_left
            (fun acc a -> combine_hash acc (scan sv sc vm cm a))
            hk args
      | TPrimApp (op, args, k) ->
          let hk =
            match VarMap.find_opt k cm with
            | Some b -> combine_hash 7 (sc - b)
            | None -> combine_hash 8 (Hashtbl.hash k)
          in
          List.fold_left
            (fun acc a -> combine_hash acc (scan sv sc vm cm a))
            (combine_hash 9 (combine_hash (Hashtbl.hash op) hk))
            args
      | TIf (c, th, el) ->
          combine_hash
            (scan sv sc vm cm c)
            (combine_hash (scan sv sc vm cm th) (scan sv sc vm cm el))
      | TSelect (e, f) ->
          combine_hash (scan sv sc vm cm e) (Hashtbl.hash f)
      | TConstr (tag, fields) ->
          List.fold_left
            (fun acc f -> combine_hash acc (scan sv sc vm cm f))
            (combine_hash 12 tag) fields
      | TCase (s, branches) ->
          List.fold_left
            (fun acc b -> combine_hash acc (scan sv sc vm cm b))
            (scan sv sc vm cm s) branches
      | THalt t -> combine_hash 10 (scan sv sc vm cm t)
    in
    (match Hashtbl.find_opt table h with
    | Some g ->
        g.count <- g.count + 1;
        (match g.sample2 with None -> g.sample2 <- Some t | Some _ -> ())
    | None ->
        Hashtbl.add table h { count = 1; sample1 = t; sample2 = None });
    h
  in
  scan 0 0 VarMap.empty VarMap.empty body

(** Minimum subtree size (CPS nodes) for a hash-cons share
    candidate (lane 42 W4, raised lane 42 R2 option B). CPS-node
    profit does not predict UPLC bytes: the O3 pipeline after the
    sweep (beta/float/factor/CSE) re-inlines or re-prices shared
    lambdas, so even giant CPS-profitable shares can net UPLC growth
    (CU-010: three 466-582-node shares net +151 flat bytes;
    auction_english: a 1235-node share nets +2). The floor therefore
    sits above every measured growing group: no program may grow
    versus lane 41 at any level (user decision 2026-11-02, option B).
    Giant groups above the floor still share (CU-044 keeps four
    multi-thousand-node shares). *)
let min_share_nodes = 2400

(** Maximum CPS nesting depth of a term (lane 42 W4): every
    constructor adds one level, locations are transparent. The
    sweep budgets shares against this (see [sweep_shared_continuations]). *)
let rec cps_max_depth t =
  match t with
  | TLocated (_, t) -> cps_max_depth t
  | TValue _ | TVar _ | TError _ -> 0
  | TLet (_, e, b) -> 1 + max (cps_max_depth e) (cps_max_depth b)
  | TLetCont (_, _, c, a) -> 1 + max (cps_max_depth c) (cps_max_depth a)
  | TApp (f, args) ->
      1
      + max
          (cps_max_depth f)
          (List.fold_left (fun m a -> max m (cps_max_depth a)) 0 args)
  | TContApp (_, args) ->
      1 + List.fold_left (fun m a -> max m (cps_max_depth a)) 0 args
  | TPrimApp (_, args, _) ->
      1 + List.fold_left (fun m a -> max m (cps_max_depth a)) 0 args
  | TIf (c, th, el) ->
      1 + max (cps_max_depth c) (max (cps_max_depth th) (cps_max_depth el))
  | TSelect (e, _) -> 1 + cps_max_depth e
  | TConstr (_, fields) ->
      1 + List.fold_left (fun acc f -> max acc (cps_max_depth f)) 0 fields
  | TCase (s, branches) ->
      1
      + max (cps_max_depth s)
          (List.fold_left (fun acc b -> max acc (cps_max_depth b)) 0 branches)
  | THalt t -> 1 + cps_max_depth t

(* Replace every alpha-equivalent occurrence of [pat] with [by]
    (lane 42 W4; pruned lane 42 R4): hash-cons groups are
    alpha-insensitive (bound names may differ per copy), so matching is
    exact alpha-equality, not structural identity. A replaced occurrence
    keeps its outermost source location on the call, so no occurrence
    loses its map entries to the shared body. Callers ensure [by]
    contains no [pat] (fresh continuation applications), so one pass
    terminates with all copies shared.

    Lane-42 R4 pruning: each node costs a cheap structural hash
    instead of an [alpha_equal_terms] traversal, and only
    structural-hash hits pay for the exact test, so a trial costs one
    cheap linear walk plus O(matches x pattern), not
    O(body x pattern). The structural hash covers exactly what
    alpha-equality implies — constructor tags, arities, literal and
    field values — and ignores everything it does not (binder and
    variable names, continuations, locations; notably NO
    [TApp]-lambda special case, so it stays coarser than the matcher's
    case analysis in every arm). Hence alpha-equal implies
    structural-hash-equal, pruning is sound (a skipped node cannot be a
    match), and every hit is decided by the exact test, so the replaced
    set — and therefore the output bytes — are exactly the lane-42 R3
    set. (Restricting candidates to [scan_subtrees]' context-sensitive
    hash group instead would be unsound here: copies at different
    nesting depths hash apart — CU-044 shows eight alpha-equal
    5204-node groups — while the matcher unites them, so that
    restriction loses shares with genuinely negative delta. The R3
    whole-body, matcher-driven reach is kept.) Unchanged subtrees are
    returned physically intact (no rebuilding), so no-match trials
    allocate nothing. *)
(** Structural hash ignoring names, binders and locations (lane 42
    R4): shared fixed-arity combiners below feed both the pattern hash
    and the fused walk, so the two can never disagree. Fixed arities
    combine directly (no intermediate lists); only variadic argument
    lists fold. *)
let c1 tag a = combine_hash tag a
let c2 tag a b = combine_hash tag (combine_hash a b)
let c3 tag a b c = combine_hash tag (combine_hash a (combine_hash b c))
let cn tag hs = List.fold_left combine_hash tag hs

let rec struct_hash_term t =
  match t with
  | TLocated (_, t) -> struct_hash_term t
  | TValue v -> c1 1 (Hashtbl.hash v)
  | TVar _ -> 2
  | TError e -> c1 3 (Hashtbl.hash e)
  | TLet (_, e, b) -> c2 4 (struct_hash_term e) (struct_hash_term b)
  | TLetCont (_, _, c, a) -> c2 5 (struct_hash_term c) (struct_hash_term a)
  | TApp (f, args) ->
      let fv_h = match f with TValue v -> Hashtbl.hash v | _ -> 0 in
      cn 6 (fv_h :: struct_hash_term f :: List.map struct_hash_term args)
  | TContApp (_, args) -> cn 7 (0 :: List.map struct_hash_term args)
  | TPrimApp (op, args, _) ->
      cn 8 (Hashtbl.hash op :: List.map struct_hash_term args)
  | TIf (c, th, el) ->
      c3 9 (struct_hash_term c) (struct_hash_term th) (struct_hash_term el)
  | TSelect (e, f) -> c2 10 (struct_hash_term e) (Hashtbl.hash f)
  | TConstr (tag, fields) ->
      cn 12 (tag :: List.map struct_hash_term fields)
  | TCase (s, branches) ->
      cn 13 (struct_hash_term s :: List.map struct_hash_term branches)
  | THalt t -> c1 11 (struct_hash_term t)

let replace_occurrences pat by term =
  let h_pat = struct_hash_term pat in
  (* Fused walk: one bottom-up pass computing the structural hash of
     every node (same combiner as [struct_hash_term], so pattern and
     candidate hashes agree by construction) and rebuilding only along
     changed paths. Nodes whose hash differs from [h_pat] cannot be
     alpha-equal (the hash covers every constructor, arity and literal
     the matcher can distinguish) and skip the exact test; hits are
     decided by [alpha_equal_terms], exactly as lane-42 R3. *)
  let rec go term =
    let h, term' =
      match term with
      | TLocated (loc, t) ->
          let h0, t0' = go t in
          (h0, if t0' == t then term else TLocated (loc, t0'))
      | TLet (x, e, b) ->
          let he, e' = go e in
          let hb, b' = go b in
          ( c2 4 he hb,
            if e' == e && b' == b then term else TLet (x, e', b') )
      | TLetCont (k, ps, c, a) ->
          let hc, c' = go c in
          let ha, a' = go a in
          ( c2 5 hc ha,
            if c' == c && a' == a then term else TLetCont (k, ps, c', a') )
      | TApp (f, fargs) ->
          let hf, f' = go f in
          let fv_h = match f with TValue v -> Hashtbl.hash v | _ -> 0 in
          let h, changed, rev' =
            List.fold_left
              (fun (hh, ch, acc) a ->
                let ha, a' = go a in
                (combine_hash hh ha, ch || a' != a, a' :: acc))
              (combine_hash (combine_hash 6 fv_h) hf, f' != f, [])
              fargs
          in
          ( h,
            if not changed then term else TApp (f', List.rev rev') )
      | TContApp (k, cargs) ->
          let h, changed, rev' =
            List.fold_left
              (fun (hh, ch, acc) a ->
                let ha, a' = go a in
                (combine_hash hh ha, ch || a' != a, a' :: acc))
              (combine_hash 7 0, false, [])
              cargs
          in
          ( h,
            if not changed then term else TContApp (k, List.rev rev') )
      | TPrimApp (op, pargs, k) ->
          let h, changed, rev' =
            List.fold_left
              (fun (hh, ch, acc) a ->
                let ha, a' = go a in
                (combine_hash hh ha, ch || a' != a, a' :: acc))
              (combine_hash 8 (Hashtbl.hash op), false, [])
              pargs
          in
          ( h,
            if not changed then term else TPrimApp (op, List.rev rev', k) )
      | TIf (c, th, el) ->
          let hc, c' = go c in
          let hth, th' = go th in
          let hel, el' = go el in
          ( c3 9 hc hth hel,
            if c' == c && th' == th && el' == el then term
            else TIf (c', th', el') )
      | TSelect (e, f) ->
          let he, e' = go e in
          (c2 10 he (Hashtbl.hash f), if e' == e then term else TSelect (e', f))
      | THalt t ->
          let ht, t' = go t in
          (c1 11 ht, if t' == t then term else THalt t')
      | TConstr (tag, fs) ->
          let h, changed, rev' =
            List.fold_left
              (fun (hh, ch, acc) a ->
                let ha, a' = go a in
                (combine_hash hh ha, ch || a' != a, a' :: acc))
              (combine_hash 12 tag, false, [])
              fs
          in
          ( h,
            if not changed then term else TConstr (tag, List.rev rev') )
      | TCase (s, bs) ->
          let hs, s' = go s in
          let h, changed, rev' =
            List.fold_left
              (fun (hh, ch, acc) a ->
                let ha, a' = go a in
                (combine_hash hh ha, ch || a' != a, a' :: acc))
              (combine_hash 13 hs, s' != s, [])
              bs
          in
          ( h,
            if not changed then term else TCase (s', List.rev rev') )
      | (TValue _ | TVar _ | TError _) as leaf ->
          (struct_hash_term leaf, leaf)
    in
    if h = h_pat && alpha_equal_terms pat term then (h, by) else (h, term')
  in
  snd (go term)

(** Lane 86 r32 (review r30 B4): boolean version of [outer_cont_refs]
    with the identical traversal and shadowing, but exiting on the first
    outer continuation reference. [share_after_at_top] only tests
    emptiness, so the full set construction (a VarSet union per node)
    is pure overhead on vetoed groups. *)
exception Outer_cont_ref

(** Share one repeated continuation at program top (lane 42 W4).
    Binds [after] once as [TLetCont] around [body] with [after]'s
    free variables as parameters and replaces every occurrence with
    a same-variables application. Value-identical: each use site
    passes the variables the inline copy read (lexical resolution at
    the same position gives the same bindings), so the shared body
    evaluates with the same values at the same points; no read or
    write moves. Continuations are lazy (a bound [TLetCont] body runs
    only when applied), so hoisting past strict code is effect-free.
    Returns [body] unchanged unless profitable:
    [(occ-1)*|after| - occ*(1+|params|) - 1 - 2*occ - 2 > 0]
    (the margin covers wrapper overhead even if codegen inlines). The
    binder name is load-bearing (lane 42 R2 option B): codegen emits
    once only continuations whose binder carries the ["shared"] fresh
    prefix, so only sweep-created shares (never natural multi-use
    continuations) take the emit-once path. *)

let share_after_at_top ?nodes body after occ =
  (* Lane 86 r32 (review r30 B4): single traversal for both the
     parameter set and the outer-reference veto (was: a memoized
     free-vars query plus a separate veto walk). Mirrors
     [abs_free_body] (term namespace) and [outer_cont_refs] (cont
     namespace) arm for arm, including the raw (non-view) lambda
     shape and the TLetCont binding scopes. *)
  let free = ref VarSet.empty in
  let vetoed =
    let rec walk tbound cbound t =
      match t with
      | TLocated (_, t) -> walk tbound cbound t
      | TValue _ -> ()
      | TVar x ->
          if not (VarSet.mem x tbound) then free := VarSet.add x !free
      | TLet (y, t1, t2) ->
          walk tbound cbound t1;
          walk (VarSet.add y tbound) cbound t2
      | TLetCont (k, ps, c, a) ->
          let cbound' = VarSet.add k cbound in
          let tbound' =
            List.fold_left (fun b p -> VarSet.add p b) tbound ps
          in
          walk tbound' cbound' c;
          walk tbound cbound' a
      | TApp (TValue (VBuiltin "lambda"), [ TVar p; b ]) ->
          walk (VarSet.add p tbound) cbound b
      | TApp (f, args) ->
          walk tbound cbound f;
          List.iter (walk tbound cbound) args
      | TContApp (k, args) ->
          List.iter (walk tbound cbound) args;
          if not (VarSet.mem k cbound) then raise Outer_cont_ref
      | TPrimApp (_, args, k) ->
          List.iter (walk tbound cbound) args;
          if not (VarSet.mem k cbound) then raise Outer_cont_ref
      | TIf (c, th, el) ->
          walk tbound cbound c;
          walk tbound cbound th;
          walk tbound cbound el
      | TSelect (record, _) -> walk tbound cbound record
      | THalt t -> walk tbound cbound t
      | TConstr (_, fields) -> List.iter (walk tbound cbound) fields
      | TCase (s, branches) ->
          walk tbound cbound s;
          List.iter (walk tbound cbound) branches
      | TError _ -> ()
    in
    match walk VarSet.empty VarSet.empty after with
    | () ->
        false
    | exception Outer_cont_ref ->
        true
  in
  let params = VarSet.elements !free in
  if vetoed then body
  else
    let size =
      match nodes with Some n -> n | None -> cps_node_count after
    in
    let profit =
      (occ - 1) * size
      - occ * (1 + List.length params)
      - 1 - (2 * occ) - 2
    in
    if profit <= 0 then body
    else
      let k = fresh_cont "shared" in
      let args = List.map (fun v -> TVar v) params in
      let body' =
        sweep_timeit sweep_t_replace (fun () ->
            replace_occurrences after (TContApp (k, args)) body)
      in
      (* Lane 86 r32 (review r30 B4): no replacement means the trial
         cannot pay (a single replacement nets 1+R>0 under the
         stored-pattern count; zero nets the bare wrapper). Return the
         input physically intact so the trial's R5 early-out fires
         (delta 0, no recounts) instead of measuring a dead wrapper.
         Success paths (body' != body) wrap exactly as before. *)
      if body' == body then body
      else
        let shared = TLetCont (k, params, after, body') in
        (match after with
        | TLocated (loc, _) -> TLocated (loc, shared)
        | _ -> shared)

(* Shares performed by the most recent [sweep_shared_continuations] call
   (lane 42 R7: the artifact gate reruns the pipeline without the sweep
   when this is positive). Always written, even with statistics off. *)
let sweep_last_shared = ref 0

let sweep_note_shared n = sweep_last_shared := n

(* Default-off sweep kill switch for bisection (lane 42 R7): with
   [CABOL_DEBUG_NO_SWEEP=1], [sweep_shared_continuations] returns its
   input unchanged (and records 0 shares). Read per call like the
   other [CABOL_DEBUG_*] knobs; normal builds are unaffected. *)
let sweep_disabled_by_env () =
  Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_NO_SWEEP" = Some "1"

let sweep_suppressed_by_flag = ref false

let sweep_is_suppressed () = !sweep_suppressed_by_flag || sweep_disabled_by_env ()

(** Continuation-sharing sweep (lane 42 W4): share profitable
    repeated subterms of the lowered tree. Runs at the CPS optimizer
    entry ([Optimize.optimize_at_level]), once all threading,
    substitution, functions and chunks are complete. Groups come from
    [scan_subtrees] (alpha-insensitive hash-cons: exact or
    alpha-equivalent repeats group together). Largest first so an
    outer share absorbs inner copies into its single body. The table
    is rebuilt after every share, so occurrence counts are always
    current; each share strictly decreases CPS nodes, so the loop
    terminates.

    [depth_cap] bounds the resulting CPS nesting depth (sub-O3
    levels only: without the O3 float, top-hoisted shares add ~2
    UPLC text levels each, and pluc refuses terms nested past 1024
    — CU-059 sits at 956 under L41, so even a handful of shares
    breaks its -O 1 flat encoding). Each share adds exactly one
    nesting level, so at most [depth_cap - depth_before] shares run
    (zero when the base tree is already at the cap: the program
    keeps lane-41 bytes, which flat-encode). [None] shares fully
    (O3: the optimizer compresses depth far below the limit). *)
let sweep_shared_continuations ?(depth_cap : int option = None)
    ?(min_nodes : int option = None) body =
  let floor =
    match min_nodes with None -> min_share_nodes | Some n -> n
  in
  let shared_count = ref 0 in
  let scanned = ref 0 in
  let budget =
    match depth_cap with
    | None -> max_int
    | Some cap -> max 0 (cap - cps_max_depth body)
  in
  let remaining = ref budget in
  let rec loop body =
    (* Lane 42 R4 N1a: with no depth budget left no share can run, so
       skip all scan/group/trial work and keep the tree as is. *)
    if !remaining = 0 then body
    else begin
    let table = Hashtbl.create 1024 in
    ignore
      (sweep_timeit sweep_t_scan (fun () -> scan_subtrees table body));
    let by_size_desc =
      sweep_timeit sweep_t_groups (fun () ->
          let groups =
            Hashtbl.fold
              (fun _ g acc -> if g.count >= 2 then g :: acc else acc)
              table []
          in
          let with_size =
            List.filter_map
              (fun g ->
                let nodes = cps_node_count g.sample1 in
                if nodes < floor then None else Some (nodes, g))
              groups
          in
          List.sort (fun (a, _) (b, _) -> compare b a) with_size)
    in
    match by_size_desc with
    | [] -> body
    | _ -> (
        let rec try_groups = function
          | [] -> body
          | (nodes, g) :: rest -> (
              match g.sample2 with
              | None -> try_groups rest
              | Some s2 ->
                  if not (alpha_equal_terms g.sample1 s2) then
                    try_groups rest
                  else
                    let occ = g.count in
                    incr sweep_n_trials;
                    let body', delta =
                      sweep_timeit sweep_t_trial (fun () ->
                          let body' =
                            sweep_timeit sweep_t_share (fun () ->
                                share_after_at_top ~nodes body g.sample1 occ)
                          in
                          (* Lane 42 R5: a trial that changes nothing
                             returns the input tree physically intact
                             (early-outs return [body]; a walk with no
                             match rebuilds nothing), so its node count
                             — and hence its delta — is exactly 0 with
                             no recount. Only a changed tree is
                             recounted. Same delta, same decision. *)
                          if body' == body then (body', 0)
                          else
                            let before = cps_node_count body in
                            let after_n = cps_node_count body' in
                            (body', after_n - before))
                    in
                    if delta < 0 && !remaining > 0 then begin
                      decr remaining;
                      incr shared_count;
                      (if cont_stats_enabled () then
                         Printf.eprintf
                           "cont-stats sweep occ=%d nodes=%d line=%d \
                            delta=%d\n\
                            %!"
                           occ nodes
                           (cont_stats_line g.sample1)
                           delta);
                      loop body'
                    end else try_groups rest)
        in
        incr scanned;
         try_groups by_size_desc)
    end
  in
  if sweep_is_suppressed () then (sweep_note_shared 0; body)
  else begin
  sweep_timers_reset ();
  let depth_before = if cont_stats_enabled () then cps_max_depth body else 0 in
  let result = sweep_timeit sweep_t_total (fun () -> loop body) in
  sweep_note_shared !shared_count;
  (if cont_stats_enabled () then (
     Printf.eprintf "cont-stats sweep scans=%d shared=%d depth_before=%d depth_after=%d\n%!"
       !scanned !shared_count depth_before (cps_max_depth result);
     Printf.eprintf
       "cont-stats sweep-time scan=%.3f groups=%.3f trials=%d trial=%.3f \
        share=%.3f replace=%.3f total=%.3f\n\
        %!"
       !sweep_t_scan !sweep_t_groups !sweep_n_trials !sweep_t_trial
       !sweep_t_share !sweep_t_replace !sweep_t_total));
  result
  end
