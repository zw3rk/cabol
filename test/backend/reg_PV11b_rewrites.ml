(** PV11b rewrite regressions (pluc-backed, not only the reference
    evaluator).

    The O3-only rewrites in [Cabol_uplc.Optimize]
    ([pair_destructure_to_case], [nulltest_to_list_case], plus the
    type-judgement extension of the [ifthenelse_to_case] guard) must
    preserve every program's verdict:

    - positive: the rewrite fires (both projection builtins disappear,
      a [Case] appears at the binder), the reference evaluator returns
      the same value before and after, and pluc exits 0 before and
      after;
    - negative: no rewrite for a single unconditional projection, for
      conditional-only projections (delays, lambdas, case branches),
      for an unknown-type argument, a shadowed binding, a bare lambda
      parameter, a known non-pair argument, wrong force counts, a
      non-variable list scrutinee, or a wrong branch count; equal
      failures before/after (empty list, wrong types) are checked
      through pluc and the reference evaluator.
    One unconditional projection plus one conditional projection does
    rewrite (the measured extension: the strict two-unconditional
    threshold fires nowhere on the corpus), and a pair case keeps the
    list rewrite applicable to reads through its binders.

    Programs fed to pluc use only integer/unit constants and builtin
    applications: the production pretty-printer wraps nested constants
    ([(con (pair integer integer) ((con integer 3), (con integer
    4)))]) which pluc 0.2.0 rejects (it wants bare [(3, 4)] literals).
    Skipped when pluc is not on PATH. *)

open OUnit2
open Cabol_backend

module U = Cabol_uplc.Uplc_ast
module Opt = Cabol_uplc.Optimize
module Pluc = Cabol_backend.Pluc_process

let pluc_on_path () = Sys.command "command -v pluc >/dev/null 2>&1" = 0

let pp_closed_program term =
  Format.asprintf "%a@." Cabol_uplc.Uplc_pp.pp_program
    (U.mk_program ~version:(1, 1, 0) term)

