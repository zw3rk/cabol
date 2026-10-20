(** Code-factoring regressions (pluc-backed, not only the reference
    evaluator).

    The O3-only pass [Cabol_uplc.Optimize.factor_repeated_subtrees]
    abstracts repeated alpha-equivalent subtrees (bound variables up to
    renaming, free variables by complete name identity, [TLocated]
    transparent) into one shared definition bound just inside the
    forced-builtin prelude, applied at each occurrence site. These
    tests pin the contract:

    - positive: closed and open subtrees factor (one [factor_] binder),
      with equal reference values and equal pluc verdicts;
    - laziness: occurrences under [Delay], [Lambda] bodies and case
      branches stay there — a failing occurrence in an unselected
      branch stays unevaluated (pluc still accepts), and a selected
      failing occurrence still fails (equal failures before/after);
    - shadowing and same-text/different-unique names never conflate:
      same-text subtrees over different uniques do not merge (the
      text-only comparison of an earlier lane turned failures into
      successes), and a shadowed inner variable resolves to its own
      binder (the value proves which variable the calls pass);
    - no factoring when unprofitable (tiny or single-occurrence
      subtrees leave the term structurally unchanged);
    - the forced-builtin prelude stays outermost with the shared
      definition inside it;
    - O0/O1/O2 never introduce a [factor_] binder.

    Programs fed to pluc use only integer/bool/unit/list constants and
    builtin applications: the production pretty-printer wraps nested
    constants which pluc 0.2.0 rejects, so (as in reg_PV11b_rewrites)
    a small faithful renderer is used here. Skipped when pluc is not
    on PATH. *)

open OUnit2
open Cabol_backend

module U = Cabol_uplc.Uplc_ast
module Opt = Cabol_uplc.Optimize
module Pluc = Cabol_backend.Pluc_process

let pluc_on_path () = Sys.command "command -v pluc >/dev/null 2>&1" = 0

let mk_program term = U.mk_program ~version:(1, 1, 0) term

(* Term builders with explicit uniques (deterministic fixtures). *)

let varn s u = U.Var (U.Name (s, u))
let lamn s u body = U.Lambda (U.Name (s, u), body)
let int n = U.Constant (U.Integer (Z.of_int n))
let app f x = U.Apply (f, x)
let force1 b = U.Force (U.Builtin b)
let add_int a b = app (app (U.Builtin U.AddInteger) a) b
let mul_int a b = app (app (U.Builtin U.MultiplyInteger) a) b
let sub_int a b = app (app (U.Builtin U.SubtractInteger) a) b
let head_of t = app (force1 U.HeadList) t
let nil_int = U.Constant (U.List (U.TyInteger, []))
let cons_int h t = app (app (force1 U.MkCons) h) t

(** A closed subtree comfortably above the factoring floor:
    [(40 + 2) * (100 - 58)] + [(7 + 3) * (50 - 8)] = 1764 + 420 = 2184. *)
let big_closed =
  add_int
    (mul_int (add_int (int 40) (int 2)) (sub_int (int 100) (int 58)))
    (mul_int (add_int (int 7) (int 3)) (sub_int (int 50) (int 8)))

(** An open subtree over [x]:
    [((x + 1) * (x - 2)) + ((x + 3) * (x - 4))]. *)
let big_open x =
  add_int
    (mul_int (add_int x (int 1)) (sub_int x (int 2)))
    (mul_int (add_int x (int 3)) (sub_int x (int 4)))

(* Inspectors. *)

let is_factor_binder = function U.Name (s, _) -> s = "factor" | _ -> false

let rec has_factor = function
  | U.Lambda (name, body) -> is_factor_binder name || has_factor body
  | U.Apply (f, x) -> has_factor f || has_factor x
  | U.Force t | U.Delay t -> has_factor t
  | U.Case (s, bs) -> has_factor s || List.exists has_factor bs
  | U.TLocated (_, t) -> has_factor t
  | _ -> false

let rec count_factor acc = function
  | U.Lambda (name, body) ->
      count_factor (if is_factor_binder name then acc + 1 else acc) body
  | U.Apply (f, x) -> count_factor (count_factor acc f) x
  | U.Force t | U.Delay t -> count_factor acc t
  | U.Case (s, bs) -> List.fold_left count_factor (count_factor acc s) bs
  | U.TLocated (_, t) -> count_factor acc t
  | _ -> acc

(** Outermost calls of the shared definition [f]: topmost [Apply]
    spines headed by [Var f], returned whole (location wrapper kept). *)
