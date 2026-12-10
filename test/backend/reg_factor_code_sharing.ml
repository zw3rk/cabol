(** Code-factoring regressions (pluc-backed, not only the reference
    evaluator).

    The O3-only pass [Cabol_uplc.Optimize.factor_repeated_subtrees]
    abstracts repeated alpha-equivalent subtrees (bound variables up to
    renaming, free variables up to consistent renaming, [TLocated]
    transparent) into one shared definition bound just inside the
    forced-builtin prelude, applied at each occurrence site with the
    occurrence's own variables. These tests pin the contract:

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

let hex_of_bytes_for_pluc b =
  let buf = Buffer.create (2 * Bytes.length b) in
  Bytes.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    b;
  Buffer.contents buf

let pluc_const = function
  | U.Integer z -> Printf.sprintf "(con integer %s)" (Z.to_string z)
  | U.Bool b ->
      Printf.sprintf "(con bool %s)" (if b then "True" else "False")
  | U.Unit -> "(con unit ())"
  | U.ByteString b ->
      Printf.sprintf "(con bytestring #%s)" (hex_of_bytes_for_pluc b)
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
  | U.Constr (tag, []) -> Printf.sprintf "(constr %d)" tag
  | U.Constr (tag, fields) ->
      Printf.sprintf "(constr %d %s)" tag
        (String.concat " " (List.map pluc_term fields))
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

(** R4: a wrapper applied sequentially (later calls nested in
    earlier calls' continuations, the fc03 contains_1 shape). Round 3
    factored the closure body (linear-continuation exemption: each
    call runs once). Under the round-4 typical-transaction policy the
    exemption is gone (user decision 2026-10-24, F1b): the outer
    continuation [k1] is passed as an argument, so it escapes and
    counts as re-entered (N = 32 per level); the compounded charge
    refuses, and the term stays unchanged. Value: the outer call's
    continuation discards its argument and runs the inner call:
    (20 + (2184 + 2184)) = 4388. *)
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
  assert_bool "sequential wrapper: policy refuses (term unchanged)"
    (rw = term);
  assert_succeeds_int ~label:"sequential wrapper" 4388 term;
  assert_succeeds_int ~label:"sequential wrapper factored" 4388 rw;
  assert_same_value ~label:"sequential wrapper" term rw;
  assert_no_flop ~label:"sequential wrapper" term rw

(** Round-4 hot-loop regression: a 100-iteration self-applying counter
    loop with a small duplicate stays unchanged. The loop body counts
    N = 32 (the initial entry resolves the entry sum): the duplicate
    (~210 bits, twice) saves about 18 bytes (~780 lovelace) while
    2 x 32 added calls plus the binding cost about 1350 lovelace, so
    the fee rule refuses. Value: 101 iterations of 2184 = 220584. *)
let test_hotloop_policy_refused _ =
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

(** F4: factoring names avoid every input name. (Round-4: the policy
    model replaces the deleted round-3 ledger maxima; see
    [test_r4_policy_constants] below.) A caller binder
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

(** Round-4 (N = 32 typical-transaction policy) regressions.

    Review round 2 (F1a-d) shows the round-3 bound inference is not a
    proof; round 4 charges every re-entrant context N = 32 per level
    ([Opt.factor_typical_loop_iterations]) with the measured call costs
    ([Opt.factor_steps_per_call] = 3k, [Opt.factor_defn_binding_steps]
    = 3) at 6.9236 lovelace per step. The probes below adapt the
    reviewer's r2 probes to the policy: at 32 iterations per level the
    fee must not rise (pluc fee before/after plus equal values); at 100
    iterations only the value must stay equal (a fee rise there is
    allowed by the policy, so no fee assertion). Each probe runs both
    routes: the direct pass and the full O3 pipeline (value kept on
    both; fee non-rise on both at 32). Absolute value pins
    are omitted on purpose: the property under test is before/after
    equality (values) and non-rise (fees), not the loop arithmetic. *)

(** Fee of a closed term through pluc: the double-CBOR witness bytes at
    44 lovelace plus CEK memory/CPU at the pinned prices
    (scripts/cost/fee.py). Skips when pluc is not on PATH. *)
let fee_of_term ~label term =
  (if not (pluc_on_path ()) then skip_if true "pluc not on PATH");
  let run args =
    let argv = Array.of_list ("pluc" :: args) in
    match
      Pluc.run_contained ~program:"pluc" ~argv
        ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
        ~stdin:Pluc.Dev_null_stdin ~wall_seconds:120.0
        ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
        ~output_bytes:Pluc.max_output_bytes
    with
    | Error failure -> Error (Pluc.contained_failure_message failure)
    | Ok result -> (
        match result.Pluc.status with
        | Pluc.Signaled signal ->
            Error (Printf.sprintf "pluc signaled %d" signal)
        | Pluc.Exited code -> Ok (code, result.Pluc.stdout))
  in
  match
    Pluc.with_temp_files ~prefix:"factor_fee_" (fun input _output ->
        match Pluc.try_write_text input (pp_pluc_program term) with
        | Error message -> Error message
        | Ok () -> (
            match run [ "--costs-stdout"; input ] with
            | Error message -> Error message
            | Ok (code, out) ->
                if code <> 0 then
                  Error (Printf.sprintf "%s: pluc costs rc=%d" label code)
                else (
                  match Pluc.cost_line_of_output (Bytes.to_string out) with
                  | None -> Error (label ^ ": no pluc cost line")
                  | Some (costs : Pluc.cost) -> (
                      match
                        run [ "--echo"; "--output-format"; "flat"; input ]
                      with
                      | Error message -> Error message
                      | Ok (code, flat) ->
                          if code <> 0 then
                            Error
                              (Printf.sprintf "%s: pluc flat rc=%d" label code)
                          else (
                            match Pluc.flat_and_double_cbor (Ok flat) with
                            | _, Pluc.Unavailable reason ->
                                Error (label ^ ": " ^ reason)
                            | _, Pluc.Available witness ->
                                Ok
                                  (float_of_int witness *. 44.0
                                  +. float_of_int costs.mem *. 0.0577
                                  +. float_of_int costs.cpu *. 0.0000721))))))
  with
  | Error message -> assert_failure (label ^ ": " ^ message)
  | Ok fee -> fee

(** The round-4 guarantee at the policy size: factoring must not raise
    the pluc fee. *)
let assert_fee_no_rise ~label before after =
  let fee_before = fee_of_term ~label:(label ^ " before") before in
  let fee_after = fee_of_term ~label:(label ^ " after") after in
  assert_bool
    (Printf.sprintf "%s: fee rose: before=%.4f after=%.4f" label fee_before
       fee_after)
    (fee_after <= fee_before)

(** Full-O3 route for a probe: through the whole O3 pipeline the
    value stays equal; at the policy size the fee must not rise. *)
let assert_o3_same_value ~label before =
  let o3 =
    Opt.optimize_at_level Cabol_common.Optimization_level.O3 before
  in
  assert_same_value ~label:(label ^ " O3") before o3;
  o3

(** Paired full-O3 fee check (round 5): the factor-disabled O3 control
    versus enabled O3. Other O3 savings can mask a factoring
    regression, so comparing against the original input is not enough:
    the enabled fee must not exceed the disabled fee. *)
let assert_o3_fee_no_rise ~label before =
  let disabled = Opt.optimize_o3_without_factor before in
  let enabled = assert_o3_same_value ~label before in
  assert_same_value ~label:(label ^ " O3-disabled") before disabled;
  assert_fee_no_rise ~label:(label ^ " O3 paired") disabled enabled

(** R4: a closure passed as a value (here, to an applier). Round 3
    kept it recursive with an unchanged inner duplicate. Under the
    round-4 typical-transaction policy (user decision 2026-10-24) an
    escaping closure counts N = 32 per level, and the large closed
    duplicate ([big_closed] twice) stays profitable at that charge, so
    the pass factors it. The closure is never applied here, so no
    added call ever runs: the value is kept and the pluc fee must not
    rise (bytes saved, binding once). *)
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
  assert_same_value ~label:"fixpoint-passed loop" term rw;
  assert_fee_no_rise ~label:"fixpoint-passed loop" term rw;
  assert_o3_fee_no_rise ~label:"fixpoint-passed loop" term

(** Reviewer probe arithmetic spine over [t] (r2 [big], seven levels
    unless stated otherwise). *)
let big_spine t d =
  let rec go t d =
    if d = 0 then app (app (U.Builtin U.DivideInteger) t) (int 3)
    else add_int (go t (d - 1)) (int (d * 7))
  in
  go t d

let ite3 cond t e =
  app (app (app (force1 U.IfThenElse) cond) (U.Delay t)) (U.Delay e)

(** Self-applying counter loop running [iter] iterations over [body],
    counting down. Binder uniques derive from [u]. *)
let counter_loop u iter body =
  let self = varn "rlself" u in
  let m = varn "rln" (u + 1) in
  let loop =
    lamn "rlself" u
      (lamn "rln" (u + 1)
         (U.Force
            (ite3
               (app (app (U.Builtin U.EqualsInteger) m) (int 0))
               (int 0)
               (add_int body
                  (app (app self self) (sub_int m (int 1)))))))
  in
  app (app loop loop) (int iter)

(** Forced-thunk loop (F1a probe): [th = delay dup] forced once per
    counter iteration. Open over [x], closed by applying [x_arg]. *)
let forced_thunk u iter x_arg =
  let x = varn "px" u in
  let th = varn "pth" (u + 1) in
  let dup = add_int (big_spine x 7) (big_spine x 7) in
  app
    (lamn "px" u
       (app
          (lamn "pth" (u + 1) (counter_loop (u + 2) iter (U.Force th)))
          (U.Delay dup)))
    (int x_arg)

let test_r4_thunk_loop_32 _ =
  let before = forced_thunk 701 32 29 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"thunk loop 32" before after;
  assert_fee_no_rise ~label:"thunk loop 32" before after;
  assert_o3_fee_no_rise ~label:"thunk loop 32" before

let test_r4_thunk_loop_100 _ =
  (* Policy: at 100 iterations only the value must stay equal. *)
  let before = forced_thunk 701 100 29 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"thunk loop 100" before after;
  ignore (assert_o3_same_value ~label:"thunk loop 100" before)

(** Nested forced-thunk loops (F1a, 32x32 and 100x100): one delayed
    body forced in the inner loop. *)
let nested_thunk ou iu x_arg =
  let x = varn "px" 721 in
  let th = varn "pth" 722 in
  let dup = add_int (big_spine x 7) (big_spine x 7) in
  let inner = counter_loop 725 iu (U.Force th) in
  app
    (lamn "px" 721
       (app
          (lamn "pth" 722 (counter_loop 728 ou inner))
          (U.Delay dup)))
    (int x_arg)

let test_r4_nested_thunk_32 _ =
  let before = nested_thunk 32 32 29 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"nested thunk 32x32" before after;
  assert_fee_no_rise ~label:"nested thunk 32x32" before after;
  assert_o3_fee_no_rise ~label:"nested thunk 32x32" before

let test_r4_nested_thunk_100 _ =
  (* 100x100 iterations exceed the pluc budget; the reference evaluator
     still decides value equality, which is all the policy requires at
     100. *)
  let before = nested_thunk 100 100 29 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"nested thunk 100x100" before after;
  ignore (assert_o3_same_value ~label:"nested thunk 100x100" before)

(** Forwarded continuation (F1b probe): the callee calls [wk] once and
    also forwards it to a driver that invokes it on every iteration. *)
let kont_forwarded u iter x_arg =
  let x = varn "px" u in
  let inv = varn "winv" (u + 1) in
  let drv = varn "wdrv" (u + 2) in
  let wa = varn "wwa" (u + 3) in
  let wk = varn "wwk" (u + 4) in
  let cbk = varn "wcbk" (u + 5) in
  let f = varn "winvf" (u + 6) in
  let dup = add_int (big_spine x 7) (big_spine x 7) in
  let invv = lamn "winvf" (u + 6) (app f (int 0)) in
  let drvv =
    lamn "wcbk" (u + 5) (counter_loop (u + 10) iter (app inv cbk))
  in
  let wav =
    lamn "wwk" (u + 4) (add_int (app wk (int 0)) (app drv wk))
  in
  app
    (lamn "px" u
       (app
          (lamn "winv" (u + 1)
             (app
                (lamn "wdrv" (u + 2)
                   (app
                      (lamn "wwa" (u + 3)
                         (app wa (lamn "wak" (u + 7) dup)))
                      wav))
                drvv))
          invv))
    (int x_arg)

let test_r4_forwarded_kont_32 _ =
  let before = kont_forwarded 741 32 29 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"forwarded kont 32" before after;
  assert_fee_no_rise ~label:"forwarded kont 32" before after;
  assert_o3_fee_no_rise ~label:"forwarded kont 32" before

let test_r4_forwarded_kont_100 _ =
  (* Policy: at 100 iterations only the value must stay equal. *)
  let before = kont_forwarded 741 100 29 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"forwarded kont 100" before after;
  ignore (assert_o3_same_value ~label:"forwarded kont 100" before)

(** Eager-let continuation (F1b probe): the callee resolution must not
    drop the hundred earlier invocations hidden in a beta-redex. *)
let kont_eager_let u iter x_arg =
  let x = varn "px" u in
  let wl = varn "wwl" (u + 1) in
  let wlk = varn "wwlk" (u + 2) in
  let _ignored = varn "wignored" (u + 3) in
  let _akl = varn "wakl" (u + 4) in
  let dup = add_int (big_spine x 7) (big_spine x 7) in
  let wlv =
    lamn "wwlk" (u + 2)
      (app
         (lamn "wignored" (u + 3) (app wlk (int 1)))
         (counter_loop (u + 10) iter (app wlk (int 0))))
  in
  app
    (lamn "px" u
       (app
          (lamn "wwl" (u + 1) (app wl (lamn "wakl" (u + 4) dup)))
          wlv))
    (int x_arg)

let test_r4_eager_let_kont_32 _ =
  let before = kont_eager_let 761 32 29 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"eager-let kont 32" before after;
  assert_fee_no_rise ~label:"eager-let kont 32" before after;
  assert_o3_fee_no_rise ~label:"eager-let kont 32" before

let test_r4_eager_let_kont_100 _ =
  (* Policy: at 100 iterations only the value must stay equal. *)
  let before = kont_eager_let 761 100 29 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"eager-let kont 100" before after;
  ignore (assert_o3_same_value ~label:"eager-let kont 100" before)

(** Call-guard probe (F1c): a [k]-parameter wrapper called at [sites]
    static sites, with two repeated expressions in its body. *)
let call_guard u k sites =
  let names = List.init k (fun i -> (Printf.sprintf "gp%d" i, u + i)) in
  let vars = List.map (fun (s, n) -> varn s n) names in
  let sum =
    List.fold_left
      (fun a v -> add_int a v)
      (List.hd vars) (List.tl vars)
  in
  let e = big_spine sum 14 in
  let body = add_int e e in
  let w = List.fold_right (fun (s, n) acc -> lamn s n acc) names body in
  let wname = varn "gw" (u + 100) in
  let site j =
    List.fold_left
      (fun acc (_k, v) -> app acc (int (v + (j * 131))))
      wname
      (List.init k (fun i -> (i, 1000 + (i * 37))))
  in
  let sites_t =
    List.map site (List.init sites (fun j -> j))
  in
  let total =
    List.fold_left
      (fun a t -> add_int a t)
      (List.hd sites_t) (List.tl sites_t)
  in
  app (lamn "gw" (u + 100) total) w

let test_r4_call_guard_3 _ =
  let before = call_guard 781 3 32 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"call guard 3x32" before after;
  assert_fee_no_rise ~label:"call guard 3x32" before after;
  assert_o3_fee_no_rise ~label:"call guard 3x32" before

let test_r4_call_guard_4 _ =
  let before = call_guard 791 4 32 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"call guard 4x32" before after;
  assert_fee_no_rise ~label:"call guard 4x32" before after;
  assert_o3_fee_no_rise ~label:"call guard 4x32" before

(** Round-5 (review R3) regressions: alias forces (F1a), escaping
    callbacks (F1b), poisoned counts (F1c).

    The analysis must be an UPPER BOUND on how often each factored
    occurrence runs whenever every loop level runs at most 32 times;
    where it cannot bound that, it must refuse. At 32 iterations per
    level the fee must not rise on the exported pass AND on full O3
    (paired control). At 100 iterations only the value must stay
    equal. The 8/9-level poisoned-entry probe is deliberately never
    executed (no evaluator could run 32^8 iterations): the pass must
    simply emit no factor definition. *)

(** F1a: plain alias of a thunk forced in a loop:
    [th = delay dup], [al = th], [loop(force al)]. *)
let alias_loop u iter x_arg =
  let x = varn "ax" u in
  let th = varn "ath" (u + 1) in
  let al = varn "aal" (u + 2) in
  let dup = add_int (big_spine x 7) (big_spine x 7) in
  app
    (lamn "ax" u
       (app
          (lamn "ath" (u + 1)
             (app
                (lamn "aal" (u + 2) (counter_loop (u + 3) iter (U.Force al)))
                th))
          (U.Delay dup)))
    (int x_arg)

let test_r5_alias_32 _ =
  let before = alias_loop 801 32 29 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r5 alias 32" before after;
  assert_fee_no_rise ~label:"r5 alias 32" before after;
  assert_o3_fee_no_rise ~label:"r5 alias 32" before

let test_r5_alias_100 _ =
  let before = alias_loop 801 100 29 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r5 alias 100" before after;
  ignore (assert_o3_same_value ~label:"r5 alias 100" before)

(** F1a nested (32x32 and 100x100): the alias is forced in the inner
    loop. *)
let alias_nested ou iu x_arg =
  let x = varn "ax" 811 in
  let th = varn "ath" 812 in
  let al = varn "aal" 813 in
  let dup = add_int (big_spine x 7) (big_spine x 7) in
  let inner = counter_loop 815 iu (U.Force al) in
  app
    (lamn "ax" 811
       (app
          (lamn "ath" 812
             (app (lamn "aal" 813 (counter_loop 818 ou inner)) th))
          (U.Delay dup)))
    (int x_arg)

let test_r5_alias_nested_32 _ =
  let before = alias_nested 32 32 29 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r5 alias nested 32x32" before after;
  assert_fee_no_rise ~label:"r5 alias nested 32x32" before after;
  assert_o3_fee_no_rise ~label:"r5 alias nested 32x32" before

let test_r5_alias_nested_100 _ =
  (* 100x100 exceeds the pluc budget; the reference evaluator decides
     value equality, which is all the policy requires at 100. *)
  let before = alias_nested 100 100 29 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r5 alias nested 100x100" before after;
  ignore (assert_o3_same_value ~label:"r5 alias nested 100x100" before)

(** F1a conditional variant: the delay routes through a runtime
    conditional (both branches the same thunk). *)
let alias_branch u iter x_arg =
  let x = varn "bx" u in
  let b = varn "bb" (u + 1) in
  let th = varn "bth" (u + 2) in
  let al = varn "bal" (u + 3) in
  let dup = add_int (big_spine x 7) (big_spine x 7) in
  let pick =
    U.Force (ite3 (app (app (U.Builtin U.EqualsInteger) b) (int 0)) th th)
  in
  app
    (lamn "bx" u
       (app
          (lamn "bb" (u + 1)
             (app
                (lamn "bth" (u + 2)
                   (app
                      (lamn "bal" (u + 3)
                         (counter_loop (u + 4) iter (U.Force al)))
                      pick))
                (U.Delay dup)))
          (int 5)))
    (int x_arg)

let test_r5_alias_branch_32 _ =
  let before = alias_branch 821 32 29 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r5 alias branch 32" before after;
  assert_fee_no_rise ~label:"r5 alias branch 32" before after;
  assert_o3_fee_no_rise ~label:"r5 alias branch 32" before

let test_r5_alias_branch_100 _ =
  let before = alias_branch 821 100 29 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r5 alias branch 100" before after;
  ignore (assert_o3_same_value ~label:"r5 alias branch 100" before)

(** F1a case variant: the delay routes through a case result. *)
let alias_case u iter x_arg =
  let x = varn "ex" u in
  let th = varn "eth" (u + 1) in
  let al = varn "eal" (u + 2) in
  let dup = add_int (big_spine x 7) (big_spine x 7) in
  app
    (lamn "ex" u
       (app
          (lamn "eth" (u + 1)
             (app
                (lamn "eal" (u + 2) (counter_loop (u + 3) iter (U.Force al)))
                (U.Case (U.Constant (U.Bool true), [ th; th ]))))
          (U.Delay dup)))
    (int x_arg)

let test_r5_alias_case_32 _ =
  let before = alias_case 831 32 29 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r5 alias case 32" before after;
  assert_fee_no_rise ~label:"r5 alias case 32" before after;
  assert_o3_fee_no_rise ~label:"r5 alias case 32" before

let test_r5_alias_case_100 _ =
  let before = alias_case 831 100 29 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r5 alias case 100" before after;
  ignore (assert_o3_same_value ~label:"r5 alias case 100" before)

(** F1a forwarding-parameter variant: the thunk is handed to a known
    callee whose parameter is forced in the loop. *)
let alias_forward u iter x_arg =
  let x = varn "fx" u in
  let th = varn "fth" (u + 1) in
  let caller = varn "fcaller" (u + 2) in
  let arg = varn "farg" (u + 3) in
  let dup = add_int (big_spine x 7) (big_spine x 7) in
  let callerv = lamn "farg" (u + 3) (counter_loop (u + 4) iter (U.Force arg)) in
  app
    (lamn "fx" u
       (app
          (lamn "fth" (u + 1)
             (app (lamn "fcaller" (u + 2) (app caller th)) callerv))
          (U.Delay dup)))
    (int x_arg)

let test_r5_alias_forward_32 _ =
  let before = alias_forward 841 32 29 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r5 alias forward 32" before after;
  assert_fee_no_rise ~label:"r5 alias forward 32" before after;
  assert_o3_fee_no_rise ~label:"r5 alias forward 32" before

let test_r5_alias_forward_100 _ =
  let before = alias_forward 841 100 29 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r5 alias forward 100" before after;
  ignore (assert_o3_same_value ~label:"r5 alias forward 100" before)

(** F1a Church-pair variant: the thunk is selected out of a pair. *)
let alias_church u iter x_arg =
  let x = varn "hx" u in
  let th = varn "hth" (u + 1) in
  let pair = varn "hpair" (u + 2) in
  let sel = varn "hsel" (u + 3) in
  let gotten = varn "hgot" (u + 4) in
  let a = varn "ha" (u + 5) in
  let dup = add_int (big_spine x 7) (big_spine x 7) in
  let pairv = lamn "hsel" (u + 3) (app (app sel th) (int 0)) in
  let selector = lamn "ha" (u + 5) (lamn "hb" (u + 6) a) in
  app
    (lamn "hx" u
       (app
          (lamn "hth" (u + 1)
             (app
                (lamn "hpair" (u + 2)
                   (app
                      (lamn "hgot" (u + 4)
                         (counter_loop (u + 7) iter (U.Force gotten)))
                      (app pair selector)))
                pairv))
          (U.Delay dup)))
    (int x_arg)

let test_r5_alias_church_32 _ =
  let before = alias_church 851 32 29 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r5 alias church 32" before after;
  assert_fee_no_rise ~label:"r5 alias church 32" before after;
  assert_o3_fee_no_rise ~label:"r5 alias church 32" before

let test_r5_alias_church_100 _ =
  let before = alias_church 851 100 29 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r5 alias church 100" before after;
  ignore (assert_o3_same_value ~label:"r5 alias church 100" before)

(** Strict Z combinator matching the frontend shape, with explicit
    uniques from [u]. *)
let z_combinator u =
  let f = varn "zf" u in
  let x1 = varn "zx1" (u + 1) in
  let v1 = varn "zv1" (u + 2) in
  let x2 = varn "zx2" (u + 3) in
  let v2 = varn "zv2" (u + 4) in
  lamn "zf" u
    (app
       (lamn "zx1" (u + 1) (app f (lamn "zv1" (u + 2) (app (app x1 x1) v1))))
       (lamn "zx2" (u + 3) (app f (lamn "zv2" (u + 4) (app (app x2 x2) v2)))))

(** Z-combinator counter loop running [iter] iterations over [body]. *)
let z_loop u iter body =
  let self = varn "zself" (u + 5) in
  let n = varn "zn" (u + 6) in
  let step =
    lamn "zself" (u + 5)
      (lamn "zn" (u + 6)
         (U.Force
            (ite3
               (app (app (U.Builtin U.EqualsInteger) n) (int 0))
               (int 0)
               (add_int body (app self (sub_int n (int 1)))))))
  in
  app (app (z_combinator u) step) (int iter)

(** F1a Z variant: the alias is forced in a Z-combinator loop. *)
let alias_z u iter x_arg =
  let x = varn "zx" (u + 10) in
  let th = varn "zth" (u + 11) in
  let al = varn "zal" (u + 12) in
  let dup = add_int (big_spine x 7) (big_spine x 7) in
  app
    (lamn "zx" (u + 10)
       (app
          (lamn "zth" (u + 11)
             (app (lamn "zal" (u + 12) (z_loop u iter (U.Force al))) th))
          (U.Delay dup)))
    (int x_arg)

let test_r5_alias_z_32 _ =
  let before = alias_z 861 32 29 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r5 alias Z 32" before after;
  assert_fee_no_rise ~label:"r5 alias Z 32" before after;
  assert_o3_fee_no_rise ~label:"r5 alias Z 32" before

let test_r5_alias_z_100 _ =
  let before = alias_z 861 100 29 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r5 alias Z 100" before after;
  ignore (assert_o3_same_value ~label:"r5 alias Z 100" before)

(** Round-6 fixpoint-combinator loop levels (controller ruling
    2026-10-24): a validated [Z (lam self ...)] step body charges 32
    per site evaluation, nesting multiplies. Positive probes factor
    (factor binder present, direct-pass fee falls, value kept; paired
    full-O3 fee does not rise). Refusal probes keep the round-5
    treatment (no factor binder, fee unchanged, value kept). *)

(** The direct pass factored (a strict fee fall proves a winner was
    substituted: without a winner the pass returns the term
    unchanged). *)
let assert_fee_falls ~label before after =
  let fee_before = fee_of_term ~label:(label ^ " before") before in
  let fee_after = fee_of_term ~label:(label ^ " after") after in
  assert_bool
    (Printf.sprintf "%s: fee did not fall: before=%.4f after=%.4f" label
       fee_before fee_after)
    (fee_after < fee_before)

(** Closed duplicate for the round-6 linear probes. *)
let r6_dup_closed = add_int (big_spine (int 40) 7) (big_spine (int 7) 7)

(** Round-6 linear step: [self] called once per path (saturated, one
    parameter), the closed duplicate twice (once per branch). *)
let r6_linear_step u =
  let self = varn "r6self" (u + 5) in
  let n = varn "r6n" (u + 6) in
  lamn "r6self" (u + 5)
    (lamn "r6n" (u + 6)
       (U.Force
          (ite3
             (app (app (U.Builtin U.EqualsInteger) n) (int 0))
             r6_dup_closed
             (add_int r6_dup_closed (app self (sub_int n (int 1)))))))

(** Let-bound Z driving the linear step (the [share_z_combinator]
    output shape): [[(lam Z BODY) ZDEF]]. *)
let r6_letbound u iter =
  let step = r6_linear_step u in
  let body = app (app (varn "r6Z" (u + 20)) step) (int iter) in
  app (lamn "r6Z" (u + 20) body) (z_combinator (u + 30))

let test_r6_letbound_z_32 _ =
  let before = r6_letbound 900 32 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r6 letbound Z 32" before after;
  assert_bool "r6 letbound Z 32 factored" (has_factor after);
  assert_fee_falls ~label:"r6 letbound Z 32" before after;
  assert_o3_fee_no_rise ~label:"r6 letbound Z 32" before

let test_r6_letbound_z_100 _ =
  let before = r6_letbound 900 100 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r6 letbound Z 100" before after;
  ignore (assert_o3_same_value ~label:"r6 letbound Z 100" before)

(** Closed duplicate for the round-6 nested probe: must stay
    profitable at 32 x 32 per occurrence. *)
let rec r6_bigtree t d =
  if d = 0 then big_spine t 7
  else add_int (r6_bigtree t (d - 1)) (r6_bigtree t (d - 1))

let r6_dup_big = add_int (r6_bigtree (int 40) 4) (r6_bigtree (int 7) 4)

(** Round-6 nested two levels: the outer step is linear and hosts one
    inner Z site (with its initial argument) on its recursive path;
    the big duplicate sits twice in the inner body. *)
let r6_nested u outer =
  let self2 = varn "r6self2" (u + 5) in
  let m = varn "r6m" (u + 6) in
  let inner_step =
    lamn "r6self2" (u + 5)
      (lamn "r6m" (u + 6)
         (U.Force
            (ite3
               (app (app (U.Builtin U.EqualsInteger) m) (int 0))
               r6_dup_big
               (add_int r6_dup_big (app self2 (sub_int m (int 1)))))))
  in
  let self1 = varn "r6self1" (u + 7) in
  let n = varn "r6n" (u + 8) in
  let inner_site arg =
    app
      (lamn "r6Z2" (u + 20)
         (app (app (varn "r6Z2" (u + 20)) inner_step) arg))
      (z_combinator (u + 40))
  in
  let outer_step =
    lamn "r6self1" (u + 7)
      (lamn "r6n" (u + 8)
         (U.Force
            (ite3
               (app (app (U.Builtin U.EqualsInteger) n) (int 0))
               (int 0)
               (add_int (inner_site n) (app self1 (sub_int n (int 1)))))))
  in
  let body = app (app (varn "r6Z1" (u + 60)) outer_step) (int outer) in
  app (lamn "r6Z1" (u + 60) body) (z_combinator (u + 70))

let test_r6_nested_z_32 _ =
  let before = r6_nested 905 32 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r6 nested Z 32" before after;
  assert_bool "r6 nested Z 32 factored" (has_factor after);
  assert_fee_falls ~label:"r6 nested Z 32" before after;
  assert_o3_fee_no_rise ~label:"r6 nested Z 32" before

let test_r6_nested_z_100 _ =
  let before = r6_nested 905 100 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r6 nested Z 100" before after;
  ignore (assert_o3_same_value ~label:"r6 nested Z 100" before)

(** Round-6 nesting composition: the [r6_dup_closed]-sized duplicate
    that factors at one level (see [test_r6_letbound_z_32]) refuses at
    two nested levels — the charge multiplies (32 x 32), it is not a
    flat 32. *)
let r6_nested_medium u outer =
  let self2 = varn "r6mself2" (u + 5) in
  let m = varn "r6mm" (u + 6) in
  let inner_step =
    lamn "r6mself2" (u + 5)
      (lamn "r6mm" (u + 6)
         (U.Force
            (ite3
               (app (app (U.Builtin U.EqualsInteger) m) (int 0))
               r6_dup_closed
               (add_int r6_dup_closed (app self2 (sub_int m (int 1)))))))
  in
  let self1 = varn "r6mself1" (u + 7) in
  let n = varn "r6mn" (u + 8) in
  let inner_site arg =
    app
      (lamn "r6mZ2" (u + 20)
         (app (app (varn "r6mZ2" (u + 20)) inner_step) arg))
      (z_combinator (u + 40))
  in
  let outer_step =
    lamn "r6mself1" (u + 7)
      (lamn "r6mn" (u + 8)
         (U.Force
            (ite3
               (app (app (U.Builtin U.EqualsInteger) n) (int 0))
               (int 0)
               (add_int (inner_site n) (app self1 (sub_int n (int 1)))))))
  in
  let body = app (app (varn "r6mZ1" (u + 60)) outer_step) (int outer) in
  app (lamn "r6mZ1" (u + 60) body) (z_combinator (u + 70))

let test_r6_nested_medium_refused _ =
  let before = r6_nested_medium 908 32 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r6 nested medium refused" before after;
  assert_bool "r6 nested medium refused: no factor" (not (has_factor after));
  assert_fee_no_rise ~label:"r6 nested medium refused" before after;
  assert_o3_fee_no_rise ~label:"r6 nested medium refused" before

(** Round-6 tree-recursive step: [self] twice on one path is not
    bounded by 32 per level: refused, fee unchanged. Kept tiny so the
    reference value terminates (100 is out of budget: exponential). *)
let r6_tree u =
  let self = varn "r6tself" (u + 5) in
  let n = varn "r6tn" (u + 6) in
  let step =
    lamn "r6tself" (u + 5)
      (lamn "r6tn" (u + 6)
         (U.Force
            (ite3
               (app (app (U.Builtin U.EqualsInteger) n) (int 0))
               (int 1)
               (add_int
                  (app self (sub_int n (int 1)))
                  (app self (sub_int n (int 1)))))))
  in
  let body = app (app (varn "r6tZ" (u + 20)) step) (int 6) in
  app (lamn "r6tZ" (u + 20) body) (z_combinator (u + 30))

let test_r6_tree_refused _ =
  let before = r6_tree 910 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r6 tree refused" before after;
  assert_bool "r6 tree refused: no factor" (not (has_factor after));
  assert_fee_no_rise ~label:"r6 tree refused" before after;
  assert_o3_fee_no_rise ~label:"r6 tree refused" before

(** Round-6 self-as-argument: [self] passed to an ignoring function
    escapes the loop: refused. *)
let r6_escape_arg u =
  let self = varn "r6eself" (u + 5) in
  let acc = varn "r6eacc" (u + 6) in
  let k = lamn "r6k" (u + 7) acc in
  let step =
    lamn "r6eself" (u + 5) (lamn "r6eacc" (u + 6) (app k self))
  in
  let body = app (app (varn "r6eZ" (u + 20)) step) (int 7) in
  app (lamn "r6eZ" (u + 20) body) (z_combinator (u + 30))

let test_r6_escape_arg_refused _ =
  let before = r6_escape_arg 915 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r6 escape arg refused" before after;
  assert_bool "r6 escape arg refused: no factor" (not (has_factor after));
  assert_fee_no_rise ~label:"r6 escape arg refused" before after;
  assert_o3_fee_no_rise ~label:"r6 escape arg refused" before

(** Round-6 self-in-pair: [self] stored in a Church pair escapes the
    loop: refused. *)
let r6_escape_pair u =
  let self = varn "r6pself" (u + 5) in
  let acc = varn "r6pacc" (u + 6) in
  let a = varn "r6pa" (u + 7) in
  let b = varn "r6pb" (u + 8) in
  let s = varn "r6ps" (u + 9) in
  let mkpair =
    lamn "r6pa" (u + 7)
      (lamn "r6pb" (u + 8)
         (lamn "r6ps" (u + 9) (app (app s a) b)))
  in
  let k = lamn "r6pk" (u + 10) acc in
  let step =
    lamn "r6pself" (u + 5)
      (lamn "r6pacc" (u + 6) (app k (app (app mkpair self) acc)))
  in
  let body = app (app (varn "r6pZ" (u + 20)) step) (int 7) in
  app (lamn "r6pZ" (u + 20) body) (z_combinator (u + 30))

let test_r6_escape_pair_refused _ =
  let before = r6_escape_pair 920 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r6 escape pair refused" before after;
  assert_bool "r6 escape pair refused: no factor" (not (has_factor after));
  assert_fee_no_rise ~label:"r6 escape pair refused" before after;
  assert_o3_fee_no_rise ~label:"r6 escape pair refused" before

(** Round-6 self-returned: the bare step value escapes the loop:
    refused. *)
let r6_escape_return u =
  let self = varn "r6rself" (u + 5) in
  let n = varn "r6rn" (u + 6) in
  let acc = varn "r6racc" (u + 7) in
  let step =
    lamn "r6rself" (u + 5)
      (lamn "r6rn" (u + 6)
         (lamn "r6racc" (u + 7)
            (U.Force
               (ite3
                  (app (app (U.Builtin U.EqualsInteger) n) (int 0))
                  acc self))))
  in
  let body =
    app (app (app (varn "r6rZ" (u + 20)) step) (int 5)) (int 7)
  in
  app (lamn "r6rZ" (u + 20) body) (z_combinator (u + 30))

let test_r6_escape_return_refused _ =
  let before = r6_escape_return 925 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r6 escape return refused" before after;
  assert_bool "r6 escape return refused: no factor" (not (has_factor after));
  assert_fee_no_rise ~label:"r6 escape return refused" before after;
  assert_o3_fee_no_rise ~label:"r6 escape return refused" before

(** Round-6 Z-itself-escaping: the combinator passed as an argument is
    not a loop constructor: every site it reaches is refused. *)
let r6_z_escape u =
  let self = varn "r6zself" (u + 5) in
  let n = varn "r6zn" (u + 6) in
  let step =
    lamn "r6zself" (u + 5)
      (lamn "r6zn" (u + 6)
         (U.Force
            (ite3
               (app (app (U.Builtin U.EqualsInteger) n) (int 0))
               r6_dup_closed
               (add_int r6_dup_closed (app self (sub_int n (int 1)))))))
  in
  (* [(lam use. [use Z]) (lam usef. [[usef step] 32])]: Z is passed
     as an argument (and applied by the callee), so it is not a loop
     constructor; the counter loop still terminates. *)
  let applied =
    app
      (lamn "r6use" (u + 30)
         (app (varn "r6use" (u + 30)) (varn "r6Z" (u + 20))))
      (lamn "r6usef" (u + 31) (app (app (varn "r6usef" (u + 31)) step) (int 32)))
  in
  app (lamn "r6Z" (u + 20) applied) (z_combinator (u + 40))

let test_r6_z_escape_refused _ =
  let before = r6_z_escape 930 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r6 Z escape refused" before after;
  assert_bool "r6 Z escape refused: no factor" (not (has_factor after));
  assert_fee_no_rise ~label:"r6 Z escape refused" before after;
  assert_o3_fee_no_rise ~label:"r6 Z escape refused" before

(** Round-6 captured callback called twice per iteration: the
    callback body is charged per call (the duplicate sits twice in
    the callback, called twice: 2 x 2 x 32). *)
let r6_callback_twice u iter =
  let cb = lamn "r6cbv" (u + 2) (add_int r6_dup_closed r6_dup_closed) in
  let self = varn "r6cself" (u + 5) in
  let n = varn "r6cn" (u + 6) in
  let step =
    lamn "r6cself" (u + 5)
      (lamn "r6cn" (u + 6)
         (U.Force
            (ite3
               (app (app (U.Builtin U.EqualsInteger) n) (int 0))
               (int 0)
               (app (varn "r6cb" (u + 1))
                  (app (varn "r6cb" (u + 1))
                     (app self (sub_int n (int 1))))))))
  in
  let loop = app (app (varn "r6cZ" (u + 20)) step) (int iter) in
  let body = app (lamn "r6cb" (u + 1) loop) cb in
  app (lamn "r6cZ" (u + 20) body) (z_combinator (u + 30))

let test_r6_callback_twice_32 _ =
  let before = r6_callback_twice 935 32 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r6 callback twice 32" before after;
  assert_bool "r6 callback twice 32 factored" (has_factor after);
  assert_fee_falls ~label:"r6 callback twice 32" before after;
  assert_o3_fee_no_rise ~label:"r6 callback twice 32" before

let test_r6_callback_twice_100 _ =
  let before = r6_callback_twice 935 100 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r6 callback twice 100" before after;
  ignore (assert_o3_same_value ~label:"r6 callback twice 100" before)

(** Shape-equivalent combinator under different binder names,
    inline (never a binder-name test): recognized, factors. *)
let z_alt u =
  let f = varn "wff" u in
  let x1 = varn "wxx1" (u + 1) in
  let v1 = varn "wzv1" (u + 2) in
  let x2 = varn "wxx2" (u + 3) in
  let v2 = varn "wzv2" (u + 4) in
  lamn "wff" u
    (app
       (lamn "wxx1" (u + 1) (app f (lamn "wzv1" (u + 2) (app (app x1 x1) v1))))
       (lamn "wxx2" (u + 3) (app f (lamn "wzv2" (u + 4) (app (app x2 x2) v2)))))

let r6_alt_inline u iter =
  let self = varn "r6aself" (u + 5) in
  let n = varn "r6an" (u + 6) in
  let step =
    lamn "r6aself" (u + 5)
      (lamn "r6an" (u + 6)
         (U.Force
            (ite3
               (app (app (U.Builtin U.EqualsInteger) n) (int 0))
               r6_dup_closed
               (add_int r6_dup_closed (app self (sub_int n (int 1)))))))
  in
  app (app (z_alt (u + 30)) step) (int iter)

let test_r6_alt_name_32 _ =
  let before = r6_alt_inline 940 32 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r6 alt name 32" before after;
  assert_bool "r6 alt name 32 factored" (has_factor after);
  assert_fee_falls ~label:"r6 alt name 32" before after;
  assert_o3_fee_no_rise ~label:"r6 alt name 32" before

let test_r6_alt_name_100 _ =
  let before = r6_alt_inline 940 100 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r6 alt name 100" before after;
  ignore (assert_o3_same_value ~label:"r6 alt name 100" before)

(** A non-fixpoint function named Z (applies its argument twice): not
    recognized as a loop constructor — the ordinary callee analysis
    charges its real invocation count (2), and the small duplicate
    stays profitable there (it would refuse at 32 per level). *)
let r6_nonfix u =
  let f = varn "napf" (u + 1) in
  let a = varn "napa" (u + 2) in
  let zdef =
    lamn "Z" u
      (lamn "napf" (u + 1) (lamn "napa" (u + 2) (app f (app f a))))
  in
  let self = varn "napself" (u + 5) in
  let n = varn "napn" (u + 6) in
  let dup = add_int (big_spine (int 5) 2) (big_spine (int 6) 2) in
  let step =
    lamn "napself" (u + 5)
      (lamn "napn" (u + 6)
         (U.Force
            (ite3
               (app (app (U.Builtin U.EqualsInteger) n) (int 0))
               dup
               (add_int dup (app self (sub_int n (int 1)))))))
  in
  let body = app (app (varn "Z" (u + 50)) step) (int 0) in
  app (lamn "Z" (u + 50) body) zdef

let test_r6_nonfix_z _ =
  let before = r6_nonfix 945 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r6 nonfix Z" before after;
  assert_bool "r6 nonfix Z factored as callee" (has_factor after);
  assert_fee_falls ~label:"r6 nonfix Z" before after;
  assert_o3_fee_no_rise ~label:"r6 nonfix Z" before

(** F1b nested driver loops over a callback: the callback body runs
    [n] x [n] times per driver call. *)
let r5_nested u n body = counter_loop u n (counter_loop (u + 3) n body)

(** F1b callback-twice at spine depth [depth]: the driver runs twice
    with different callbacks; only the first carries the duplicate. *)
let callback_twice_d u n depth =
  let x = varn "cx" u in
  let driver = varn "cdriver" (u + 1) in
  let cbk = varn "ccbk" (u + 2) in
  let large = add_int (big_spine x depth) (big_spine x depth) in
  let driverv = lamn "ccbk" (u + 2) (r5_nested (u + 5) n (app cbk (int 0))) in
  app
    (lamn "cx" u
       (app
          (lamn "cdriver" (u + 1)
             (add_int
                (app driver (lamn "carg" (u + 3) large))
                (app driver (lamn "carg2" (u + 4) (int 0)))))
          driverv))
    (int 29)

let test_r5_callback_twice_8_32 _ =
  let before = callback_twice_d 871 32 8 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r5 callback twice 8 32" before after;
  assert_fee_no_rise ~label:"r5 callback twice 8 32" before after;
  assert_o3_fee_no_rise ~label:"r5 callback twice 8 32" before

let test_r5_callback_twice_8_100 _ =
  let before = callback_twice_d 871 100 8 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r5 callback twice 8 100" before after;
  ignore (assert_o3_same_value ~label:"r5 callback twice 8 100" before)

let test_r5_callback_twice_10_32 _ =
  let before = callback_twice_d 881 32 10 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r5 callback twice 10 32" before after;
  assert_fee_no_rise ~label:"r5 callback twice 10 32" before after;
  assert_o3_fee_no_rise ~label:"r5 callback twice 10 32" before

let test_r5_callback_twice_10_100 _ =
  let before = callback_twice_d 881 100 10 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r5 callback twice 10 100" before after;
  ignore (assert_o3_same_value ~label:"r5 callback twice 10 100" before)

(** F1b callback passed directly to the driver (single call). *)
let callback_direct_d u n depth =
  let x = varn "dx" u in
  let driver = varn "ddriver" (u + 1) in
  let cbk = varn "dcbk" (u + 2) in
  let large = add_int (big_spine x depth) (big_spine x depth) in
  let driverv = lamn "dcbk" (u + 2) (r5_nested (u + 5) n (app cbk (int 0))) in
  app
    (lamn "dx" u
       (app
          (lamn "ddriver" (u + 1) (app driver (lamn "darg" (u + 3) large)))
          driverv))
    (int 29)

let test_r5_callback_direct_32 _ =
  let before = callback_direct_d 891 32 10 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r5 callback direct 32" before after;
  assert_fee_no_rise ~label:"r5 callback direct 32" before after;
  assert_o3_fee_no_rise ~label:"r5 callback direct 32" before

let test_r5_callback_direct_100 _ =
  let before = callback_direct_d 891 100 10 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r5 callback direct 100" before after;
  ignore (assert_o3_same_value ~label:"r5 callback direct 100" before)

(** F1b callback passed via a let binding. *)
let callback_stored_d u n depth =
  let x = varn "sx" u in
  let f = varn "sf" (u + 1) in
  let driver = varn "sdriver" (u + 2) in
  let cbk = varn "scbk" (u + 3) in
  let large = add_int (big_spine x depth) (big_spine x depth) in
  let driverv = lamn "scbk" (u + 3) (r5_nested (u + 5) n (app cbk (int 0))) in
  app
    (lamn "sx" u
       (app
          (lamn "sf" (u + 1)
             (app
                (lamn "sdriver" (u + 2) (app driver f))
                driverv))
          (lamn "sarg" (u + 4) large)))
    (int 29)

let test_r5_callback_stored_32 _ =
  let before = callback_stored_d 901 32 10 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r5 callback stored 32" before after;
  assert_fee_no_rise ~label:"r5 callback stored 32" before after;
  assert_o3_fee_no_rise ~label:"r5 callback stored 32" before

let test_r5_callback_stored_100 _ =
  let before = callback_stored_d 901 100 10 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r5 callback stored 100" before after;
  ignore (assert_o3_same_value ~label:"r5 callback stored 100" before)

(** F1b callbacks returned from a factory: each derived closure runs
    in its own nested driver loop. *)
let callback_factory_d u n depth =
  let x = varn "mx" u in
  let maker = varn "mmaker" (u + 1) in
  let f = varn "mf" (u + 2) in
  let g = varn "mg" (u + 3) in
  let large = add_int (big_spine x depth) (big_spine x depth) in
  let makerv = lamn "mmd" (u + 4) (lamn "marg" (u + 5) large) in
  app
    (lamn "mx" u
       (app
          (lamn "mmaker" (u + 1)
             (app
                (lamn "mf" (u + 2)
                   (app
                      (lamn "mg" (u + 3)
                         (add_int
                            (r5_nested (u + 10) n (app f (int 0)))
                            (r5_nested (u + 20) n (app g (int 0)))))
                      (app maker (int 1))))
                (app maker (int 0))))
          makerv))
    (int 29)

let test_r5_callback_factory_32 _ =
  let before = callback_factory_d 911 32 10 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r5 callback factory 32" before after;
  assert_fee_no_rise ~label:"r5 callback factory 32" before after;
  assert_o3_fee_no_rise ~label:"r5 callback factory 32" before

let test_r5_callback_factory_100 _ =
  let before = callback_factory_d 911 100 10 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r5 callback factory 100" before after;
  ignore (assert_o3_same_value ~label:"r5 callback factory 100" before)

(** F1c poisoned entry: a head-only let-bound function called under
    [levels] nested 32-iteration loops. The entry analysis overflows
    ([None]); the pass must not emit a factor definition. Deliberately
    never executed. *)
let poisoned_deep u levels =
  let x = varn "ox" u in
  let f = varn "of" (u + 1) in
  let large = add_int (big_spine x 10) (big_spine x 10) in
  let fv = lamn "oa" (u + 2) large in
  let rec nest lvl body =
    if lvl = 0 then body
    else counter_loop (u + 3 + (lvl * 3)) 32 (nest (lvl - 1) body)
  in
  app
    (lamn "ox" u
       (app (lamn "of" (u + 1) (nest levels (app f (int 0)))) fv))
    (int 29)

let test_r5_poisoned_8 _ =
  let before = poisoned_deep 931 8 in
  let after = Opt.factor_repeated_subtrees before in
  assert_equal ~msg:"r5 poisoned 8: no factor definition" 0
    (count_factor 0 after);
  let o3 = Opt.optimize_at_level Cabol_common.Optimization_level.O3 before in
  assert_equal ~msg:"r5 poisoned 8: no factor definition at O3" 0
    (count_factor 0 o3)

let test_r5_poisoned_9 _ =
  let before = poisoned_deep 951 9 in
  let after = Opt.factor_repeated_subtrees before in
  assert_equal ~msg:"r5 poisoned 9: no factor definition" 0
    (count_factor 0 after);
  let o3 = Opt.optimize_at_level Cabol_common.Optimization_level.O3 before in
  assert_equal ~msg:"r5 poisoned 9: no factor definition at O3" 0
    (count_factor 0 o3)

(** Round-7 (R4-F1..F4) regressions: deferred self/helper work fails
    closed, Case-branch closures capturing self/helper escape, the
    helper capture test names the helper, and every loop level charges
    33 contacts (32 iterations plus the terminal contact), nested
    levels multiplying. Each probe runs both routes: the direct pass
    (fee non-rise, value kept) and the paired full-O3 control
    (fee non-rise, value kept). At 100 elements only the value must
    stay equal (a fee rise there is allowed by the policy). *)

(** Closed linear spine duplicate used by the R7 fanout probes: two
    identical closed subtrees, both executing per body contact. *)
let r7_dup_closed =
  add_int (big_spine (int 40) 7) (big_spine (int 40) 7)

(** R4-F1: a recursive Delay passed to a twice-forcing receiver. The
    delay carries [self], so the Z site must refuse (None): the two
    forces make the recursion a tree (127 body contacts at depth 6),
    not one linear call. *)
let r7_delay_fanout u =
  let self = varn "r7dself" (u + 5) in
  let n = varn "r7dn" (u + 6) in
  let th = varn "r7dth" (u + 7) in
  let drv = varn "r7ddrv" (u + 8) in
  let zn = varn "r7dZ" (u + 20) in
  let recur = app self (sub_int n (int 1)) in
  let step =
    lamn "r7dself" (u + 5)
      (lamn "r7dn" (u + 6)
         (U.Force
            (ite3
               (app (app (U.Builtin U.EqualsInteger) n) (int 0))
               (int 0)
               (add_int r7_dup_closed (app drv (U.Delay recur))))))
  in
  let twice =
    lamn "r7dth" (u + 7) (add_int (U.Force th) (U.Force th))
  in
  app
    (lamn "r7ddrv" (u + 8)
       (app
          (lamn "r7dZ" (u + 20) (app (app zn step) (int 6)))
          (z_combinator (u + 30))))
    twice

let test_r7_delay_fanout_refused _ =
  let before = r7_delay_fanout 1000 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r7 delay fanout" before after;
  assert_bool "r7 delay fanout: no factor (deferred self must refuse)"
    (not (has_factor after));
  assert_fee_no_rise ~label:"r7 delay fanout" before after;
  assert_o3_fee_no_rise ~label:"r7 delay fanout" before

(** R4-F2: a Bool Case returning a closure that captures [self],
    passed to a twice-applying receiver. The selected branch value is
    a lambda capturing self: it escapes unless its invocation count
    is proved, so the Z site must refuse. Branch maxima for exclusive
    strict work are kept (the [r6_tree] refusal covers that path). *)
let r7_case_closure_fanout u =
  let self = varn "r7cself" (u + 5) in
  let n = varn "r7cn" (u + 6) in
  let cbk = varn "r7ccbk" (u + 7) in
  let ign1 = varn "r7cign1" (u + 8) in
  let ign2 = varn "r7cign2" (u + 9) in
  let drv = varn "r7cdrv" (u + 10) in
  let zn = varn "r7cZ" (u + 20) in
  let recur = app self (sub_int n (int 1)) in
  let selected =
    U.Case
      ( app (app (U.Builtin U.EqualsInteger) n) (int 1),
        [ lamn "r7cign1" (u + 8) recur; lamn "r7cign2" (u + 9) recur ] )
  in
  ignore (cbk, ign1, ign2);
  let step =
    lamn "r7cself" (u + 5)
      (lamn "r7cn" (u + 6)
         (U.Force
            (ite3
               (app (app (U.Builtin U.EqualsInteger) n) (int 0))
               (int 0)
               (add_int r7_dup_closed (app drv selected)))))
  in
  let twice =
    lamn "r7ccbk" (u + 7)
      (add_int (app cbk (int 0)) (app cbk (int 0)))
  in
  app
    (lamn "r7cdrv" (u + 10)
       (app
          (lamn "r7cZ" (u + 20) (app (app zn step) (int 6)))
          (z_combinator (u + 30))))
    twice

let test_r7_case_closure_fanout_refused _ =
  let before = r7_case_closure_fanout 1020 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r7 case closure fanout" before after;
  assert_bool "r7 case closure fanout: no factor (closure escape must refuse)"
    (not (has_factor after));
  assert_fee_no_rise ~label:"r7 case closure fanout" before after;
  assert_o3_fee_no_rise ~label:"r7 case closure fanout" before

(** R4-F3: a helper capturing [self], itself captured by a closure
    with an unused parameter. The helper-use test must name the
    helper [h] (with shadowing), not the lambda's own parameter:
    [lam ignored. h 0] escapes, so the Z site must refuse. *)
let r7_lambda_fanout u =
  let self = varn "r7lself" (u + 5) in
  let n = varn "r7ln" (u + 6) in
  let cbk = varn "r7lcbk" (u + 7) in
  let helper = varn "r7lhelper" (u + 8) in
  let arg = varn "r7larg" (u + 9) in
  let ignored = varn "r7lignored" (u + 10) in
  let drv = varn "r7ldrv" (u + 11) in
  let zn = varn "r7lZ" (u + 20) in
  let recur = app self (sub_int n (int 1)) in
  let helper_val = lamn "r7larg" (u + 9) recur in
  let inner =
    app drv (lamn "r7lignored" (u + 10) (app helper (int 0)))
  in
  ignore (cbk, arg, ignored);
  let wrapped = app (lamn "r7lhelper" (u + 8) inner) helper_val in
  let step =
    lamn "r7lself" (u + 5)
      (lamn "r7ln" (u + 6)
         (U.Force
            (ite3
               (app (app (U.Builtin U.EqualsInteger) n) (int 0))
               (int 0)
               (add_int r7_dup_closed wrapped))))
  in
  let twice =
    lamn "r7lcbk" (u + 7)
      (add_int (app cbk (int 0)) (app cbk (int 0)))
  in
  app
    (lamn "r7ldrv" (u + 11)
       (app
          (lamn "r7lZ" (u + 20) (app (app zn step) (int 6)))
          (z_combinator (u + 30))))
    twice

let test_r7_lambda_fanout_refused _ =
  let before = r7_lambda_fanout 1040 in
  let after = Opt.factor_repeated_subtrees before in
  assert_same_value ~label:"r7 lambda fanout" before after;
  assert_bool "r7 lambda fanout: no factor (helper capture must refuse)"
    (not (has_factor after));
  assert_fee_no_rise ~label:"r7 lambda fanout" before after;
  assert_o3_fee_no_rise ~label:"r7 lambda fanout" before

(** R4-F4: actual list walks. A 32-element walk evaluates the step
    body 33 times (32 elements plus the empty tail); nested levels
    multiply (33 x 33). The duplicates below are sized at the
    boundary where charging 32 undercounts and raises the fee, while
    33 refuses. *)

let r7_blob size =
  app
    (app
       (U.Builtin U.IndexByteString)
       (U.Constant (U.ByteString (Bytes.make size 'A'))))
    (int 1)

let r7_blob_dup size = add_int (r7_blob size) (r7_blob size)

let r7_blob_open x size =
  app
    (app
       (U.Builtin U.IndexByteString)
       (U.Constant (U.ByteString (Bytes.make size 'A'))))
    x

let r7_blob_dup_open x size =
  add_int (r7_blob_open x size) (r7_blob_open x size)

let r7_zlist u count body =
  let self = varn "r7wself" (u + 5) in
  let xs = varn "r7wxs" (u + 6) in
  let zn = varn "r7wZ" (u + 20) in
  (* Probe shape (R4-F4): [body + if null then 0 else self(tail)] — the
     body runs on the empty tail too, hence 33 contacts for 32
     elements. *)
  let step =
    lamn "r7wself" (u + 5)
      (lamn "r7wxs" (u + 6)
         (add_int body
            (U.Force
               (ite3
                  (app (force1 U.NullList) xs)
                  (int 0)
                  (app self (app (force1 U.TailList) xs))))))
  in
  let items =
    U.Constant
      (U.List (U.TyInteger, List.init count (fun i -> U.Integer (Z.of_int i))))
  in
  ignore (self, xs);
  app (lamn "r7wZ" (u + 20) (app (app zn step) items)) (z_combinator (u + 30))

(** Open variant replicating the R4-F4 probe exactly: the walk closes
    over [x] applied to 1, so the duplicate stays open (its call arg is
    the variable, not a dummy unit) exactly as the reviewer measured
    (paired O3 rises 27.6436 at a 32-charge; a 33-charge refuses). *)
let r7_zlist_open u count size =
  let x = varn "r7wxx" (u + 1) in
  let body = r7_blob_dup_open x size in
  let self = varn "r7wself" (u + 5) in
  let xs = varn "r7wxs" (u + 6) in
  let zn = varn "r7wZ" (u + 20) in
  let step =
    lamn "r7wself" (u + 5)
      (lamn "r7wxs" (u + 6)
         (add_int body
            (U.Force
               (ite3
                  (app (force1 U.NullList) xs)
                  (int 0)
                  (app self (app (force1 U.TailList) xs))))))
  in
  let items =
    U.Constant
      (U.List (U.TyInteger, List.init count (fun i -> U.Integer (Z.of_int i))))
  in
  ignore (self, xs);
  let walk =
    app
      (lamn "r7wZ" (u + 20) (app (app zn step) items))
      (z_combinator (u + 30))
  in
  app (lamn "r7wxx" (u + 1) walk) (int 1)

let test_r7_list32_blob32 _ =
  let before = r7_zlist_open 1060 32 32 in
  let after = Opt.factor_repeated_subtrees before in
  assert_succeeds_int ~label:"r7 list32 blob32 before" 4290 before;
  assert_succeeds_int ~label:"r7 list32 blob32 after" 4290 after;
  assert_same_value ~label:"r7 list32 blob32" before after;
  assert_fee_no_rise ~label:"r7 list32 blob32" before after;
  assert_o3_fee_no_rise ~label:"r7 list32 blob32" before

let test_r7_list100_value _ =
  let before = r7_zlist 1060 100 (r7_blob_dup 32) in
  let after = Opt.factor_repeated_subtrees before in
  assert_succeeds_int ~label:"r7 list100 blob32 before" 13130 before;
  assert_succeeds_int ~label:"r7 list100 blob32 after" 13130 after;
  assert_same_value ~label:"r7 list100 blob32" before after;
  ignore (assert_o3_same_value ~label:"r7 list100 blob32" before)

let r7_nested_lists u =
  let inner = r7_zlist (u + 40) 32 (r7_blob_dup 970) in
  let self = varn "r7nself" (u + 5) in
  let xs = varn "r7nxs" (u + 6) in
  let zn = varn "r7nZ" (u + 20) in
  (* Outer walk shares the probe shape: [inner + if null then 0 else
     self(tail)] so the inner walk runs on the empty tail too. *)
  let step =
    lamn "r7nself" (u + 5)
      (lamn "r7nxs" (u + 6)
         (add_int inner
            (U.Force
               (ite3
                  (app (force1 U.NullList) xs)
                  (int 0)
                  (app self (app (force1 U.TailList) xs))))))
  in
  let items =
    U.Constant
      (U.List (U.TyInteger, List.init 32 (fun i -> U.Integer (Z.of_int i))))
  in
  ignore (self, xs);
  app (lamn "r7nZ" (u + 20) (app (app zn step) items)) (z_combinator (u + 30))

let test_r7_nested_lists_refused _ =
  let before = r7_nested_lists 1080 in
  let after = Opt.factor_repeated_subtrees before in
  assert_succeeds_int ~label:"r7 nested lists before" 141570 before;
  assert_succeeds_int ~label:"r7 nested lists after" 141570 after;
  assert_same_value ~label:"r7 nested lists" before after;
  assert_fee_no_rise ~label:"r7 nested lists" before after;
  assert_o3_fee_no_rise ~label:"r7 nested lists" before

(** Round-7 policy model: 32 iterations per loop level, 33 contacts
    per evaluation of a Z site (32 plus the terminal contact), nested
    levels multiplying. *)
let test_r7_policy_contacts _ =
  assert_equal ~msg:"policy loop iterations" 32 Opt.factor_typical_loop_iterations;
  assert_equal ~msg:"policy loop contacts (32+terminal)" 33 Opt.factor_loop_contacts

(** Round-4 policy model: the measured per-call steps (3k for
    k = 1..8), the once-charged 3-step definition binding, and the
    N = 32 loop level. *)
let test_r4_policy_constants _ =
  assert_equal ~msg:"policy loop iterations" 32
    Opt.factor_typical_loop_iterations;
  List.iter
    (fun k ->
      assert_equal ~msg:(Printf.sprintf "steps per call k=%d" k) (3 * k)
        (Opt.factor_steps_per_call k))
    [ 1; 2; 3; 4; 5; 6; 7; 8 ];
  List.iter
    (fun k ->
      assert_equal ~msg:(Printf.sprintf "binding steps k=%d" k) 3
        (Opt.factor_defn_binding_steps k))
    [ 0; 1; 4 ];
  let price = Opt.factor_lovelace_per_cek_step in
  assert_bool
    (Printf.sprintf "lovelace per step = 6.9236, got %f" price)
    (abs_float (price -. 6.9236) < 1e-9)

(** Round-2 free-variable parameterization: occurrences that differ
    only in which free variables they use share one helper, with each
    call passing its own variables positionally. The factored helper
    must be semantically equal at every call site (same reference
    value, same pluc verdict); near-misses — a different free-variable
    structure, a lazy head — never group, and same-text/different-
    unique occurrences keep their own variables. *)

(** Argument terms of each topmost call of [f], in application order
    (a call wrapped in its occurrence location counts once; its
    arguments are variables by construction). *)
let factor_call_args f term =
  let rec spine_args = function
    | U.Apply (g, x) ->
        let head, args = spine_args g in
        (head, x :: args)
    | U.TLocated (_, t) -> spine_args t
    | t -> (t, [])
  in
  let strip_loc = function U.TLocated (_, t) -> t | t -> t in
  let rec go acc t =
    let head, args = spine_args t in
    match head with
    | U.Var name when name = f -> List.rev args :: acc
    | _ -> (
        match t with
        | U.TLocated (_, inner) -> go acc inner
        | U.Apply (g, x) -> go (go acc g) x
        | U.Lambda (_, body) -> go acc body
        | U.Force t | U.Delay t -> go acc t
        | U.Case (s, bs) -> List.fold_left go (go acc s) bs
        | _ -> acc)
  in
  List.map (List.map strip_loc) (go [] term)

let var_names args =
  List.map
    (function
      | U.Var (U.Name (s, u)) -> (s, u)
      | _ -> assert_failure "factor call argument is not a variable")
    args

(* Positive: the same open shape over two different free variables
   becomes one one-parameter definition; each call passes its own
   variable. With [x = 10] (166) and [y = 20] (746): 912. *)
let test_r8_different_vars_factored _ =
  let x = varn "x" 7 in
  let y = varn "y" 8 in
  let loc = Cabol_common.Ast.dummy_loc in
  let occ1 = U.TLocated (loc, big_open x) in
  let occ2 = U.TLocated (loc, big_open y) in
  let term =
    app
      (app
         (lamn "x" 7 (lamn "y" 8 (add_int occ1 occ2)))
         (int 10))
      (int 20)
  in
  let rw = Opt.factor_repeated_subtrees term in
  assert_bool "different vars: term must change" (rw <> term);
  assert_equal ~msg:"different vars: exactly one shared definition" 1
    (count_factor 0 rw);
  let f = factor_name rw in
  let argss = factor_call_args f rw in
  assert_equal ~msg:"different vars: two calls" 2 (List.length argss);
  let got = List.sort compare (List.map var_names argss) in
  assert_equal ~msg:"different vars: each call passes its own variable"
    ([ [ ("x", 7) ]; [ ("y", 8) ] ])
    got;
  assert_succeeds_int ~label:"different vars" 912 term;
  assert_succeeds_int ~label:"different vars factored" 912 rw;
  assert_same_value ~label:"different vars" term rw;
  assert_no_flop ~label:"different vars" term rw

(* Positional soundness: [H x y] and [H y x] share one helper; the
   calls pass the variables in slot order, so the swapped call still
   computes [H y x]. The subtraction keeps the order observable:
   [H 10 20 - H 20 10 = 406 - 306 = 100]. A key that conflates the
   positions (or an extraction in a different order) swaps both calls
   and yields -100 instead. *)
let test_r8_swapped_vars_factored _ =
  let h a b =
    add_int
      (mul_int (add_int a (int 1)) (sub_int b (int 2)))
      (mul_int (add_int a (int 3)) (sub_int b (int 4)))
  in
  let x = varn "x" 7 in
  let y = varn "y" 8 in
  let occ1 = h x y in
  let occ2 = h y x in
  let term =
    app
      (app
         (lamn "x" 7 (lamn "y" 8 (sub_int occ1 occ2)))
         (int 10))
      (int 20)
  in
  let rw = Opt.factor_repeated_subtrees term in
  assert_bool "swapped vars: term must change" (rw <> term);
  assert_equal ~msg:"swapped vars: exactly one shared definition" 1
    (count_factor 0 rw);
  let f = factor_name rw in
  let argss = factor_call_args f rw in
  assert_equal ~msg:"swapped vars: two calls" 2 (List.length argss);
  let got = List.sort compare (List.map var_names argss) in
  assert_equal ~msg:"swapped vars: positional arguments"
    ([ [ ("x", 7); ("y", 8) ]; [ ("y", 8); ("x", 7) ] ])
    got;
  assert_succeeds_int ~label:"swapped vars" 100 term;
  assert_succeeds_int ~label:"swapped vars factored" 100 rw;
  assert_same_value ~label:"swapped vars" term rw;
  assert_no_flop ~label:"swapped vars" term rw

(* Near-miss: a different free-variable structure never groups.
   [S1] is open over [x] only, [S2] over [x] and [y]; the shared
   sub-pieces are trivial leaves, so nothing may factor. Values:
   [S1 10 = 166], [S2 10 20 = 406]: sum 572. *)
let test_r8_var_structure_no_merge _ =
  let x = varn "x" 7 in
  let y = varn "y" 8 in
  let s1 =
    add_int
      (mul_int (add_int x (int 1)) (sub_int x (int 2)))
      (mul_int (add_int x (int 3)) (sub_int x (int 4)))
  in
  let s2 =
    add_int
      (mul_int (add_int x (int 1)) (sub_int y (int 2)))
      (mul_int (add_int x (int 3)) (sub_int y (int 4)))
  in
  let term =
    app
      (app (lamn "x" 7 (lamn "y" 8 (add_int s1 s2))) (int 10))
      (int 20)
  in
  let rw = Opt.factor_repeated_subtrees term in
  assert_bool "var structure: no factoring may fire" (rw = term);
  assert_succeeds_int ~label:"var structure" 572 term;
  assert_succeeds_int ~label:"var structure unchanged" 572 rw;
  assert_same_value ~label:"var structure" term rw;
  assert_no_flop ~label:"var structure" term rw

(* Same text, different uniques: grouping [H xs_1] with [H xs_2]
   stays sound because each call passes its own variable — the
   failing occurrence still fails and the succeeding one still
   succeeds (the text-only comparison of an earlier lane turned
   failures into successes by substituting the wrong variable).
   [xs_1 = []] fails, [xs_2 = [7]] gives [7 + 8 * 5 = 47]. *)
let test_r8_same_text_no_capture _ =
  let h v =
    add_int (head_of v)
      (mul_int (add_int (head_of v) (int 1)) (sub_int (head_of v) (int 2)))
  in
  let xs1 = varn "xs" 1 in
  let xs2 = varn "xs" 2 in
  let term =
    app
      (app
         (lamn "xs" 1
            (lamn "xs" 2 (add_int (h xs1) (h xs2))))
         nil_int)
      (cons_int (int 7) nil_int)
  in
  let rw = Opt.factor_repeated_subtrees term in
  assert_bool "same text: term must change" (rw <> term);
  assert_equal ~msg:"same text: exactly one shared definition" 1
    (count_factor 0 rw);
  let f = factor_name rw in
  let argss = factor_call_args f rw in
  assert_equal ~msg:"same text: two calls" 2 (List.length argss);
  let got = List.sort compare (List.map var_names argss) in
  assert_equal ~msg:"same text: each call passes its own variable"
    ([ [ ("xs", 1) ]; [ ("xs", 2) ] ])
    got;
  assert_fails ~label:"same text: original fails" term;
  assert_fails ~label:"same text: factored still fails" rw;
  assert_same_value ~label:"same text" term rw;
  assert_no_flip ~label:"same text" term rw

(* Near-miss: Delay-headed duplicates never merge at the top, but
   their inner bodies — open over different variables — still factor
   through one helper, with each call staying under its own delay.
   [True] selects [big_open 10 = 166]. *)
let test_r8_lazy_different_vars _ =
  let x = varn "x" 7 in
  let y = varn "y" 8 in
  let term =
    app
      (app
         (lamn "x" 7
            (lamn "y" 8
               (U.Force
                  (ite3 (U.Constant (U.Bool true)) (big_open x)
                     (big_open y)))))
         (int 10))
      (int 20)
  in
  let rw = Opt.factor_repeated_subtrees term in
  assert_bool "lazy different vars: term must change" (rw <> term);
  assert_bool "lazy different vars: shared definition present"
    (has_factor rw);
  let f = factor_name rw in
  let calls = factor_calls_delay_flag f rw in
  assert_equal ~msg:"lazy different vars: two calls" 2 (List.length calls);
  List.iter
    (fun (under_delay, _) ->
      assert_bool "lazy different vars: call stays under its delay"
        under_delay)
    calls;
  assert_succeeds_int ~label:"lazy different vars" 166 term;
  assert_succeeds_int ~label:"lazy different vars factored" 166 rw;
  assert_same_value ~label:"lazy different vars" term rw;
  assert_no_flop ~label:"lazy different vars" term rw

(* B1 (round-3 review): parameter slots are a separate key
   constructor, never a program name. The forced [headList] prelude
   binding is named [("factor_free", 0)]; under the old name-based
   slot markers the first free variable's slot equaled that literal
   prelude reference, so [H (p x)] and [H (h p)] shared one key with
   one slot each and the rewrite fed [headList] a function (reference
   [Failure], pluc exit 6) instead of [1998056]. [H 7 = 70],
   [H 1000 = 1997986]: total 1998056. *)
let test_slot_prelude_no_collision _ =
  let p = varn "factor_free" 0 in
  let x = varn "x" 1 in
  let occ1 = big_open (app p x) in
  let occ2 = big_open (app (varn "y" 2) p) in
  let body =
    app
      (app
         (lamn "x" 1 (lamn "y" 2 (add_int occ1 occ2)))
         (cons_int (int 7) nil_int))
      (lamn "h" 3 (int 1000))
  in
  let term = app (lamn "factor_free" 0 body) (force1 U.HeadList) in
  let rw = Opt.factor_repeated_subtrees term in
  assert_succeeds_int ~label:"slot/prelude collision: raw" 1998056 term;
  assert_succeeds_int ~label:"slot/prelude collision: factored" 1998056 rw;
  assert_same_value ~label:"slot/prelude collision" term rw;
  assert_no_flop ~label:"slot/prelude collision" term rw

(** Round-4 review r2 (BLOCKING) helpers: mixed named/indexed inputs.
    [db_to_named] is the faithful index-to-name rendering the
    reviewer's probe uses for pluc (the reference evaluator runs the
    indexed AST directly; [textual_name] would emit [!2], which pluc
    rejects). *)
let db_to_named term =
  let next = ref 800000 in
  let rec go stack = function
    | U.Var (U.DeBruijn i) -> U.Var (List.nth stack i)
    | U.Lambda (name, body) -> (
        match name with
        | U.Name _ -> U.Lambda (name, go (name :: stack) body)
        | U.DeBruijn _ ->
            incr next;
            let fresh = U.Name ("db_binder", !next) in
            U.Lambda (fresh, go (fresh :: stack) body))
    | U.Apply (f, x) -> U.Apply (go stack f, go stack x)
    | U.Delay t -> U.Delay (go stack t)
    | U.Force t -> U.Force (go stack t)
    | U.Case (s, bs) -> U.Case (go stack s, List.map (go stack) bs)
    | U.TLocated (loc, t) -> U.TLocated (loc, go stack t)
    | t -> t
  in
  go [] term

(** pluc must accept both raw and optimized under the faithful
    rendering: the rewrite keeps the accept. *)
let assert_no_flop_named ~label before after =
  if pluc_on_path () then (
    let rc_before = pluc_exit ~label:(label ^ " before") (db_to_named before) in
    let rc_after = pluc_exit ~label:(label ^ " after") (db_to_named after) in
    assert_equal ~msg:(label ^ ": pluc rc before") 0 rc_before;
    assert_equal ~msg:(label ^ ": pluc rc after") 0 rc_after)
  else skip_if true "pluc not on PATH"

(* R9 (round-4 review r2, BLOCKING): helper insertion must not change
   what a de Bruijn reference denotes. [let p = force headList in
   let x = 10 in let y = 20 in H(x) + H(y) + DB(2)([7])] with
   [H z = ((z+1)*(z-2)) + ((z+3)*(z-4))]: before factoring [DB(2)]
   denotes the prelude [p]; inserting the [factor] helper between [p]
   and [x] rebinds it to the helper (reference [Failure], pluc exit 6
   instead of [Success(919)] / exit 0). The candidates are named-only
   so the candidate guard does not see this; the pass refuses any core
   mentioning a de Bruijn name and returns the input unchanged:
   [H 10 = 166], [H 20 = 746], [head [7] = 7]: total 919. *)
let test_debruijn_prelude_refused _ =
  let x = varn "x" 10 in
  let y = varn "y" 20 in
  let body =
    add_int (add_int (big_open x) (big_open y))
      (app (U.Var (U.DeBruijn 2)) (cons_int (int 7) nil_int))
  in
  let term =
    app
      (lamn "p" 100
         (app (app (lamn "x" 10 (lamn "y" 20 body)) (int 10)) (int 20)))
      (force1 U.HeadList)
  in
  let rw = Opt.factor_repeated_subtrees term in
  assert_bool "debruijn prelude: no factoring may fire (refusal)" (rw = term);
  assert_succeeds_int ~label:"debruijn prelude: raw" 919 term;
  assert_succeeds_int ~label:"debruijn prelude: optimized" 919 rw;
  assert_same_value ~label:"debruijn prelude" term rw;
  assert_no_flop_named ~label:"debruijn prelude" term rw

(* R9 pre-existing variant: [H(x) + H(x) + DB(2)([7])] groups by exact
   free-name identity too, so the round-2 (base) grouping factors it:
   under [CABOL_DEBUG_UPLC_DISABLE=factorfree] (which reproduces the
   base grouping) the unfixed pass fails the same way. The refusal
   covers that path as well (same entry guard, mode-independent):
   [2 * H 10 + head [7] = 332 + 7 = 339]. *)
let test_debruijn_base_groupable_refused _ =
  let x = varn "x" 10 in
  let body =
    add_int (add_int (big_open x) (big_open x))
      (app (U.Var (U.DeBruijn 2)) (cons_int (int 7) nil_int))
  in
  let term =
    app
      (lamn "p" 100
         (app (app (lamn "x" 10 (lamn "y" 20 body)) (int 10)) (int 20)))
      (force1 U.HeadList)
  in
  let rw = Opt.factor_repeated_subtrees term in
  assert_bool "debruijn base-groupable: no factoring may fire (refusal)"
    (rw = term);
  assert_succeeds_int ~label:"debruijn base-groupable: raw" 339 term;
  assert_succeeds_int ~label:"debruijn base-groupable: optimized" 339 rw;
  assert_same_value ~label:"debruijn base-groupable" term rw;
  assert_no_flop_named ~label:"debruijn base-groupable" term rw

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
         "R4 sequential wrapper refused (escaping continuation)"
         >:: test_sequential_wrapper_factored;
         "R4 fixpoint-passed loop factors, fee kept"
         >:: test_fixpoint_passed_loop_refused;
         "R4 hot-loop counter body not factored"
         >:: test_hotloop_policy_refused;
         "R4 forced-thunk loop at 32 keeps fee, value kept"
         >:: test_r4_thunk_loop_32;
         "R4 forced-thunk loop at 100 keeps value"
         >:: test_r4_thunk_loop_100;
         "R4 nested 32x32 thunk loop keeps fee, value kept"
         >:: test_r4_nested_thunk_32;
         "R4 nested 100x100 thunk loop keeps value"
         >:: test_r4_nested_thunk_100;
         "R4 forwarded continuation at 32 keeps fee, value kept"
         >:: test_r4_forwarded_kont_32;
         "R4 forwarded continuation at 100 keeps value"
         >:: test_r4_forwarded_kont_100;
         "R4 eager-let continuation at 32 keeps fee, value kept"
         >:: test_r4_eager_let_kont_32;
         "R4 eager-let continuation at 100 keeps value"
         >:: test_r4_eager_let_kont_100;
         "R4 3-parameter call guard keeps fee, value kept"
         >:: test_r4_call_guard_3;
         "R4 4-parameter call guard keeps fee, value kept"
         >:: test_r4_call_guard_4;
         "R5 alias-thunk loop at 32 keeps fee, value kept"
         >:: test_r5_alias_32;
         "R5 alias-thunk loop at 100 keeps value" >:: test_r5_alias_100;
         "R5 nested 32x32 alias loop keeps fee, value kept"
         >:: test_r5_alias_nested_32;
         "R5 nested 100x100 alias loop keeps value"
         >:: test_r5_alias_nested_100;
         "R5 conditional-routed alias at 32 keeps fee, value kept"
         >:: test_r5_alias_branch_32;
         "R5 conditional-routed alias at 100 keeps value"
         >:: test_r5_alias_branch_100;
         "R5 case-routed alias at 32 keeps fee, value kept"
         >:: test_r5_alias_case_32;
         "R5 case-routed alias at 100 keeps value" >:: test_r5_alias_case_100;
         "R5 forwarded alias at 32 keeps fee, value kept"
         >:: test_r5_alias_forward_32;
         "R5 forwarded alias at 100 keeps value" >:: test_r5_alias_forward_100;
         "R5 Church-pair alias at 32 keeps fee, value kept"
         >:: test_r5_alias_church_32;
         "R5 Church-pair alias at 100 keeps value" >:: test_r5_alias_church_100;
         "R5 Z-loop alias at 32 keeps fee, value kept" >:: test_r5_alias_z_32;
         "R5 Z-loop alias at 100 keeps value" >:: test_r5_alias_z_100;
         "R5 callback-twice depth 8 at 32 keeps fee, value kept"
         >:: test_r5_callback_twice_8_32;
         "R5 callback-twice depth 8 at 100 keeps value"
         >:: test_r5_callback_twice_8_100;
         "R5 callback-twice depth 10 at 32 keeps fee, value kept"
         >:: test_r5_callback_twice_10_32;
         "R5 callback-twice depth 10 at 100 keeps value"
         >:: test_r5_callback_twice_10_100;
         "R5 directly passed callback at 32 keeps fee, value kept"
         >:: test_r5_callback_direct_32;
         "R5 directly passed callback at 100 keeps value"
         >:: test_r5_callback_direct_100;
         "R5 let-stored callback at 32 keeps fee, value kept"
         >:: test_r5_callback_stored_32;
         "R5 let-stored callback at 100 keeps value"
         >:: test_r5_callback_stored_100;
         "R5 factory callback at 32 keeps fee, value kept"
         >:: test_r5_callback_factory_32;
         "R5 factory callback at 100 keeps value"
         >:: test_r5_callback_factory_100;
         "R6 let-bound Z linear step factors, fee falls, value kept"
         >:: test_r6_letbound_z_32;
         "R6 let-bound Z at 100 keeps value" >:: test_r6_letbound_z_100;
         "R6 nested Z 32x32 factors, fee falls, value kept"
         >:: test_r6_nested_z_32;
         "R6 nested Z at 100 keeps value" >:: test_r6_nested_z_100;
         "R6 nested medium dup refuses (charge multiplies)"
         >:: test_r6_nested_medium_refused;
         "R6 tree-recursive step refused, fee kept, value kept"
         >:: test_r6_tree_refused;
         "R6 self-as-argument escape refused, fee kept, value kept"
         >:: test_r6_escape_arg_refused;
         "R6 self-in-pair escape refused, fee kept, value kept"
         >:: test_r6_escape_pair_refused;
         "R6 self-returned escape refused, fee kept, value kept"
         >:: test_r6_escape_return_refused;
         "R6 Z-itself-escaping refused, fee kept, value kept"
         >:: test_r6_z_escape_refused;
         "R6 captured callback twice per iteration bounded, fee falls"
         >:: test_r6_callback_twice_32;
         "R6 captured callback twice at 100 keeps value"
         >:: test_r6_callback_twice_100;
         "R6 renamed inline combinator recognized, fee falls"
         >:: test_r6_alt_name_32;
         "R6 renamed inline combinator at 100 keeps value"
         >:: test_r6_alt_name_100;
         "R6 non-fixpoint Z treated as callee, fee falls"
         >:: test_r6_nonfix_z;
         "R7 delay-fanout-6 refused, fee kept, value kept"
         >:: test_r7_delay_fanout_refused;
         "R7 case-closure-fanout-6 refused, fee kept, value kept"
         >:: test_r7_case_closure_fanout_refused;
         "R7 lambda-fanout-6 refused, fee kept, value kept"
         >:: test_r7_lambda_fanout_refused;
         "R7 list32-blob32 no fee rise, value 4290"
         >:: test_r7_list32_blob32;
         "R7 list100-blob32 keeps value 13130" >:: test_r7_list100_value;
         "R7 nested-lists32-blob970 no fee rise, value kept"
         >:: test_r7_nested_lists_refused;
         "R7 policy contacts 33 per 32-iteration level"
         >:: test_r7_policy_contacts;
         "R5 poisoned 8-level entry emits no factor" >:: test_r5_poisoned_8;
         "R5 poisoned 9-level entry emits no factor" >:: test_r5_poisoned_9;
         "R4 policy model constants (3k steps, 3 binding, N = 32)"
         >:: test_r4_policy_constants;
         "F2 small-list duplicate does not grow" >:: test_small_list_no_growth;
         "F3 prelude shadowing refused, value kept" >:: test_prelude_shadow_refused;
         "F4 factoring names avoid input factor_0" >:: test_factor_name_collision;
         "R8 same shape over different free vars shares one helper"
         >:: test_r8_different_vars_factored;
         "R8 swapped free vars share one helper positionally"
         >:: test_r8_swapped_vars_factored;
         "R8 different free-variable structure never groups"
         >:: test_r8_var_structure_no_merge;
         "R8 same text different uniques keep their own variables"
         >:: test_r8_same_text_no_capture;
         "R8 delay-headed duplicates over different vars stay lazy"
         >:: test_r8_lazy_different_vars;
         "B1 slot-named prelude binding never equals a parameter slot"
         >:: test_slot_prelude_no_collision;
         "R9 debruijn reference across the prelude refuses to factor"
         >:: test_debruijn_prelude_refused;
         "R9 debruijn base-groupable variant refuses to factor"
         >:: test_debruijn_base_groupable_refused;
       ]

let () = run_test_tt_main suite