let pluc_exit ~label term args =
  match
    Pluc.with_temp_files ~prefix:"pv11b_rw_" (fun input _output ->
        match Pluc.try_write_text input (pp_closed_program term) with
        | Error message -> Error message
        | Ok () -> (
            let argv =
              Array.of_list
                ("pluc" :: "--costs-stdout" :: input
                :: List.concat_map (fun a -> [ "--arg"; a ]) args)
            in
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

let mk_program term = U.mk_program ~version:(1, 1, 0) term

let rec has_case = function
  | U.Case _ -> true
  | U.Apply (f, x) -> has_case f || has_case x
  | U.Force t | U.Delay t -> has_case t
  | U.Lambda (_, b) -> has_case b
  | U.TLocated (_, t) -> has_case t
  | _ -> false

let rec has_builtin b = function
  | U.Builtin b' -> b = b'
  | U.Apply (f, x) -> has_builtin b f || has_builtin b x
  | U.Force t | U.Delay t -> has_builtin b t
  | U.Lambda (_, body) -> has_builtin b body
  | U.Case (s, bs) -> has_builtin b s || List.exists (has_builtin b) bs
  | U.TLocated (_, t) -> has_builtin b t
  | _ -> false

let rec count_builtin b = function
  | U.Builtin b' -> if b = b' then 1 else 0
  | U.Apply (f, x) -> count_builtin b f + count_builtin b x
  | U.Force t | U.Delay t -> count_builtin b t
  | U.Lambda (_, body) -> count_builtin b body
  | U.Case (s, bs) ->
      count_builtin b s + List.fold_left ( + ) 0 (List.map (count_builtin b) bs)
  | U.TLocated (_, t) -> count_builtin b t
  | _ -> 0

(** pluc must fail both before and after the rewrite: a failure
    turning into a success would be the unsound flip. *)
let assert_no_flip ~label before after args =
  if pluc_on_path () then (
    let rc_before = pluc_exit ~label:(label ^ " before") before args in
    let rc_after = pluc_exit ~label:(label ^ " after") after args in
    assert_bool
      (Printf.sprintf "%s: pluc must fail before (rc=%d)" label rc_before)
      (rc_before <> 0);
    assert_bool
      (Printf.sprintf "%s: pluc must still fail after (rc=%d)" label rc_after)
      (rc_after <> 0))
  else skip_if true "pluc not on PATH"

(** pluc must succeed both before and after: the rewrite keeps the
    accept. *)
let assert_no_flop ~label before after args =
  if pluc_on_path () then (
    let rc_before = pluc_exit ~label:(label ^ " before") before args in
    let rc_after = pluc_exit ~label:(label ^ " after") after args in
    assert_equal ~msg:(label ^ ": pluc rc before") 0 rc_before;
    assert_equal ~msg:(label ^ ": pluc rc after") 0 rc_after)
  else skip_if true "pluc not on PATH"

(** Same verdict and, for constants, the same value. Thunk and
    closure results (delays, lambdas) only promise the same verdict —
    their environments are an evaluator detail, and pluc's exit code
    (checked alongside wherever evaluation matters) pins the accept. *)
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

(* Term builders (all pluc-parseable through the production printer). *)

let int n = U.Constant (U.Integer (Z.of_int n))
let force1 b = U.Force (U.Builtin b)
let force2 b = U.Force (U.Force (U.Builtin b))
let app head arg = U.Apply (head, arg)
let var s = U.Var (U.Name (s, 0))
let lam s body = U.Lambda (U.Name (s, 0), body)

let idata n = app (U.Builtin U.IData) (int n)
let pair_of a b = app (app (U.Builtin U.MkPairData) a) b
let fst_of t = app (force2 U.FstPair) t
let snd_of t = app (force2 U.SndPair) t
let null_of t = app (force1 U.NullList) t
let head_of t = app (force1 U.HeadList) t
let tail_of t = app (force1 U.TailList) t
(* [MkNilData] is monomorphic: a bare head, no force. (An over-forced
   head fails in pluc and the judgement stays unknown — this exact
   mistake in an early draft of these fixtures caught both.) *)
let nil_data = app (U.Builtin U.MkNilData) (U.Constant U.Unit)
let cons h t = app (app (force1 U.MkCons) h) t
let ite cond t e = app (app (app (force1 U.IfThenElse) cond) t) e

(* Pair positives: a beta redex over a known pair whose body projects
   the variable at least twice at unconditional positions. The bodies
   below cons both components onto [nil_data], so every projection
   reads [Data] from a [(Data, Data)] pair and both sides evaluate to
   a proper [List Data]. *)

let cons_fst_snd p = cons (fst_of (var p)) (cons (snd_of (var p)) nil_data)

let test_pair_mixed _ =
  let term =
    app (lam "p" (cons_fst_snd "p")) (pair_of (idata 3) (idata 4))
  in
  let rw = Opt.pair_destructure_to_case term in
  assert_bool "mixed projections rewrite to a binder case" (has_case rw);
  assert_bool "fstPair builtin is gone" (not (has_builtin U.FstPair rw));
  assert_bool "sndPair builtin is gone" (not (has_builtin U.SndPair rw));
  (match rw with
  | U.Apply (U.Lambda _, _) -> ()
  | _ -> assert_failure "destructured redex keeps its redex shape");
  assert_same_value ~label:"mixed projections" term rw;
  assert_no_flop ~label:"mixed projections" term rw []

let test_pair_two_fst _ =
  let term =
    app
      (lam "p" (cons (fst_of (var "p")) (cons (fst_of (var "p")) nil_data)))
      (pair_of (idata 7) (idata 4))
  in
  let rw = Opt.pair_destructure_to_case term in
  assert_bool "two fstPair projections rewrite" (has_case rw);
  assert_bool "fstPair builtin is gone" (not (has_builtin U.FstPair rw));
  assert_same_value ~label:"two fstPair" term rw;
  assert_no_flop ~label:"two fstPair" term rw []

(* Pair negatives: threshold, positions, unknown, shadowed, parameter,
   wrong type, forces. *)

let test_pair_single_projection _ =
  (* One inline case per call site loses on size: a lone projection
     must stay a builtin call. *)
  let term =
    app (lam "p" (fst_of (var "p"))) (pair_of (idata 3) (idata 4))
  in
  let rw = Opt.pair_destructure_to_case term in
  assert_bool "single projection: no case may appear" (not (has_case rw));
  assert_bool "single projection: builtin stays" (has_builtin U.FstPair rw);
  assert_same_value ~label:"single projection" term rw;
  assert_no_flop ~label:"single projection" term rw []

let test_pair_delayed_projections _ =
  (* Both projections sit under delays that never run: hoisting a case
     to the binder would run it on paths that never projected. The
     body still evaluates to 0 on both sides. *)
  let term =
    app
      (lam "p"
         (app
            (lam "u"
               (app (lam "v" (int 0)) (U.Delay (snd_of (var "p")))))
            (U.Delay (fst_of (var "p")))))
      (pair_of (idata 3) (idata 4))
  in
  let rw = Opt.pair_destructure_to_case term in
  assert_bool "delayed projections: no case may appear" (not (has_case rw));
  assert_same_value ~label:"delayed projections" term rw;
  assert_no_flop ~label:"delayed projections" term rw []

let test_pair_lambda_projections _ =
  (* Both projections sit under a lambda body: the position may not
     run, even though this instance does (the lambda is applied), so
     the threshold stays dark. Both sides evaluate to [3, 4]. *)
  let term =
    app
      (lam "p" (app (lam "q" (cons_fst_snd "p")) (int 0)))
      (pair_of (idata 3) (idata 4))
  in
  let rw = Opt.pair_destructure_to_case term in
  assert_bool "lambda projections: no case may appear" (not (has_case rw));
  assert_same_value ~label:"lambda projections" term rw;
  assert_no_flop ~label:"lambda projections" term rw []

let test_pair_one_uncond_one_cond _ =
  (* One unconditional projection plus one under an unforced delay:
     the measured extension admits two total with one unconditional
     (the strict rule fires nowhere on the corpus). Both sides
     evaluate to [3]. *)
  let term =
    app
      (lam "p"
         (app
            (app (force1 U.MkCons) (fst_of (var "p")))
            (app (lam "u" nil_data) (U.Delay (snd_of (var "p"))))))
      (pair_of (idata 3) (idata 4))
  in
  let rw = Opt.pair_destructure_to_case term in
  assert_bool "1 uncond + 1 cond: binder case appears" (has_case rw);
  assert_bool "1 uncond + 1 cond: fstPair is gone"
    (not (has_builtin U.FstPair rw));
  assert_bool "1 uncond + 1 cond: sndPair is gone"
    (not (has_builtin U.SndPair rw));
  assert_same_value ~label:"1 uncond + 1 cond" term rw;
  assert_no_flop ~label:"1 uncond + 1 cond" term rw []

(* Pair through list: after destructuring, the nested redex argument
   is the case binder [b], and the traversal still knows its
   component type — so the nullList test on it keeps rewriting. *)

let constr_data tag fields =
  app (app (U.Builtin U.ConstrData) (int tag)) fields

let test_pair_then_list _ =
  (* [E : Pair(Integer, List Data)] via [unConstrData]; the body
     conses the tag (read unconditionally) onto nil and tucks the
     field extraction under a delay that never runs. Both sides
     evaluate to [[Data 5]]. *)
  let e =
    app (U.Builtin U.UnConstrData)
      (constr_data 5 (cons (idata 7) nil_data))
  in
  let inner_body =
    U.Force
      (U.Case
         ( null_of (var "fields"),
           [ U.Delay (head_of (var "fields")); U.Delay (int 0) ] ))
  in
  let inner = app (lam "fields" inner_body) (snd_of (var "p")) in
  let term =
    app
      (lam "p"
         (app
            (app (force1 U.MkCons)
               (app (U.Builtin U.IData) (fst_of (var "p"))))
            (app (lam "u" nil_data) (U.Delay inner))))
      e
  in
  let after_pair = Opt.pair_destructure_to_case term in
  assert_bool "pair step: binder case appears" (has_case after_pair);
  assert_bool "pair step: projections are gone"
    (not (has_builtin U.FstPair after_pair || has_builtin U.SndPair after_pair));
  assert_same_value ~label:"pair step" term after_pair;
  assert_no_flop ~label:"pair step" term after_pair [];
  let after_both = Opt.nulltest_to_list_case after_pair in
  assert_bool "list step: nullList is gone"
    (not (has_builtin U.NullList after_both));
  assert_bool "list step: headList-on-fields is gone"
    (not (has_builtin U.HeadList after_both));
  assert_same_value ~label:"pair then list" term after_both;
  assert_no_flop ~label:"pair then list" term after_both []

let test_pair_both_branches _ =
  (* One projection in each branch of a case: the extension the order
     leaves to measurement, pinned dark. The condition holds, so both
     sides force the second delay to the [sndPair] value. *)
  let cond = app (app (U.Builtin U.LessThanInteger) (int 1)) (int 2) in
  let term =
    app
      (lam "p"
         (U.Force
            (U.Case
               ( cond,
                 [ U.Delay (fst_of (var "p")); U.Delay (snd_of (var "p")) ] ))))
      (pair_of (idata 3) (idata 4))
  in
  let rw = Opt.pair_destructure_to_case term in
  (* The [Case] node predates the rewrite: keeping both projection
     builtins proves nothing fired. *)
  assert_bool "branch projections: fstPair stays" (has_builtin U.FstPair rw);
  assert_bool "branch projections: sndPair stays" (has_builtin U.SndPair rw);
  assert_same_value ~label:"branch projections" term rw;
  assert_no_flop ~label:"branch projections" term rw []

let test_pair_unknown_argument _ =
  let term = app (lam "p" (cons_fst_snd "p")) (var "q") in
  let rw = Opt.pair_destructure_to_case term in
  assert_bool "unknown argument: no case may appear" (not (has_case rw));
  assert_bool "unknown argument: builtins stay"
    (has_builtin U.FstPair rw && has_builtin U.SndPair rw)

let test_pair_lambda_parameter _ =
  let term = lam "p" (fst_of (var "p")) in
  let rw = Opt.pair_destructure_to_case term in
  assert_bool "bare parameter: no case may appear" (not (has_case rw))

let test_pair_shadowed_binding _ =
  (* Both projections sit under the rebinding inner [p]: the outer
     binder sees zero projections of its own variable. *)
  let term =
    app
      (lam "p" (lam "p" (cons_fst_snd "p")))
      (pair_of (idata 3) (idata 4))
  in
  let rw = Opt.pair_destructure_to_case term in
  assert_bool "shadowed binding: no case may appear" (not (has_case rw))

let test_pair_shadowed_read_kept _ =
  (* Two unconditional outer projections fire the rewrite; the read
     under the rebinding inner [p] still refers to the inner binder
     and must be kept. The inner redex fails its projection on both
     sides, so the failure is kept too. *)
  let inner = app (lam "p" (fst_of (var "p"))) (int 0) in
  let term =
    app
      (lam "p" (cons (fst_of (var "p")) (cons (snd_of (var "p")) inner)))
      (pair_of (idata 3) (idata 4))
  in
  let rw = Opt.pair_destructure_to_case term in
  assert_bool "outer projections rewrite" (has_case rw);
  assert_bool "shadowed fstPair read is kept" (has_builtin U.FstPair rw);
  assert_fails ~label:"shadowed read: original fails" term;
  assert_fails ~label:"shadowed read: rewritten fails" rw;
  assert_no_flip ~label:"shadowed read" term rw []

let test_pair_known_non_pair _ =
  (* Two projections of a known Integer: the case would succeed where
     the builtins fail. No rewrite, and the failure is kept. *)
  let term = app (lam "i" (cons_fst_snd "i")) (int 5) in
  let rw = Opt.pair_destructure_to_case term in
  assert_bool "integer argument: no case may appear" (not (has_case rw));
  assert_fails ~label:"integer argument: original fails" term;
  assert_fails ~label:"integer argument: rewritten fails" rw;
  assert_no_flip ~label:"integer argument" term rw []

let test_pair_force_counts _ =
  (* Two projections with the wrong force count each: pluc fails the
     heads, so they are not projections and the threshold sees zero. *)
  let pair = pair_of (idata 3) (idata 4) in
  let bare_body =
    cons
      (app (U.Builtin U.FstPair) (var "p"))
      (cons (app (U.Builtin U.SndPair) (var "p")) nil_data)
  in
  let bare = app (lam "p" bare_body) pair in
  let bare_rw = Opt.pair_destructure_to_case bare in
  assert_bool "bare heads: no case may appear" (not (has_case bare_rw));
  assert_no_flip ~label:"bare projection heads" bare bare_rw [];
  let over_body =
    cons
      (app (U.Force (force2 U.FstPair)) (var "p"))
      (cons (app (U.Force (force2 U.SndPair)) (var "p")) nil_data)
  in
  let over = app (lam "p" over_body) pair in
  let over_rw = Opt.pair_destructure_to_case over in
  assert_bool "thrice-forced heads: no case may appear"
    (not (has_case over_rw));
  assert_no_flip ~label:"thrice-forced projection heads" over over_rw []

let probe_loc : Cabol_common.Ast.loc =
  {
    Cabol_common.Ast.filename = "probe";
    line_start = 1;
    line_end = 1;
    col_start = 0;
    col_end = 1;
  }

let test_pair_located _ =
  (* Wrappers are transparent to the guard and the outer location is
     kept on the rebuilt node. *)
  let pair =
    U.TLocated (probe_loc, pair_of (idata 3) (idata 4))
  in
  let term = app (lam "p" (cons_fst_snd "p")) pair in
  let rw = Opt.pair_destructure_to_case term in
  assert_bool "located pair argument destructures" (has_case rw);
  assert_bool "both projection builtins are gone"
    (not (has_builtin U.FstPair rw || has_builtin U.SndPair rw));
  (match rw with
  | U.Apply (U.Lambda _, U.TLocated _) -> ()
  | _ ->
      assert_failure "located pair: redex shape with outer location kept");
  assert_same_value ~label:"located pair" term rw;
  assert_no_flop ~label:"located pair" term rw []

(* List positives: nullList-test on a known-list variable. *)

(* Integer elements would mismatch pluc's runtime element check
   ([mkCons] on a [List Data] nil): the list holds [Data] built with
   [iData], so every cons is well-typed at runtime. *)
let cons2 = cons (idata 10) (cons (idata 20) nil_data)

let list_fixture arg nonempty_body empty_branch =
  let null_app = null_of (var "xs") in
  let body = U.Force (U.Case (null_app, [ nonempty_body; empty_branch ])) in
  app (lam "xs" body) arg

let test_list_nonempty _ =
  (* Two uses of [xs] ([nullList] plus [headList]) with a non-total
     argument: the shape beta leaves behind in real output. *)
  let term =
    list_fixture (tail_of cons2)
      (U.Delay (head_of (var "xs")))
      (U.Delay (head_of (U.Constant (U.List (U.TyInteger, [])))))
  in
  let rw = Opt.nulltest_to_list_case term in
  assert_bool "nullList test rewrites to a list case" (has_case rw);
  assert_bool "nullList builtin is gone" (not (has_builtin U.NullList rw));
  (* Exactly one [headList] stays: the failing read in the untouched
     empty branch. The [headList xs] read in the nonempty branch is
     replaced by the cons binder. *)
  assert_equal ~msg:"only the empty-branch headList stays" 1
    (count_builtin U.HeadList rw);
  assert_same_value ~label:"list nonempty" term rw;
  assert_no_flop ~label:"list nonempty" term rw []

let test_list_empty_still_fails _ =
  let term =
    list_fixture nil_data
      (U.Delay (head_of (var "xs")))
      (U.Delay (head_of (U.Constant (U.List (U.TyInteger, [])))))
  in
  let rw = Opt.nulltest_to_list_case term in
  assert_bool "empty list: still rewrites (same branch taken)" (has_case rw);
  assert_fails ~label:"empty list: original fails" term;
  assert_fails ~label:"empty list: rewritten still fails" rw;
  assert_no_flip ~label:"empty list" term rw []

(* List negatives. *)

let test_list_unknown_variable _ =
  let term =
    U.Case
      ( null_of (var "q"),
        [ U.Delay (head_of (var "q")); U.Delay (int 0) ] )
  in
  let rw = Opt.nulltest_to_list_case term in
  (* The rewrite removes the [nullList] scrutinee: keeping it proves
     nothing fired (the [Case] node itself predates the rewrite). *)
  assert_bool "unknown variable: nullList stays" (has_builtin U.NullList rw)

let test_list_shadowed_read_kept _ =
  (* The rewrite fires ([xs] is a known list) but the [headList] read
     under the rebinding inner [xs] still refers to the inner binder
     and must be kept: both sides fail it identically. *)
  let shadowed =
    app (lam "xs" (head_of (var "xs"))) (int 99)
  in
  let term =
    list_fixture (tail_of cons2) (U.Delay shadowed)
      (U.Delay (int 0))
  in
  let rw = Opt.nulltest_to_list_case term in
  assert_bool "outer nullList test rewrites" (has_case rw);
  assert_bool "shadowed headList read is kept" (has_builtin U.HeadList rw);
  assert_fails ~label:"shadowed read: original fails" term;
  assert_fails ~label:"shadowed read: rewritten still fails" rw;
  assert_no_flip ~label:"shadowed read" term rw []

let test_list_nonvariable_scrutinee _ =
  let term =
    U.Case
      ( null_of (tail_of cons2),
        [ U.Delay (head_of (tail_of cons2)); U.Delay (int 0) ] )
  in
  let rw = Opt.nulltest_to_list_case term in
  assert_bool "non-variable scrutinee: nullList stays"
    (has_builtin U.NullList rw);
  assert_same_value ~label:"non-variable scrutinee" term rw;
  assert_no_flop ~label:"non-variable scrutinee" term rw []

let test_list_branch_counts _ =
  let one =
    U.Case (null_of (var "xs"), [ U.Delay (head_of (var "xs")) ])
  in
  let one_rw = Opt.nulltest_to_list_case one in
  assert_bool "1 branch: nullList stays" (has_builtin U.NullList one_rw);
  let three =
    U.Case
      ( null_of (var "xs"),
        [ U.Delay (head_of (var "xs")); U.Delay (int 0); U.Delay (int 1) ]
      )
  in
  let three_rw = Opt.nulltest_to_list_case three in
  assert_bool "3 branches: nullList stays" (has_builtin U.NullList three_rw)

(* ifThenElse guard extension: beta-bound Bool conditions. *)

let test_ite_beta_bool_condition _ =
  let cond =
    app
      (app (U.Builtin U.LessThanInteger) (int 1))
      (int 2)
  in
  let term =
    app
      (lam "c" (ite (var "c") (U.Delay (int 1)) (U.Delay (int 2))))
      cond
  in
  let rw = Opt.ifthenelse_to_case term in
  assert_bool "beta-bound Bool condition rewrites" (has_case rw);
  assert_same_value ~label:"beta-bound condition" term rw;
  assert_no_flop ~label:"beta-bound condition" term rw [];
  let dark =
    app
      (lam "c" (ite (var "c") (U.Delay (int 1)) (U.Delay (int 2))))
      (var "free")
  in
  let dark_rw = Opt.ifthenelse_to_case dark in
  assert_bool "unknown-bound condition stays dark" (not (has_case dark_rw));
  let shadowed =
    app
      (lam "c" (lam "c" (ite (var "c") (U.Delay (int 1)) (U.Delay (int 2)))))
      cond
  in
  let shadowed_rw = Opt.ifthenelse_to_case shadowed in
  assert_bool "shadowed condition stays dark" (not (has_case shadowed_rw))

(* End to end: the realistic surviving-redex shape through O3; lower
   levels stay case-free. *)

let o3_fixture =
  app
    (lam "xs"
       (U.Force
          (ite (null_of (var "xs"))
             (U.Delay (int 0))
             (U.Delay (head_of (var "xs"))))))
    (tail_of cons2)

let test_o3_end_to_end _ =
  let open Cabol_common.Optimization_level in
  let o3 = Opt.optimize_at_level O3 o3_fixture in
  assert_bool "O3 produces a case" (has_case o3);
  assert_bool "O3 drops nullList" (not (has_builtin U.NullList o3));
  assert_bool "O3 drops headList-on-xs" (not (has_builtin U.HeadList o3));
  assert_same_value ~label:"O3 end to end" o3_fixture o3;
  if pluc_on_path () then (
    assert_no_flop ~label:"O3 end to end" o3_fixture o3 [])
  else skip_if true "pluc not on PATH";
  List.iter
    (fun level ->
      let out = Opt.optimize_at_level level o3_fixture in
      assert_bool
        (Printf.sprintf "%s stays case-free"
           (Cabol_common.Optimization_level.to_string level))
        (not (has_case out)))
    [ O0; O1; O2 ]

(* F1 name-identity collisions (round-1 review): same display text,
   different uniques. The analysis environment, projection/head/tail
   recognition, both counters, and both substitutions key on the
   complete name, so an inner binding never lends its type to an outer
   variable and destructuring never replaces another variable's
   projection. Each test pins the failure on both sides through pluc
   (a failure turning into a success would be the unsound flip) and
   the reference evaluator. Names use explicit uniques (not the
   global [fresh_name] counter) so the fixtures are deterministic. *)

let varn s u = U.Var (U.Name (s, u))
let lamn s u body = U.Lambda (U.Name (s, u), body)
let undata t = app (U.Builtin U.UnIData) t
let add_int a b = app (app (U.Builtin U.AddInteger) a) b

let test_native_bool_collision _ =
  (* Reviewer native-bool: outer same#0 is an Integer, inner same#1 a
     different Bool variable. Judging same#0 Bool would rewrite the
     ifThenElse to a case and turn an expected-Bool failure into 22. *)
  let term =
    app
      (lamn "same" 0
         (app
            (lamn "same" 1
               (ite (varn "same" 0) (U.Delay (int 11)) (U.Delay (int 22))))
            (U.Constant (U.Bool false))))
      (int 0)
  in
  let rw = Opt.ifthenelse_to_case term in
  assert_bool "same-text outer variable: no case may appear"
    (not (has_case rw));
  assert_fails ~label:"bool collision: original fails" term;
  assert_fails ~label:"bool collision: rewritten still fails" rw;
  assert_no_flip ~label:"bool collision" term rw []

let test_native_list_collision _ =
  (* Reviewer native-list: outer same#0 is True, inner same#1 is [].
     The nullList test on the outer Bool must stay a builtin call;
     rewriting it would turn an expected-list failure into unit. *)
  let term =
    app
      (lamn "same" 0
         (app
            (lamn "same" 1
               (U.Force
                  (U.Case
                     ( null_of (varn "same" 0),
                       [ U.Delay (int 11); U.Delay (U.Constant U.Unit) ] ))))
            (U.Constant (U.List (U.TyInteger, [])))))
      (U.Constant (U.Bool true))
  in
  let rw = Opt.nulltest_to_list_case term in
  assert_bool "same-text outer Bool: nullList stays"
    (has_builtin U.NullList rw);
  assert_fails ~label:"list collision: original fails" term;
  assert_fails ~label:"list collision: rewritten still fails" rw;
  assert_no_flip ~label:"list collision" term rw []

let test_native_pair_subst_collision _ =
  (* Reviewer native-pair: outer same#0 is True, inner same#1 is a
     pair. Destructuring the inner binder must not replace the
     projection of the outer variable: the expected-pair failure must
     survive instead of becoming 30. *)
  let pair = pair_of (idata 10) (idata 20) in
  let body =
    add_int
      (undata (fst_of (varn "same" 0)))
      (undata (snd_of (varn "same" 1)))
  in
  let term =
    app (lamn "same" 0 (app (lamn "same" 1 body) pair))
      (U.Constant (U.Bool true))
  in
  let rw = Opt.pair_destructure_to_case term in
  assert_bool "aliased projection: no case may appear" (not (has_case rw));
  assert_fails ~label:"pair substitution collision: original fails" term;
  assert_fails ~label:"pair substitution collision: rewritten still fails" rw;
  assert_no_flip ~label:"pair substitution collision" term rw []

let test_native_full_o3 _ =
  (* Reviewer native-full-o3: the complete O3 pipeline must not turn
     the expected-Bool failure into unit success. The lets survive
     beta (each variable is read under several delays), so the old
     text-keyed analysis used to fire here. *)
  let d = U.Name ("input", 2)
  and x0 = U.Name ("same", 0)
  and x1 = U.Name ("same", 1) in
  let up = app (U.Builtin U.UnConstrData) (U.Var d) in
  let fst_up = app (force2 U.FstPair) up
  and null_snd = null_of (app (force2 U.SndPair) up) in
  let ud = U.Constant U.Unit in
  let ife c t e = U.Force (ite (U.Var c) (U.Delay t) (U.Delay e)) in
  let body =
    ife x0
      (ife x1 (ife x0 ud ud) ud)
      (ife x1 ud (ife x0 ud ud))
  in
  let term =
    U.Lambda
      (d, app (U.Lambda (x0, app (U.Lambda (x1, body)) null_snd)) fst_up)
  in
  let applied arg = U.Apply (term, U.Constant (U.Data arg)) in
  let open Cabol_common.Optimization_level in
  let o3 = Opt.optimize_at_level O3 term in
  let o3_applied arg = U.Apply (o3, U.Constant (U.Data arg)) in
  let constr0 = (U.Constr (Z.zero, []) : U.data) in
  assert_fails ~label:"full-o3 collision: original fails" (applied constr0);
  assert_fails ~label:"full-o3 collision: O3 output still fails"
    (o3_applied constr0);
  assert_no_flip ~label:"full-o3 collision" term o3 [ "(con data (Constr 0 []))" ]

let test_transparency_alias _ =
  (* Reviewer transparency-collision: a case over a known
     Pair(Integer, List Data) binds same#0 (the Integer component)
     and same#1 (the list component). The nullList test on same#0
     must stay dark: the old text-keyed component environment read
     the List type through the alias and rewrote an expected-list
     failure into unit success (tag 1 selects the empty branch). *)
  let a = U.Name ("same", 0) and b = U.Name ("same", 1) in
  let scrut =
    app (U.Builtin U.UnConstrData)
      (constr_data 1 (cons (idata 7) nil_data))
  in
  let nulltest =
    U.Force
      (U.Case
         ( null_of (U.Var a),
           [ U.Delay (int 1); U.Delay (U.Constant U.Unit) ] ))
  in
  let term = U.Case (scrut, [ U.Lambda (a, U.Lambda (b, nulltest)) ]) in
  let rw = Opt.nulltest_to_list_case term in
  assert_bool "aliased component: nullList stays" (has_builtin U.NullList rw);
  assert_fails ~label:"transparency alias: original fails" term;
  assert_fails ~label:"transparency alias: rewritten still fails" rw;
  assert_no_flip ~label:"transparency alias" term rw []

(* F1 positive controls: identical names still shadow and rewrite,
   fresh same-prefix binders stay distinct, delayed and captured
   reads are still replaced once the case exists. *)

let test_identical_name_still_shadows _ =
  (* The exact same name (text and unique) rebound inside still
     shadows: the outer Bool binding is hidden, so the condition
     stays dark — this is genuine shadowing, not an alias. *)
  let cond = app (app (U.Builtin U.LessThanInteger) (int 1)) (int 2) in
  let term =
    app
      (lam "c" (lam "c" (ite (var "c") (U.Delay (int 1)) (U.Delay (int 2)))))
      cond
  in
  let rw = Opt.ifthenelse_to_case term in
  assert_bool "identical-name shadowing stays dark" (not (has_case rw))

let test_nested_fresh_binders _ =
  (* Two destructurings in one body: the inserted pv11_pair_a/b
     binders share display prefixes but are distinct fresh names, so
     both fire and neither captures the other. Both sides evaluate
     to [3, 4, 1, 2]. *)
  let inner =
    app
      (lam "q" (cons (fst_of (var "q")) (cons (snd_of (var "q")) nil_data)))
      (pair_of (idata 1) (idata 2))
  in
  let term =
    app
      (lam "p" (cons (fst_of (var "p")) (cons (snd_of (var "p")) inner)))
      (pair_of (idata 3) (idata 4))
  in
  let rw = Opt.pair_destructure_to_case term in
  assert_bool "nested destructurings: a case appears" (has_case rw);
  assert_bool "nested destructurings: fstPair is gone"
    (not (has_builtin U.FstPair rw));
  assert_bool "nested destructurings: sndPair is gone"
    (not (has_builtin U.SndPair rw));
  assert_same_value ~label:"nested destructurings" term rw;
  assert_no_flop ~label:"nested destructurings" term rw []

let test_lambda_captured_read_replaced _ =
  (* Two unconditional projections fire the case; a third read under
     an applied lambda is replaced too — once the binder case has
     run it can only get cheaper. Both sides evaluate to [3, 4, 3]. *)
  let term =
    app
      (lam "p"
         (cons (fst_of (var "p"))
            (cons (snd_of (var "p"))
               (app
                  (lam "u" (cons (fst_of (var "p")) nil_data))
                  (int 0)))))
      (pair_of (idata 3) (idata 4))
  in
  let rw = Opt.pair_destructure_to_case term in
  assert_bool "captured read: a case appears" (has_case rw);
  assert_bool "captured read: fstPair is gone" (not (has_builtin U.FstPair rw));
  assert_bool "captured read: sndPair is gone" (not (has_builtin U.SndPair rw));
  assert_same_value ~label:"captured read" term rw;
  assert_no_flop ~label:"captured read" term rw []

(* F1 exact-identity shadowing (round-2 review): both Pair components
   bound under the same complete name, then shadowed by a third
   binder with that same identity. The component environment keeps
   only the second binding (sequential replacement), and the third
   binder — an ordinary lambda or an unknown-argument beta redex —
   hides every earlier entry, so the guarded condition stays dark.
   Each test pins the original failure category and its pluc
   diagnostic on both sides through pluc and the reference evaluator:
   a failure turning into a success would be the unsound flip. Names
   use explicit uniques (not the global [fresh_name] counter) so the
   fixtures are deterministic. *)

let shadow_name = U.Name ("same", 0)

let mixed_pair_const =
  U.Constant
    (U.Pair
       (U.TyBool, U.TyList U.TyInteger, U.Bool true, U.List (U.TyInteger, [])))

let reversed_pair_const =
  U.Constant
    (U.Pair
       (U.TyList U.TyInteger, U.TyBool, U.List (U.TyInteger, []), U.Bool true))

let shadow_ite = ite (U.Var shadow_name) (U.Delay (int 11)) (U.Delay (int 22))

let triple_shadow_ite =
  U.Lambda
    (shadow_name, U.Lambda (shadow_name, U.Lambda (shadow_name, shadow_ite)))

let third_lambda_term =
  app (U.Case (mixed_pair_const, [ triple_shadow_ite ])) (int 0)

let beta_unknown_term =
  let f = U.Name ("identity", 9) and z = U.Name ("z", 4) in
  let unknown_arg = app (U.Var f) (int 0) in
  let branch =
    U.Lambda
      ( shadow_name,
        U.Lambda
          (shadow_name, app (U.Lambda (shadow_name, shadow_ite)) unknown_arg)
      )
  in
  app
    (U.Lambda (f, U.Case (mixed_pair_const, [ branch ])))
    (U.Lambda (z, U.Var z))

let list_shadow_term =
  let body =
    U.Force
      (U.Case
         ( null_of (U.Var shadow_name),
           [ U.Delay (int 11); U.Delay (U.Constant U.Unit) ] ))
  in
  let branch =
    U.Lambda (shadow_name, U.Lambda (shadow_name, U.Lambda (shadow_name, body)))
  in
  app (U.Case (reversed_pair_const, [ branch ])) (U.Constant (U.Bool true))

(* pluc-faithful rendering for the composite constants above: the
   production pretty-printer wraps nested constants ([(con (pair
   integer integer) ((con integer 3), (con integer 4)))]) which pluc
   rejects — it wants bare [(True, [])] / [[], ...] literals, as the
   review serializer does. Anything outside these fixtures' shapes is
   a test bug and fails loudly. *)

let pp_ty ty = Format.asprintf "%a" Cabol_uplc.Uplc_pp.pp_builtin_type ty

let rec pluc_payload = function
  | U.Integer z -> Z.to_string z
  | U.Bool b -> if b then "True" else "False"
  | U.Unit -> "()"
  | U.Pair (_, _, c1, c2) ->
      Printf.sprintf "(%s, %s)" (pluc_payload c1) (pluc_payload c2)
  | U.List (_, cs) ->
      Printf.sprintf "[%s]" (String.concat ", " (List.map pluc_payload cs))
  | _ -> assert_failure "pluc_payload: shape outside these fixtures"

let pluc_const = function
  | U.Integer z -> Printf.sprintf "(con integer %s)" (Z.to_string z)
  | U.Bool b ->
      Printf.sprintf "(con bool %s)" (if b then "True" else "False")
  | U.Unit -> "(con unit ())"
  | U.Pair (t1, t2, _, _) as p ->
      Printf.sprintf "(con (pair %s %s) %s)" (pp_ty t1) (pp_ty t2)
        (pluc_payload p)
  | U.List (ty, _) as l ->
      Printf.sprintf "(con (list %s) %s)" (pp_ty ty) (pluc_payload l)
  | _ -> assert_failure "pluc_const: shape outside these fixtures"

let rec pluc_term = function
  | U.Var n -> U.textual_name n
  | U.Lambda (n, b) ->
      Printf.sprintf "(lam %s %s)" (U.textual_name n) (pluc_term b)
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

(** Run pluc, returning the exit code and stderr. Infrastructure
    failures are test errors. *)
let pluc_code_and_stderr ~label term =
  match
    Pluc.with_temp_files ~prefix:"pv11b_shadow_" (fun input _output ->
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
                | Pluc.Exited code ->
                    Ok (code, Bytes.to_string result.Pluc.stderr)
                | Pluc.Signaled signal ->
                    Error (Printf.sprintf "pluc signaled %d" signal))))
  with
  | Error message -> assert_failure (label ^ ": " ^ message)
  | Ok outcome -> outcome