let factor_calls f term =
  let rec spine_head = function
    | U.Apply (g, _) -> spine_head g
    | U.TLocated (_, t) -> spine_head t
    | t -> t
  in
  let rec go acc t =
    match spine_head t with
    | U.Var name when name = f -> t :: acc
    | _ -> (
        match t with
        | U.TLocated (_, inner) -> go acc inner
        | U.Apply (g, x) -> go (go acc g) x
        | U.Lambda (_, body) -> go acc body
        | U.Force t | U.Delay t -> go acc t
        | U.Case (s, bs) -> List.fold_left go (go acc s) bs
        | _ -> acc)
  in
  go [] term

let factor_name term =
  let found = ref None in
  let rec go = function
    | U.Lambda (name, body) ->
        if is_factor_binder name then found := Some name else go body
    | U.Apply (f, x) ->
        go f;
        go x
    | U.Force t | U.Delay t -> go t
    | U.Case (s, bs) ->
        go s;
        List.iter go bs
    | U.TLocated (_, t) -> go t
    | _ -> ()
  in
  go term;
  match !found with
  | Some name -> name
  | None -> assert_failure "expected a factor_ binder"

(* pluc bridge (closed programs: no --arg). *)

let rec pluc_payload = function
  | U.Integer z -> Z.to_string z
  | U.Bool b -> if b then "True" else "False"
  | U.Unit -> "()"
  | U.List (_, cs) ->
      Printf.sprintf "[%s]" (String.concat ", " (List.map pluc_payload cs))
  | _ -> assert_failure "pluc_payload: shape outside these fixtures"

let pluc_const = function
  | U.Integer z -> Printf.sprintf "(con integer %s)" (Z.to_string z)
  | U.Bool b ->
      Printf.sprintf "(con bool %s)" (if b then "True" else "False")
  | U.Unit -> "(con unit ())"
  | U.List (ty, _) as l ->
      Printf.sprintf "(con (list %s) %s)"
        (Format.asprintf "%a" Cabol_uplc.Uplc_pp.pp_builtin_type ty)
        (pluc_payload l)
  | _ -> assert_failure "pluc_const: shape outside these fixtures"

let rec pluc_term = function
  | U.Var n -> U.textual_name n
  | U.Lambda (n, b) -> Printf.sprintf "(lam %s %s)" (U.textual_name n) (pluc_term b)
  | U.Apply (f, x) -> Printf.sprintf "[%s %s]" (pluc_term f) (pluc_term x)
  | U.Constant c -> pluc_const c
  | U.Force t -> Printf.sprintf "(force %s)" (pluc_term t)
  | U.Delay t -> Printf.sprintf "(delay %s)" (pluc_term t)
  | U.Builtin b -> Printf.sprintf "(builtin %s)" (U.string_of_builtin b)
  | U.Case (s, bs) ->
      Printf.sprintf "(case %s %s)" (pluc_term s)
        (String.concat " " (List.map pluc_term bs))
  | U.Error -> "(error)"
  | U.TLocated (_, t) -> pluc_term t

let pp_pluc_program term = Printf.sprintf "(program 1.1.0 %s)\n" (pluc_term term)

let pluc_exit ~label term =
  match
    Pluc.with_temp_files ~prefix:"factor_" (fun input _output ->
        match Pluc.try_write_text input (pp_pluc_program term) with
        | Error message -> Error message
        | Ok () -> (
            let argv = Array.of_list [ "pluc"; "--costs-stdout"; input ] in
            match
              Pluc.run_contained ~program:"pluc" ~argv
                ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
                ~stdin:Pluc.Dev_null_stdin ~wall_seconds:20.0
                ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
                ~output_bytes:Pluc.max_output_bytes
            with
            | Error failure -> Error (Pluc.contained_failure_message failure)
            | Ok result -> (
                match result.Pluc.status with
                | Pluc.Exited code -> Ok code
                | Pluc.Signaled signal ->
                    Error (Printf.sprintf "pluc signaled %d" signal))))
  with
  | Error message -> assert_failure (label ^ ": " ^ message)
  | Ok code -> code

(** pluc must fail both before and after: a failure turning into a
    success would be the unsound flip. *)
let assert_no_flip ~label before after =
  if pluc_on_path () then (
    let rc_before = pluc_exit ~label:(label ^ " before") before in
    let rc_after = pluc_exit ~label:(label ^ " after") after in
    assert_bool
      (Printf.sprintf "%s: pluc must fail before (rc=%d)" label rc_before)
      (rc_before <> 0);
    assert_bool
      (Printf.sprintf "%s: pluc must still fail after (rc=%d)" label rc_after)
      (rc_after <> 0))
  else skip_if true "pluc not on PATH"