let contains_sub hay needle =
  let hn = String.length needle and hh = String.length hay in
  hn > 0
  &&
  let rec loop i =
    if i + hn > hh then false
    else if String.sub hay i hn = needle then true
    else loop (i + 1)
  in
  loop 0

(** The original failure category and diagnostic must survive on both
    sides: the same reference verdict, and pluc failing before and
    after with the expected diagnostic. *)
let assert_failure_survives ~label ~needle before after =
  assert_fails ~label:(label ^ ": original fails") before;
  assert_fails ~label:(label ^ ": rewritten still fails") after;
  assert_same_value ~label before after;
  if pluc_on_path () then (
    let rc_before, err_before =
      pluc_code_and_stderr ~label:(label ^ " before") before
    in
    let rc_after, err_after =
      pluc_code_and_stderr ~label:(label ^ " after") after
    in
    assert_bool
      (Printf.sprintf "%s: pluc must fail before (rc=%d)" label rc_before)
      (rc_before <> 0);
    assert_bool
      (Printf.sprintf "%s: pluc must still fail after (rc=%d)" label rc_after)
      (rc_after <> 0);
    assert_bool
      (label ^ ": before keeps diagnostic " ^ needle)
      (contains_sub err_before needle);
    assert_bool
      (label ^ ": after keeps diagnostic " ^ needle)
      (contains_sub err_after needle))
  else skip_if true "pluc not on PATH"