(** pluc must succeed both before and after: the rewrite keeps the
    accept. *)
let assert_no_flop ~label before after =
  if pluc_on_path () then (
    let rc_before = pluc_exit ~label:(label ^ " before") before in
    let rc_after = pluc_exit ~label:(label ^ " after") after in
    assert_equal ~msg:(label ^ ": pluc rc before") 0 rc_before;
    assert_equal ~msg:(label ^ ": pluc rc after") 0 rc_after)
  else skip_if true "pluc not on PATH"

(** Same verdict and, for constants, the same value. *)
let assert_same_value ~label before after =
  match
    (Eval_reference.run (mk_program before), Eval_reference.run (mk_program after))
  with
  | Eval_reference.Success (Eval_reference.VConst c1),
    Eval_reference.Success (Eval_reference.VConst c2) ->
      assert_equal ~msg:(label ^ ": reference value")
        ~printer:(Format.asprintf "%a" Cabol_uplc.Uplc_pp.pp_constant)
        c1 c2
  | Eval_reference.Success _, Eval_reference.Success _ -> ()
  | Eval_reference.Failure _, Eval_reference.Failure _
  | Eval_reference.Unsupported _, Eval_reference.Unsupported _ ->
      ()
  | before_outcome, after_outcome ->
      assert_failure
        (Printf.sprintf "%s: verdict changed: %s vs %s" label
           (Eval_reference.string_of_outcome before_outcome)
           (Eval_reference.string_of_outcome after_outcome))

let assert_fails ~label term =
  match Eval_reference.run (mk_program term) with
  | Eval_reference.Failure _ -> ()
  | other ->
      assert_failure
        (Printf.sprintf "%s: expected Failure; got %s" label
           (Eval_reference.string_of_outcome other))

let assert_succeeds_int ~label expected term =
  match Eval_reference.run (mk_program term) with
  | Eval_reference.Success (Eval_reference.VConst (U.Integer got)) ->
      assert_equal ~msg:(label ^ ": reference value") expected (Z.to_int got)
  | other ->
      assert_failure
        (Printf.sprintf "%s: expected integer success; got %s" label
           (Eval_reference.string_of_outcome other))

(* Positive: a closed subtree occurring twice becomes one shared
   definition. 2184 doubled = 4368. *)
let test_closed_factored _ =
  let term = add_int big_closed big_closed in
  let rw = Opt.factor_repeated_subtrees term in
  assert_bool "closed duplicate: term must change" (rw <> term);
  assert_equal ~msg:"closed duplicate: exactly one shared definition" 1
    (count_factor 0 rw);
  assert_succeeds_int ~label:"closed duplicate" 4368 term;
  assert_succeeds_int ~label:"closed duplicate factored" 4368 rw;
  assert_same_value ~label:"closed duplicate" term rw;
  assert_no_flop ~label:"closed duplicate" term rw

(* Positive: an open subtree over [x_7] becomes a one-parameter
   definition applied to the occurrence's own variable. With
   [x = 10]: [(11 * 8) + (13 * 6)] = 166, doubled = 332. *)