let test_case_third_lambda_exact_shadow _ =
  (* Reviewer extra-case-third-lambda-exact-shadow: three binders with
     the same complete name over Pair(Bool, List Integer); the
     innermost holds Integer 0, so the ifThenElse must stay a builtin
     call and the Expected-bool failure must survive. *)
  let rw = Opt.ifthenelse_to_case third_lambda_term in
  assert_bool "third identical binder: no ifThenElse rewrite fires"
    (rw = third_lambda_term);
  assert_failure_survives ~label:"third-lambda exact shadow"
    ~needle:"Expected bool constant" third_lambda_term rw

let test_case_third_lambda_exact_shadow_o3 _ =
  (* The -o3 variant: the complete O3 pipeline must keep the failure
     too, with ifThenElse still a builtin call. *)
  let open Cabol_common.Optimization_level in
  let o3 = Opt.optimize_at_level O3 third_lambda_term in
  assert_bool "O3 keeps the ifThenElse builtin call"
    (has_builtin U.IfThenElse o3);
  assert_failure_survives ~label:"third-lambda exact shadow O3"
    ~needle:"Expected bool constant" third_lambda_term o3

let test_case_beta_unknown_exact_shadow _ =
  (* Reviewer extra-case-beta-unknown-exact-shadow: the shadowing
     binder is applied to an unknown-typed argument, so the
     unknown-beta path must hide (not re-add) the component types. *)
  let rw = Opt.ifthenelse_to_case beta_unknown_term in
  assert_bool "unknown beta hides every component entry"
    (rw = beta_unknown_term);
  assert_failure_survives ~label:"unknown-beta exact shadow"
    ~needle:"Expected bool constant" beta_unknown_term rw

let test_case_third_lambda_list_shadow _ =
  (* Reviewer extra-case-third-lambda-list-shadow: Pair(List Integer,
     Bool) with three identical binders; the innermost holds Bool
     True, so the nullList test must stay and the Expected-list
     failure must survive. *)
  let rw = Opt.nulltest_to_list_case list_shadow_term in
  assert_bool "list shadow: no list-case rewrite fires"
    (rw = list_shadow_term);
  assert_failure_survives ~label:"third-lambda list shadow"
    ~needle:"Expected list constant" list_shadow_term rw

(* CSE scope under nested duplicates (gate r23: test_call_cps 136-138
   failed O3 with "[BE-UPLC-STRUCT] [post-opt] Free variable (compiler
   bug): cse_1_6961"). Root cause in [Cabol_uplc.Cse.apply_cse], latent
   at the base and triggered by the pv11list shapes: candidates are
   keyed by DeBruijn-canonicalized forms whose indices are relative to
   each candidate's own root, so subsumption misses containment
   whenever the inner candidate sits under extra binders inside the
   outer one (the canonical indices shift). Both nested candidates are
   kept, the outer definition is expanded with [Var inner] inside, and
   map-order wrapping can place the outer binding OUTSIDE the inner's.
   Fixed by nesting the shared lets dependency-first
   ([Cse.order_nested]); these tests pin the scope invariant, the
   production-shaped trigger through full O3, and the spine guard that
   keeps possibly-failing branch expressions from being hoisted into
   eager position (which would turn an accept into a failure).
   Fixture names use explicit uniques so the tests are deterministic. *)