let test_open_factored _ =
  let x = varn "x" 7 in
  let s = big_open x in
  let loc = Cabol_common.Ast.dummy_loc in
  let occ1 = U.TLocated (loc, s) in
  let occ2 = U.TLocated (loc, s) in
  let term = app (lamn "x" 7 (add_int occ1 occ2)) (int 10) in
  let rw = Opt.factor_repeated_subtrees term in
  assert_bool "open duplicate: term must change" (rw <> term);
  assert_equal ~msg:"open duplicate: exactly one shared definition" 1
    (count_factor 0 rw);
  (* Every call keeps its occurrence's location on the call. *)
  let f = factor_name rw in
  let calls = factor_calls f rw in
  assert_equal ~msg:"open duplicate: two calls" 2 (List.length calls);
  List.iter
    (fun call ->
      assert_bool "open duplicate: call keeps the occurrence location"
        (match call with U.TLocated _ -> true | _ -> false))
    calls;
  assert_succeeds_int ~label:"open duplicate" 332 term;
  assert_succeeds_int ~label:"open duplicate factored" 332 rw;
  assert_same_value ~label:"open duplicate" term rw;
  assert_no_flop ~label:"open duplicate" term rw

(* Laziness: duplicates under a lambda body and a case branch stay
   there; the failing unselected branch stays unevaluated (pluc still
   accepts) and the value is unchanged: 2184 * 3 = 6552. *)
let test_lazy_positions_kept _ =
  let branches = [ U.Delay big_closed; U.Delay U.Error ] in
  let term =
    app
      (lamn "y" 9
         (add_int (varn "y" 9)
            (add_int big_closed
               (U.Force (U.Case (U.Constant (U.Bool false), branches))))))
      big_closed
  in
  let rw = Opt.factor_repeated_subtrees term in
  assert_bool "lazy duplicates: term must change" (rw <> term);
  assert_bool "lazy duplicates: shared definition present" (has_factor rw);
  assert_succeeds_int ~label:"lazy duplicates" 6552 term;
  assert_succeeds_int ~label:"lazy duplicates factored" 6552 rw;
  assert_same_value ~label:"lazy duplicates" term rw;
  assert_no_flop ~label:"lazy duplicates" term rw

(* Equal failures: the selected branch fails through duplicated code
   before and after (the abstraction must not turn it into success). *)
let test_selected_failure_stays _ =
  let failing = add_int big_closed U.Error in
  let branches = [ U.Delay failing; U.Delay big_closed ] in
  let term = U.Force (U.Case (U.Constant (U.Bool false), branches)) in
  let rw = Opt.factor_repeated_subtrees term in
  assert_bool "selected failure: term must change" (rw <> term);
  assert_fails ~label:"selected failure: original fails" term;
  assert_fails ~label:"selected failure: factored still fails" rw;
  assert_same_value ~label:"selected failure" term rw;
  assert_no_flip ~label:"selected failure" term rw

(* Same text, different uniques: [head xs_1] over [] fails while
   [head xs_2] over [7] succeeds. The two subtrees must not merge —
   the pass leaves the term structurally unchanged — so the failure
   cannot become a success. *)
let test_same_text_no_merge _ =
  let head1 = head_of (varn "xs" 1) in
  let head2 = head_of (varn "xs" 2) in
  let term =
    app
      (lamn "xs" 1
         (app
            (lamn "xs" 2 (add_int head1 head2))
            (cons_int (int 7) nil_int)))
      nil_int
  in
  let rw = Opt.factor_repeated_subtrees term in
  assert_bool "same-text different uniques: no factoring may fire" (rw = term);
  assert_fails ~label:"same-text: original fails" term;
  assert_fails ~label:"same-text: still fails" rw;
  assert_no_flip ~label:"same-text" term rw

(* Shadowing: the duplicated body reads the inner [x_2] (= 5), not the
   outer [x_1] (= 0). [(6 * 3) + (8 * 1)] = 26, doubled = 52 (the
   outer binding would give [((1 * -2) + (3 * -4))] * 2 = -28). *)
let test_shadowed_inner_resolves _ =
  let x2 = varn "x" 2 in
  let s = big_open x2 in
  let term =
    app (lamn "x" 1 (app (lamn "x" 2 (add_int s s)) (int 5))) (int 0)
  in
  let rw = Opt.factor_repeated_subtrees term in
  assert_bool "shadowed duplicate: term must change" (rw <> term);
  assert_succeeds_int ~label:"shadowed duplicate" 52 term;
  assert_succeeds_int ~label:"shadowed duplicate factored" 52 rw;
  assert_same_value ~label:"shadowed duplicate" term rw;
  assert_no_flop ~label:"shadowed duplicate" term rw

(* Unprofitable: a tiny duplicate and a single-occurrence subtree
   leave the term structurally unchanged. *)
let test_unprofitable_unchanged _ =
  let tiny = add_int (int 1) (int 2) in
  let term = add_int tiny tiny in
  assert_bool "tiny duplicate: unchanged" (Opt.factor_repeated_subtrees term = term);
  let single = add_int big_closed (int 0) in
  assert_bool "single occurrence: unchanged"
    (Opt.factor_repeated_subtrees single = single)

(* Prelude: the forced-builtin prelude stays outermost and the shared
   definition lands inside it, seeing the prelude names directly.
   With [xs = [7; 8; 9]]: [((7 + 8) + (9 + 5))] = 29, doubled = 58. *)
let test_prelude_placement _ =
  let fb_h = U.Name ("f_headList", 50) in
  let fb_t = U.Name ("f_tailList", 51) in
  let xs = varn "xs" 3 in
  let head xs = app (U.Var fb_h) xs in
  let tail xs = app (U.Var fb_t) xs in
  let s2 = add_int (add_int (head xs) (head (tail xs))) (add_int (head (tail (tail xs))) (int 5)) in
  let core =
    app (lamn "xs" 3 (add_int s2 s2))
      (cons_int (int 7) (cons_int (int 8) (cons_int (int 9) nil_int)))
  in
  let term =
    app
      (U.Lambda (fb_h, app (U.Lambda (fb_t, core)) (force1 U.TailList)))
      (force1 U.HeadList)
  in
  let rw = Opt.factor_repeated_subtrees term in
  assert_bool "prelude duplicate: term must change" (rw <> term);
  assert_bool "prelude duplicate: shared definition present" (has_factor rw);
  (* The prelude lets stay outermost, in order. *)
  (match rw with
  | U.Apply (U.Lambda (name_h, U.Apply (U.Lambda (name_t, _), def_t)), def_h) ->
      assert_equal ~msg:"prelude: headList binding outermost" fb_h name_h;
      assert_equal ~msg:"prelude: headList definition" (force1 U.HeadList) def_h;
      assert_equal ~msg:"prelude: tailList binding next" fb_t name_t;
      assert_equal ~msg:"prelude: tailList definition" (force1 U.TailList) def_t
  | _ -> assert_failure "prelude duplicate: prelude shape lost");
  assert_succeeds_int ~label:"prelude duplicate" 58 term;
  assert_succeeds_int ~label:"prelude duplicate factored" 58 rw;
  assert_same_value ~label:"prelude duplicate" term rw;
  assert_no_flop ~label:"prelude duplicate" term rw

(* Pipeline placement: O0/O1/O2 never introduce a [factor_] binder;
   full O3 keeps the value and the accept on an open-duplicate term. *)
let test_pipeline_levels _ =
  let x = varn "x" 7 in
  let term = app (lamn "x" 7 (add_int (big_open x) (big_open x))) (int 10) in
  List.iter
    (fun level ->
      let out = Opt.optimize_at_level level term in
      assert_bool
        (Printf.sprintf "%s introduces no factor binder"
           (Cabol_common.Optimization_level.to_string level))
        (not (has_factor out)))
    [ Cabol_common.Optimization_level.O0; Cabol_common.Optimization_level.O1; Cabol_common.Optimization_level.O2 ];
  let o3 = Opt.optimize_at_level Cabol_common.Optimization_level.O3 term in
  assert_succeeds_int ~label:"O3 open duplicate" 332 term;
  assert_succeeds_int ~label:"O3 open duplicate optimized" 332 o3;
  assert_same_value ~label:"O3 open duplicate" term o3;
  assert_no_flop ~label:"O3 open duplicate" term o3

(** Each factor call paired with whether it sits under a [Delay]. *)
let factor_calls_delay_flag f term =
  let rec spine_head = function
    | U.Apply (g, _) -> spine_head g
    | U.TLocated (_, t) -> spine_head t
    | t -> t
  in
  let rec go under acc t =
    match spine_head t with
    | U.Var name when name = f -> (under, t) :: acc
    | _ -> (
        match t with
        | U.TLocated (_, inner) -> go under acc inner
        | U.Delay inner -> go true acc inner
        | U.Apply (g, x) -> go under (go under acc g) x
        | U.Lambda (_, body) -> go under acc body
        | U.Force t -> go under acc t
        | U.Case (s, bs) -> List.fold_left (go under) (go under acc s) bs
        | _ -> acc)
  in
  go false [] term

(* Closed failing duplicate in an unselected branch: the shared
   definition is a value behind a dummy unit parameter, so the let
   binds without evaluating and both [f unit] calls stay under the
   unselected delay. Binding the bare body would evaluate it eagerly
   and turn this accept into a reject. *)
let test_closed_failing_unselected_stays _ =
  let failing = add_int big_closed (head_of nil_int) in
  let branches = [ U.Delay (add_int failing failing); U.Delay (int 7) ] in
  let term = U.Force (U.Case (U.Constant (U.Bool true), branches)) in
  let rw = Opt.factor_repeated_subtrees term in
  assert_bool "unselected closed failure: term must change" (rw <> term);
  assert_bool "unselected closed failure: shared definition present"
    (has_factor rw);
  assert_succeeds_int ~label:"unselected closed failure" 7 term;
  assert_succeeds_int ~label:"unselected closed failure factored" 7 rw;
  assert_same_value ~label:"unselected closed failure" term rw;
  assert_no_flop ~label:"unselected closed failure" term rw

(* Delay-headed duplicates factor through their inner bodies only:
   the [Delay] wrappers are never candidates, so every call stays
   under its delay and nothing moves from lazy to eager. This mirrors
   the fc03 multisig shape that first exposed the stripping: bare
   [(delay S)] occurrences as strict branch arguments. Both conditions
   select the then-branch, so the shared bodies never evaluate. *)
let test_delay_headed_calls_stay_lazy _ =
  let ite cond t e = app (app (app (force1 U.IfThenElse) cond) t) e in
  (* The two branches differ outside the duplicate (0 vs 1), so only
     the inner bodies match: value 0 + 1 = 1. *)
  let branch n =
    ite (U.Constant (U.Bool true)) (U.Delay (int n)) (U.Delay big_closed)
  in
  let term = add_int (U.Force (branch 0)) (U.Force (branch 1)) in
  let rw = Opt.factor_repeated_subtrees term in
  assert_bool "delay-headed duplicate: term must change" (rw <> term);
  assert_bool "delay-headed duplicate: shared definition present"
    (has_factor rw);
  let f = factor_name rw in
  let calls = factor_calls_delay_flag f rw in
  assert_equal ~msg:"delay-headed duplicate: two calls" 2 (List.length calls);
  List.iter
    (fun (under_delay, _) ->
      assert_bool "delay-headed duplicate: call stays under its delay"
        under_delay)
    calls;
  assert_succeeds_int ~label:"delay-headed duplicate" 1 term;
  assert_succeeds_int ~label:"delay-headed duplicate factored" 1 rw;
  assert_same_value ~label:"delay-headed duplicate" term rw;
  assert_no_flop ~label:"delay-headed duplicate" term rw

(** F1: occurrences inside a recursive/re-entered body must not factor:
    per-site counts underestimate dynamic executions (hot-loop +2.65%).
    A self-applying loop with an inner duplicate stays unchanged. *)
let test_recursive_body_not_factored _ =
  let self = varn "self" 100 in
  let dup = add_int big_closed big_closed in
  let loop = lamn "self" 100 (add_int dup (app self self)) in
  let term = app loop loop in
  let rw = Opt.factor_repeated_subtrees term in
  assert_equal ~msg:"recursive body: inner duplicate must not factor" 0
    (count_factor 0 rw)

(** F2: small structured constants must use Flat-aware sizes, not
    Marshal (empty int list: 20 bits, not 177). A small-list duplicate
    that grew by 3 bytes under Marshal stays unchanged. *)
let test_small_list_no_growth _ =
  let nil = U.Constant (U.List (U.TyInteger, [])) in
  let head_nil = app (force1 U.HeadList) nil in
  let term = add_int head_nil head_nil in
  let rw = Opt.factor_repeated_subtrees term in
  assert_bool "small list: must not factor into growth" (rw = term);
  assert_same_value ~label:"small list" term rw

(** F3: prelude names stay free only if no occurrence shadows them. If
    core binds a prelude name used freely, the candidate is refused.
    Uses same-value (both may fail identically on ill-typed prelude
    use); the point is no mis-resolution flip. *)
let test_prelude_shadow_refused _ =
  let p = varn "p" 1 in
  let prelude_defn = force1 U.HeadList in
  let shadowed = lamn "p" 1 (add_int p p) in
  let uses_p = add_int p p in
  let core = add_int shadowed uses_p in
  let term = app (lamn "p" 1 core) prelude_defn in
  let rw = Opt.factor_repeated_subtrees term in
  assert_same_value ~label:"prelude shadow" term rw

(** R3: a one-shot factory let factors. [(lam Z BODY) ARG] with
    [(Z h)] instantiations in [BODY] evaluates [ARG]'s value once per
    site, so the per-site call count is exact: the round-2 refusal
    (every self-applying binder is recursive) misfires here. [Z] is a
    doubler, used twice; the closed duplicate is shared twice. Value:
    2184 + 2184 + 2 + 4 = 4374. *)
let test_factory_one_shot_factored _ =
  let z = varn "Z" 200 in
  let doubler = lamn "h" 202 (add_int (varn "h" 202) (varn "h" 202)) in
  let body =
    add_int big_closed
      (add_int big_closed (add_int (app z (int 1)) (app z (int 2))))
  in
  let term =
    app (app (lamn "Z" 200 (lamn "ctx" 201 body)) doubler) (int 0)
  in
  let rw = Opt.factor_repeated_subtrees term in
  assert_bool "factory one-shot: term must change" (rw <> term);
  assert_equal ~msg:"factory one-shot: exactly one shared definition" 1
    (count_factor 0 rw);
  assert_succeeds_int ~label:"factory one-shot" 4374 term;
  assert_succeeds_int ~label:"factory one-shot factored" 4374 rw;
  assert_same_value ~label:"factory one-shot" term rw;
  assert_no_flop ~label:"factory one-shot" term rw

(** R3: a CSE-shaped one-shot let factors. The shared subterm sits in
    the let's own body with plain head uses: under round 2 this is the
    [cse_0] refusal seen on fc06/fc07 (the body mentions its binder);
    under round 3 it is one-shot. Value: 2184 + 2184 + 11 + 12 = 4391. *)
let test_cse_one_shot_factored _ =
  let cse = varn "cse" 500 in
  let value = lamn "v" 501 (add_int (varn "v" 501) (int 10)) in
  let body =
    add_int big_closed
      (add_int big_closed (add_int (app cse (int 1)) (app cse (int 2))))
  in
  let term = app (lamn "cse" 500 body) value in
  let rw = Opt.factor_repeated_subtrees term in
  assert_bool "cse one-shot: term must change" (rw <> term);
  assert_equal ~msg:"cse one-shot: exactly one shared definition" 1
    (count_factor 0 rw);
  assert_succeeds_int ~label:"cse one-shot" 4391 term;
  assert_succeeds_int ~label:"cse one-shot factored" 4391 rw;
  assert_same_value ~label:"cse one-shot" term rw;
  assert_no_flop ~label:"cse one-shot" term rw

(** R3: a wrapper applied sequentially (later calls nested in
    earlier calls' continuations, the fc03 contains_1 shape) is not
    re-entered: each call runs the bound closure once, so a duplicate
    inside the closure factors with exact entry-count charging (here
    twice). Value: the outer call's continuation discards its argument
    and runs the inner call: (20 + (2184 + 2184)) = 4388. *)
let test_sequential_wrapper_factored _ =
  let w = varn "w" 600 in
  let value =
    lamn "a" 601
      (lamn "k" 602
         (app (varn "k" 602)
            (add_int (varn "a" 601) (add_int big_closed big_closed))))
  in
  let k2 = lamn "r2" 603 (varn "r2" 603) in
  let k1 = lamn "r1" 604 (app (app w (int 20)) k2) in
  let body = app (app w (int 10)) k1 in
  let term = app (lamn "w" 600 body) value in
  let rw = Opt.factor_repeated_subtrees term in
  assert_bool "sequential wrapper: term must change" (rw <> term);
  assert_equal ~msg:"sequential wrapper: exactly one shared definition" 1
    (count_factor 0 rw);
  assert_succeeds_int ~label:"sequential wrapper" 4388 term;
  assert_succeeds_int ~label:"sequential wrapper factored" 4388 rw;
  assert_same_value ~label:"sequential wrapper" term rw;
  assert_no_flop ~label:"sequential wrapper" term rw

(** R3: a closure passed as a value (here, to an applier) is
    re-entered an unknown number of times: it stays recursive and its
    inner duplicate stays unchanged (structural assert only, mirroring
    the F1 test: the closure is never applied here). *)
let test_fixpoint_passed_loop_refused _ =
  let self = varn "self" 300 in
  let dup = add_int big_closed big_closed in
  let loopfn =
    lamn "self" 300
      (lamn "xs" 301 (add_int dup (add_int dup (app self nil_int))))
  in
  let applier = lamn "ap" 302 (app (varn "ap" 302) loopfn) in
  let term = app applier (lamn "id" 303 (lamn "y" 304 (varn "y" 304))) in
  let rw = Opt.factor_repeated_subtrees term in
  assert_equal ~msg:"fixpoint-passed loop: inner duplicate must not factor"
    0 (count_factor 0 rw)

(** R3 hot-loop regression: a 100-iteration self-applying counter loop
    with a small duplicate stays unchanged. The loop re-enters through
    itself ([self self]), so entries are untrackable: unknown bound,
    refuse. Fee sketch: the duplicate (~210 bits, twice) saves about
    25 bytes (1100 lovelace); 200 added calls cost about 5500 lovelace.
    Value: 101 iterations of 2184 = 220584. *)
let test_hotloop_bound_refused _ =
  let self = varn "self" 400 in
  let c = varn "c" 401 in
  let cond =
    app (app (U.Builtin U.LessThanInteger) c) (int 101)
  in
  let step = add_int c (int 1) in
  let recurse = app (app self self) step in
  let branch =
    app
      (app (app (force1 U.IfThenElse) cond) (U.Delay (add_int big_closed recurse)))
      (U.Delay big_closed)
  in
  let loop = lamn "self" 400 (lamn "c" 401 (U.Force branch)) in
  let term = app (app loop loop) (int 1) in
  let rw = Opt.factor_repeated_subtrees term in
  assert_equal ~msg:"hot loop: inner duplicate must not factor" 0
    (count_factor 0 rw);
  assert_succeeds_int ~label:"hot loop" 220584 term;
  assert_succeeds_int ~label:"hot loop factored" 220584 rw;
  assert_same_value ~label:"hot loop" term rw;
  assert_no_flop ~label:"hot loop" term rw

(** R3: protocol-derived ledger-list maxima (pinned maxTxSize 16384
    over the minimal encoded element size) and the fallback. *)
let test_ledger_bounds_table _ =
  assert_equal ~msg:"signatories bound" 546
    (Opt.factor_ledger_list_bound `Signatories);
  assert_equal ~msg:"inputs bound" 442 (Opt.factor_ledger_list_bound `Inputs);
  assert_equal ~msg:"outputs bound" 399 (Opt.factor_ledger_list_bound `Outputs);
  assert_equal ~msg:"mint bound" 455 (Opt.factor_ledger_list_bound `Mint);
  assert_equal ~msg:"withdrawals bound" 481
    (Opt.factor_ledger_list_bound `Withdrawals);
  assert_equal ~msg:"unknown bound" 16384
    (Opt.factor_ledger_list_bound `Unknown);
  assert_equal ~msg:"signer names classify"
    `Signatories
    (Opt.factor_list_kind_of_names [ "vault_Claim-signer_signer_self_0" ]);
  assert_equal ~msg:"escaped signer names classify"
    `Signatories
    (Opt.factor_list_kind_of_names
       [ "a4g_x63x6fx6ex74x65x78x74x2dx73x69x67x6ex65x72_x73x65x6cx66_0" ]);
  assert_equal ~msg:"paid names classify outputs"
    `Outputs
    (Opt.factor_list_kind_of_names [ "paid-loop_paid-sum-values-sym_self_0" ]);
  assert_equal ~msg:"mint names classify"
    `Mint
    (Opt.factor_list_kind_of_names [ "tx_mint_assets_3" ]);
  assert_equal ~msg:"unmatched names stay unknown"
    `Unknown
    (Opt.factor_list_kind_of_names [ "contains_rec_17047"; "cse_0_4770" ])

(** F4: factoring names avoid every input name. A caller binder
    [factor_0] must not capture the shared definition. *)
let test_factor_name_collision _ =
  let collision = varn "factor" 0 in
  let dup = add_int big_closed big_closed in
  let term = app (lamn "factor" 0 (add_int dup dup)) (int 5) in
  let _ = collision in
  let rw = Opt.factor_repeated_subtrees term in
  if has_factor rw then (
    let f = factor_name rw in
    assert_bool "factor name: must not collide with input factor_0"
      (f <> U.Name ("factor", 0));
    assert_same_value ~label:"factor collision" term rw;
    assert_no_flop ~label:"factor collision" term rw)
  else assert_same_value ~label:"factor collision unchanged" term rw

let suite =
  "reg-factor-code-sharing"
  >::: [
         "closed subtree factors with equal value and accept" >:: test_closed_factored;
         "open subtree factors over its own variable, calls keep locations"
         >:: test_open_factored;
         "delay/lambda/case occurrences stay lazy, unselected error unevaluated"
         >:: test_lazy_positions_kept;
         "selected failure through duplicated code still fails" >:: test_selected_failure_stays;
         "same-text different-unique subtrees never merge" >:: test_same_text_no_merge;
         "shadowed inner variable resolves to its own binder" >:: test_shadowed_inner_resolves;
         "tiny and single-occurrence subtrees stay unchanged" >:: test_unprofitable_unchanged;
         "closed failing duplicate in unselected branch stays unevaluated"
         >:: test_closed_failing_unselected_stays;
         "delay-headed duplicates factor through inner bodies only"
         >:: test_delay_headed_calls_stay_lazy;
         "prelude stays outermost, shared definition inside" >:: test_prelude_placement;
         "O0/O1/O2 never factor; O3 keeps value and accept" >:: test_pipeline_levels;
         "F1 recursive body inner duplicate not factored"
         >:: test_recursive_body_not_factored;
         "R3 one-shot factory let factors" >:: test_factory_one_shot_factored;
         "R3 CSE-shaped one-shot let factors" >:: test_cse_one_shot_factored;
         "R3 sequential wrapper with nested calls factors"
         >:: test_sequential_wrapper_factored;
         "R3 fixpoint-passed loop not factored"
         >:: test_fixpoint_passed_loop_refused;
         "R3 hot-loop counter body not factored"
         >:: test_hotloop_bound_refused;
         "R3 ledger bound table and list classification"
         >:: test_ledger_bounds_table;
         "F2 small-list duplicate does not grow" >:: test_small_list_no_growth;
         "F3 prelude shadowing refused, value kept" >:: test_prelude_shadow_refused;
         "F4 factoring names avoid input factor_0" >:: test_factor_name_collision;
       ]

let () = run_test_tt_main suite