module Cse = Cabol_uplc.Cse

let test_cse_nested_scope _ =
  (* Minimized trigger: outer closures A1/A2 (alpha-equivalent, each
     binding [x]) each contain the closure B (binding [k]); the extra
     binder depth shifts B's canonical indices inside A, subsumption
     misses, and both are shared. The [Force]/[Delay] in B makes A
     sort first, which stranded [Var inner] outside its binder before
     the fix. Both sides fail identically (an [AddInteger] on a
     closure); what matters is the output stays closed. *)
  let c0 = add_int (int 1) (int 2) in
  let f1 = lamn "k" 11 (U.Force (U.Delay (add_int (varn "k" 11) c0))) in
  let f2 = lamn "k" 12 (U.Force (U.Delay (add_int (varn "k" 12) c0))) in
  let a1 = lamn "x" 21 (add_int (app f1 (varn "x" 21)) c0) in
  let a2 = lamn "x" 22 (add_int (app f2 (varn "x" 22)) c0) in
  let term = app a1 a2 in
  let out = Cse.apply_cse term in
  assert_bool "nested CSE output is closed"
    (Cse.NameSet.is_empty (Cse.free_vars out));
  assert_same_value ~label:"nested CSE scope" term out;
  assert_fails ~label:"nested CSE scope: before" term;
  assert_fails ~label:"nested CSE scope: after" out;
  if pluc_on_path () then assert_no_flip ~label:"nested CSE scope" term out []
  else skip_if true "pluc not on PATH"

let test_cse_nested_scope_o3_case _ =
  (* Production-shaped trigger through full O3: two alpha-equivalent
     list-case branches (binding [h]/[t]) share the closure F (binding
     [k]); the branch binders shift F's canonical indices, subsumption
     misses, and both are shared. The scrutinees differ so only the
     branches (not the whole cases) are candidates; the branch bodies
     differ only in free-variable uniques, so they are not candidates
     either. Branch bodies are delays, as the CPS lowering produces,
     so the outer [Force] typechecks. The program evaluates to [False]
     before and after. *)
  let eq_data t = app (app (U.Builtin U.EqualsData) t) t in
  let f1 = lamn "k" 11 (eq_data (varn "k" 11)) in
  let f2 = lamn "k" 12 (eq_data (varn "k" 12)) in
  (* A weighty [Data] argument (a [ConstrData] cell over the head):
     duplicating it costs more than the let-binding overhead, so the
     O3 fixpoint's beta reduction keeps the closure application as a
     value for CSE to share. A small argument would be inlined before
     CSE ever runs; applying F twice to the same argument would make
     the enclosing application itself a candidate and subsume F. *)
  let data_arg h =
    app
      (app (U.Builtin U.ConstrData) (int 0))
      (cons h nil_data)
  in
  let use_once f h =
    ite
      (app f (data_arg h))
      (U.Constant (U.Bool true))
      (U.Constant (U.Bool false))
  in
  let branch1 =
    lamn "h" 21
      (lamn "t" 22 (U.Delay (use_once f1 (varn "h" 21))))
  in
  let branch2 =
    lamn "h" 23
      (lamn "t" 24 (U.Delay (use_once f2 (varn "h" 23))))
  in
  let false_branch = U.Delay (U.Constant (U.Bool false)) in
  let case1 = U.Force (U.Case (nil_data, [ branch1; false_branch ])) in
  let case2 =
    U.Force (U.Case (cons (idata 9) nil_data, [ branch2; false_branch ]))
  in
  let term = ite case1 case2 (U.Constant (U.Bool false)) in
  let out =
    let open Cabol_common.Optimization_level in
    Opt.optimize_at_level O3 term
  in
  assert_bool "O3 nested-case output is closed"
    (Cse.NameSet.is_empty (Cse.free_vars out));
  assert_same_value ~label:"O3 nested case scope" term out;
  if pluc_on_path () then assert_no_flop ~label:"O3 nested case scope" term out []
  else skip_if true "pluc not on PATH"

let test_cse_branch_failure_stays _ =
  (* A possibly-failing expression ([1/0]) duplicated inside a case
     branch that never runs must never be hoisted into eager position:
     it is non-total and off the program spine, so CSE must leave the
     whole program untouched and the accept is preserved. Branch bodies
     are delays, as the CPS lowering produces, so the outer [Force]
     typechecks. *)
  let div1by0 = app (app (U.Builtin U.DivideInteger) (int 1)) (int 0) in
  let bad_branch =
    lamn "h" 31 (lamn "t" 32 (U.Delay (add_int div1by0 div1by0)))
  in
  let term =
    U.Force (U.Case (nil_data, [ bad_branch; U.Delay (idata 42) ]))
  in
  let out = Cse.apply_cse term in
  assert_equal ~msg:"failing branch expression is not hoisted" 0
    (Cse.compare_term out term);
  assert_same_value ~label:"branch failure stays" term out;
  if pluc_on_path () then assert_no_flop ~label:"branch failure stays" term out []
  else skip_if true "pluc not on PATH"

(* Source-attribution preservation (gate r23 O3-map floors): the
   rewrites must not darken source occurrences. A read that justifies
   an otherwise-unused binder stays verbatim (replacing it would let
   dead-binding elimination drop the binder — cabol's REDEEMER went
   dark this way); and when the null-test argument node is unlocated
   (generated), the list-case scrutinee takes the first replaced
   read's argument location, so the list variable keeps an
   attribution (cabol's CURRENT_SPENDING_UTXO/v3_maybeDatum,
   cardalog's ll_r temporaries). Fixture names use explicit uniques. *)

let test_list_unused_binder_read_kept _ =
  (* [(lam UNUSED _) (headList xs)] with UNUSED unused: the read is
     the redex's only justification, so it stays a builtin call
     through O3 (the binder and its span survive); the kept tail read
     still becomes [t]. Both sides evaluate to the tail. *)
  let term =
    app
      (lam "xs"
         (U.Force
            (U.Case
               (null_of (var "xs"),
                [
                  U.Delay
                    (app
                       (lamn "unused" 41 (tail_of (var "xs")))
                       (head_of (var "xs")));
                  U.Delay (int 0);
                ]))))
      (cons (idata 1) nil_data)
  in
  let out =
    let open Cabol_common.Optimization_level in
    Opt.optimize_at_level O3 term
  in
  assert_bool "unused-binder head read survives O3" (has_case out);
  assert_bool "headList builtin stays" (has_builtin U.HeadList out);
  assert_bool "kept tailList read is gone" (not (has_builtin U.TailList out));
  assert_same_value ~label:"unused binder read" term out;
  if pluc_on_path () then assert_no_flop ~label:"unused binder read" term out []
  else skip_if true "pluc not on PATH"

let test_list_scrutinee_takes_read_arg_loc _ =
  (* The null-test argument node is unlocated (generated) while the
     read's argument carries a span: the list-case scrutinee takes
     that span, so the variable keeps an attribution. *)
  let loc = Cabol_common.Ast.dummy_loc in
  let term =
    app
      (lam "xs"
         (U.Force
            (U.Case
               (null_of (var "xs"),
                [
                  U.Delay (head_of (U.TLocated (loc, var "xs")));
                  U.Delay (int 0);
                ]))))
      (tail_of cons2)
  in
  let rw = Opt.nulltest_to_list_case term in
  assert_bool "located read still rewrites" (has_case rw);
  let rec first_case_scrutinee = function
    | U.TLocated (_, t) -> first_case_scrutinee t
    | U.Apply (f, x) -> (
        match first_case_scrutinee f with
        | Some _ as found -> found
        | None -> first_case_scrutinee x)
    | U.Force t -> first_case_scrutinee t
    | U.Delay t -> first_case_scrutinee t
    | U.Lambda (_, b) -> first_case_scrutinee b
    | U.Case (s, _) -> Some s
    | _ -> None
  in
  (match first_case_scrutinee rw with
  | Some (U.TLocated (_, U.Var _)) -> ()
  | _ ->
      assert_failure "list-case scrutinee must carry the read-arg span");
  assert_same_value ~label:"scrutinee span carry" term rw;
  if pluc_on_path () then assert_no_flop ~label:"scrutinee span carry" term rw []
  else skip_if true "pluc not on PATH"

let test_list_all_protected_no_rewrite _ =
  (* The only read justifies an otherwise-unused binder: rewriting
     would replace nothing, so the pass refuses the case. *)
  let term =
    app
      (lam "xs"
         (U.Force
            (U.Case
               (null_of (var "xs"),
                [
                  U.Delay
                    (app (lamn "unused" 43 (int 0)) (head_of (var "xs")));
                  U.Delay (int 0);
                ]))))
      (tail_of cons2)
  in
  let rw = Opt.nulltest_to_list_case term in
  (* The input's own nullList-test Bool case stays, but no list case
     may be built: the rewrite is refused, so the output is the input
     and the nullList builtin stays. *)
  assert_equal ~msg:"refused rewrite leaves the term untouched" 0
    (Cse.compare_term rw term);
  assert_bool "nullList builtin stays" (has_builtin U.NullList rw);
  assert_bool "headList builtin stays" (has_builtin U.HeadList rw);
  assert_same_value ~label:"all protected" term rw;
  if pluc_on_path () then assert_no_flop ~label:"all protected" term rw []
  else skip_if true "pluc not on PATH"

let suite =
  "pv11b pair and list case rewrites" >::: [
    "mixed projections destructure at the binder" >:: test_pair_mixed;
    "two fstPair projections destructure" >:: test_pair_two_fst;
    "a single projection stays a builtin call" >:: test_pair_single_projection;
    "delayed projections stay" >:: test_pair_delayed_projections;
    "lambda-nested projections stay" >:: test_pair_lambda_projections;
    "one unconditional plus one delayed projection destructures"
    >:: test_pair_one_uncond_one_cond;
    "destructuring keeps the list rewrite applicable" >:: test_pair_then_list;
    "one projection per case branch stays" >:: test_pair_both_branches;
    "projections of an unknown argument stay" >:: test_pair_unknown_argument;
    "fstPair on a bare lambda parameter stays" >:: test_pair_lambda_parameter;
    "projections under a shadowed binding stay" >:: test_pair_shadowed_binding;
    "shadowed reads survive destructuring" >:: test_pair_shadowed_read_kept;
    "projections of a known integer stay and still fail"
    >:: test_pair_known_non_pair;
    "projections with wrong force counts stay and still fail"
    >:: test_pair_force_counts;
    "located scrutinees rewrite through wrappers" >:: test_pair_located;
    "nullList test on a known list becomes a list case"
    >:: test_list_nonempty;
    "empty list keeps its failure through the list case"
    >:: test_list_empty_still_fails;
    "nullList test on an unknown variable stays"
    >:: test_list_unknown_variable;
    "shadowed reads survive the list case and still fail"
    >:: test_list_shadowed_read_kept;
    "nullList test on a non-variable stays" >:: test_list_nonvariable_scrutinee;
    "nullList tests with 1 or 3 branches stay" >:: test_list_branch_counts;
    "beta-bound Bool conditions rewrite, unknown and shadowed stay dark"
    >:: test_ite_beta_bool_condition;
    "O3 end to end rewrites; O0-O2 stay case-free" >:: test_o3_end_to_end;
    "same-text Bool/Integer variables do not confuse the condition"
    >:: test_native_bool_collision;
    "same-text Bool/List variables do not confuse the nullList guard"
    >:: test_native_list_collision;
    "destructuring never replaces another variable's projection"
    >:: test_native_pair_subst_collision;
    "full O3 keeps the expected-Bool failure with aliased binders"
    >:: test_native_full_o3;
    "case-component aliases do not leak List types into Int slots"
    >:: test_transparency_alias;
    "identical names still shadow genuinely" >:: test_identical_name_still_shadows;
    "nested destructurings use distinct fresh binders"
    >:: test_nested_fresh_binders;
    "captured reads under lambdas are replaced with the case"
    >:: test_lambda_captured_read_replaced;
    "third identical case binder keeps the expected-bool failure"
    >:: test_case_third_lambda_exact_shadow;
    "third identical case binder keeps the failure through O3"
    >:: test_case_third_lambda_exact_shadow_o3;
    "unknown-argument beta under identical binders keeps the failure"
    >:: test_case_beta_unknown_exact_shadow;
    "identical binders over Pair(List, Bool) keep the expected-list failure"
    >:: test_case_third_lambda_list_shadow;
    "nested CSE duplicates stay scoped (gate r23 free variable)"
    >:: test_cse_nested_scope;
    "O3 keeps shared closures under list-case branches scoped"
    >:: test_cse_nested_scope_o3_case;
    "CSE never hoists a failing expression out of a case branch"
    >:: test_cse_branch_failure_stays;
    "unused-binder head read survives O3 with its span"
    >:: test_list_unused_binder_read_kept;
    "list-case scrutinee takes the read-arg span"
    >:: test_list_scrutinee_takes_read_arg_loc;
    "fully protected reads refuse the list case"
    >:: test_list_all_protected_no_rewrite;
  ]

let () = run_test_tt_main suite
