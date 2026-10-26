(** O3 beta2 regressions: one beta_reduce round plus dead-binding cleanup
    after the single-shot passes (pluc-backed).

    The single-shot passes ([pair_destructure_to_case],
    [nulltest_to_list_case]) build beta redexes [[(lam p (case p ...)) E]]
    after the fixpoint's beta already ran; when [E] is a plain variable
    the redex survives to the final O3 output (739 over the corpus at the
    base). [Cabol_uplc.Optimize.beta2_reduce] inlines them behind the
    [CABOL_DEBUG_UPLC_DISABLE] gate ["beta2"]:

    - positive: a var-argument redex left by [nulltest_to_list_case] and
      one left by [pair_destructure_to_case] are reduced (no var-arg
      redex remains), the reference evaluator returns the same value
      before/after, and pluc exits 0 before/after;
    - soundness gates (inherited from [beta_reduce], no new gate): a
      capture-blocked substitution is refused (physically unchanged), a
      non-total multi-use argument is not duplicated (the redex stays, one
      copy of the failing builtin), single-use var redexes inline;
    - O3 integration: the full O3 pipeline leaves no var-arg redex on
      the regression inputs, values and pluc verdicts are kept, CPU /
      memory / witness bytes never rise, and O3 is idempotent on those
      inputs ([O3 (O3 x) = O3 x]); with [beta2] disabled the leftover
      survives O3 with a strictly higher fee — the positive tests fail
      without the pass.

    Programs fed to pluc use only integer/unit constants and builtin
    applications (no nested constants), rendered by the production
    pretty-printer. Skipped when pluc is not on PATH.

    Round 2 (span keeper): when [span_keeper_decls] holds the backend's
    explicit declaration keys, a var-arg redex with a source-declared
    binder renames the argument's binder instead of substituting the
    binder away. The keeper tests pin: the surviving binder carries the
    declared name (single- and multi-use), the declaration span keeps
    its map entry, generated and uppercase-generated binders are
    untouched, flat bytes are equal with and without the keeper, and a
    strictness-declined app-arg redex keeps its source binder. *)

open OUnit2
open Cabol_backend

module U = Cabol_uplc.Uplc_ast
module Opt = Cabol_uplc.Optimize
module Pluc = Cabol_backend.Pluc_process

let pluc_on_path () = Sys.command "command -v pluc >/dev/null 2>&1" = 0

(* Term builders (all pluc-parseable through the production printer). *)

let int n = U.Constant (U.Integer (Z.of_int n))
let force1 b = U.Force (U.Builtin b)
let force2 b = U.Force (U.Force (U.Builtin b))
let app head arg = U.Apply (head, arg)
let var s = U.Var (U.Name (s, 0))
let lam s body = U.Lambda (U.Name (s, 0), body)
let delay t = U.Delay t
let idata n = app (U.Builtin U.IData) (int n)
let nil_data = app (U.Builtin U.MkNilData) (U.Constant U.Unit)
let cons h t = app (app (force1 U.MkCons) h) t
let pair_of a b = app (app (U.Builtin U.MkPairData) a) b
let fst_of t = app (force2 U.FstPair) t
let snd_of t = app (force2 U.SndPair) t
let null_of t = app (force1 U.NullList) t
let head_of t = app (force1 U.HeadList) t
let tail_of t = app (force1 U.TailList) t
let bool b = U.Constant (U.Bool b)
let divide x y = app (app (U.Builtin U.DivideInteger) x) y
let add x y = app (app (U.Builtin U.AddInteger) x) y
let force t = U.Force t
let case s bs = U.Case (s, bs)
let nil_int = U.Constant (U.List (U.TyInteger, []))
let cons_int h t = app (app (force1 U.MkCons) h) t

let mk_program term = U.mk_program ~version:(1, 1, 0) term

let pp_closed_program term =
  Format.asprintf "%a@." Cabol_uplc.Uplc_pp.pp_program
    (mk_program term)

(* Shape predicates (see through TLocated wrappers). *)

let rec view = function U.TLocated (_, t) -> view t | t -> t

let rec has_var_arg_redex = function
  | U.Apply (f, x) -> (
      match (view f, view x) with
      | U.Lambda _, U.Var _ -> true
      | _ -> has_var_arg_redex f || has_var_arg_redex x)
  | U.Lambda (_, b) -> has_var_arg_redex b
  | U.Force t | U.Delay t -> has_var_arg_redex t
  | U.Case (s, bs) ->
      has_var_arg_redex s || List.exists has_var_arg_redex bs
  | U.TLocated (_, t) -> has_var_arg_redex t
  | _ -> false

let rec count_builtin b = function
  | U.Builtin b' -> if b = b' then 1 else 0
  | U.Apply (f, x) -> count_builtin b f + count_builtin b x
  | U.Force t | U.Delay t -> count_builtin b t
  | U.Case (s, bs) ->
      count_builtin b s
      + List.fold_left (fun acc t -> acc + count_builtin b t) 0 bs
  | U.Lambda (_, body) -> count_builtin b body
  | U.TLocated (_, t) -> count_builtin b t
  | _ -> 0

(* pluc verdict, value, and cost helpers (after reg_lazycase_delay_elision). *)

let pluc_exit ~label term =
  match
    Pluc.with_temp_files ~prefix:"beta2_" (fun input _output ->
        match Pluc.try_write_text input (pp_closed_program term) with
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

(** pluc must succeed both before and after: the rewrite keeps the accept. *)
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

(** CPU, memory, and double-CBOR witness bytes of a closed term. *)
let costs_of_term ~label term =
  (if not (pluc_on_path ()) then skip_if true "pluc not on PATH");
  let run args =
    let argv = Array.of_list ("pluc" :: args) in
    match
      Pluc.run_contained ~program:"pluc" ~argv
        ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
        ~stdin:Pluc.Dev_null_stdin ~wall_seconds:60.0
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
    Pluc.with_temp_files ~prefix:"beta2_fee_" (fun input _output ->
        match Pluc.try_write_text input (pp_closed_program term) with
        | Error message -> Error message
        | Ok () -> (
            match run [ "--costs-stdout"; input ] with
            | Error message -> Error message
            | Ok (code, out) ->
                if code <> 0 then
                  Error (Printf.sprintf "%s: pluc costs rc=%d" label code)
                else
                  match Pluc.cost_line_of_output (Bytes.to_string out) with
                  | None -> Error (label ^ ": no pluc cost line")
                  | Some (costs : Pluc.cost) -> (
                      match run [ "--echo"; "--output-format"; "flat"; input ] with
                      | Error message -> Error message
                      | Ok (code, flat) ->
                          if code <> 0 then
                            Error (Printf.sprintf "%s: pluc flat rc=%d" label code)
                          else
                            match Pluc.flat_and_double_cbor (Ok flat) with
                            | _, Pluc.Available witness ->
                                Ok (costs.cpu, costs.mem, witness)
                            | _, Pluc.Unavailable reason ->
                                Error (label ^ ": " ^ reason))))
  with
  | Error message -> assert_failure (label ^ ": " ^ message)
  | Ok costs -> costs

(** CPU, memory, and witness bytes must not rise. *)
let assert_costs_no_rise ~label before after =
  let cpu_before, mem_before, bytes_before =
    costs_of_term ~label:(label ^ " before") before
  in
  let cpu_after, mem_after, bytes_after =
    costs_of_term ~label:(label ^ " after") after
  in
  assert_bool
    (Printf.sprintf "%s: cpu rose: %d -> %d" label cpu_before cpu_after)
    (cpu_after <= cpu_before);
  assert_bool
    (Printf.sprintf "%s: mem rose: %d -> %d" label mem_before mem_after)
    (mem_after <= mem_before);
  assert_bool
    (Printf.sprintf "%s: bytes rose: %d -> %d" label bytes_before bytes_after)
    (bytes_after <= bytes_before)

let fee_of_costs (cpu, mem, bytes) =
  float_of_int bytes *. 44.0 +. float_of_int mem *. 0.0577
  +. float_of_int cpu *. 0.0000721

(* Fixtures. *)

let cons2 = cons (idata 10) (cons (idata 20) nil_data)

(** A nullList test on a variable bound by an outer beta redex to a known
    list, with a nested redex whose argument is a [headList] read of
    that variable. The nested redex has a non-total argument used
    twice, so the fixpoint keeps it; the single-shot list pass fires
    through the beta binding and its substitution turns the read into
    the fresh cons-binder variable, leaving [[(lam q ...) h]] — a
    var-argument redex the fixpoint never saw. *)
let wbound_list =
  app
    (lam "w"
       (U.Force
          (U.Case
             ( null_of (var "w"),
               [ delay
                   (app
                      (lam "q" (cons (var "q") (cons (var "q") nil_data)))
                      (head_of (var "w")));
                 delay (int 0) ] ))))
    (tail_of cons2)

(** A pair projection body over a variable bound by an outer beta redex
    to a known pair, with a nested redex whose argument is an [fstPair]
    read of the pair variable. The pair pass fires through the beta
    binding and its substitution turns the read into the fresh
    pair-binder variable, leaving [[(lam q ...) a]]. *)
let wbound_pair =
  let inner_p p = app (lam "q" (var "q")) (fst_of (var p)) in
  app
    (lam "w"
       (app
          (lam "p" (cons (inner_p "p") (cons (snd_of (var "p")) nil_data)))
          (var "w")))
    (pair_of (idata 3) (idata 4))

(** A redex the fixpoint keeps: two uses of a non-total argument. Beta2
    must not duplicate the failing builtin. *)
let nontotal_multiuse =
  app
    (lam "y"
       (cons (head_of (var "y")) (cons (head_of (var "y")) nil_data)))
    (tail_of cons2)

(* Span-keeper fixtures (round 2): a source-declared binder in a var-arg
   redex beta2 inlines. The backend passes hyphenated declaration keys
   (as [find_loc] sees them); the UPLC binder carries underscores. *)

let keeper_loc : Cabol_common.Ast.loc =
  { filename = "keeper.cabol"; line_start = 11; line_end = 11; col_start = 13;
    col_end = 20 }

(** Single-use source binder: the inner redex inlines; the outer binder
    has two uses over an argument too large to be profitable to
    duplicate, so it survives and must carry the declared name. The
    bound value is a non-empty list so [head]/[tail] evaluate. *)
let keeper_single_use =
  app
    (lam "pv11_h"
       (cons
          (app (lam "TX_INFO" (head_of (var "TX_INFO"))) (var "pv11_h"))
          (tail_of (var "pv11_h"))))
    cons2

let keeper_single_use_renamed =
  app
    (lam "TX_INFO"
       (cons (head_of (var "TX_INFO")) (tail_of (var "TX_INFO"))))
    cons2

let keeper_single_use_plain =
  app
    (lam "pv11_h" (cons (head_of (var "pv11_h")) (tail_of (var "pv11_h"))))
    cons2

(** Multi-use source binder (the locked-fixture shape): the two uses are
    spliced through the fresh-copy path, which is the identity on
    variables. *)
let keeper_multi_use =
  app
    (lam "pv11_h"
       (cons
          (head_of (tail_of (var "pv11_h")))
          (tail_of
             (app
                (lam "TX_INFO"
                   (cons (head_of (var "TX_INFO"))
                         (cons (head_of (var "TX_INFO")) nil_data)))
                (var "pv11_h")))))
    cons2

let keeper_multi_use_renamed =
  app
    (lam "TX_INFO"
       (cons
          (head_of (tail_of (var "TX_INFO")))
          (tail_of
             (cons (head_of (var "TX_INFO"))
                   (cons (head_of (var "TX_INFO")) nil_data)))))
    cons2

let keeper_multi_use_plain =
  app
    (lam "pv11_h"
       (cons
          (head_of (tail_of (var "pv11_h")))
          (tail_of
             (cons (head_of (var "pv11_h"))
                   (cons (head_of (var "pv11_h")) nil_data)))))
    cons2

(** Same shape with a generated binder: the keeper must not fire. *)
let keeper_generated =
  app
    (lam "pv11_h"
       (cons
          (app (lam "v3_x" (head_of (var "v3_x"))) (var "pv11_h"))
          (tail_of (var "pv11_h"))))
    cons2

(** Uppercase generated binder (the Z combinator share): "Z" is not an
    explicit declaration, so the keeper must not fire on it either. *)
let keeper_zed =
  app
    (lam "pv11_h"
       (cons
          (app (lam "Z" (head_of (var "Z"))) (var "pv11_h"))
          (tail_of (var "pv11_h"))))
    cons2

(** Single-use app-arg redex with a source binder and a non-strict use:
    the strictness gate declines it, so the binder — the last carrier
    of its declaration span — survives. The body is a bare [Delay]
    (pluc 0.1.0 segfaults on [mkCons]-of-thunk, so no [cons] wrapper). *)
let keeper_app_arg =
  app
    (lam "SCRIPT_INFO" (delay (head_of (var "SCRIPT_INFO"))))
    (tail_of cons2)

(** Reviewer blocking witnesses (r3, sound totality): the division witness
    threads a partial function ([fun n = 1 / n]) through a pv11 list case
    so that [fun h] with h = 0 fails; the force witness forces a list
    head constant. With the old head-blind [is_total], beta2 moved the
    failing call into an unselected [Case] branch (disabled Failure ->
    enabled Success). With the sound head-aware rule the redex stays, so
    disabled and enabled agree (both Failure, reference and pluc). *)
let div_partial_raw =
  app
    (lam "fun"
       (add
          (app
             (lam "w"
                (force
                   (case (null_of (var "w"))
                      [
                        delay
                          (app
                             (lam "z" (case (bool false) [ int 9; var "z" ]))
                             (app (var "fun") (head_of (var "w"))));
                        delay (int 0);
                      ])))
             (tail_of (cons_int (int 10) (cons_int (int 0) nil_int))))
          (app (var "fun") (int 1))))
    (lam "n" (divide (int 1) (var "n")))

let force_late_raw =
  app
    (lam "w"
       (force
          (case (null_of (var "w"))
             [
               delay
                 (app
                    (lam "z" (case (bool false) [ int 9; var "z" ]))
                    (force (head_of (var "w"))));
               delay (int 0);
             ])))
    (tail_of (cons_int (int 10) (cons_int (int 20) nil_int)))

(** A Var-headed partial application in argument position stays strict:
    [f 0] with f = 1 / _ fails, used in a lazy branch, so beta2 must not
    move it under the [Delay]/branch. Old [is_total] called it total. *)
let var_partial_strict_raw =
  app
    (lam "f"
       (app
          (lam "z" (case (bool false) [ int 9; var "z" ]))
          (app (var "f") (int 0))))
    (app (U.Builtin U.DivideInteger) (int 1))

(** Positive pins: a syntactic total lambda head still inlines, and a
    forced delay of a total still inlines. These use no Var heads, so the
    sound rule keeps them total. *)
let total_lambda_head_raw =
  app
    (lam "z" (case (bool false) [ int 9; var "z" ]))
    (app (lam "n" (add (var "n") (int 1))) (int 0))

let force_delay_total_raw =
  app (lam "z" (case (bool false) [ int 9; var "z" ])) (force (delay (int 1)))

(** The top node is a beta redex (see through wrappers). *)
let rec is_top_redex = function
  | U.Apply (f, _) -> (match view f with U.Lambda _ -> true | _ -> false)
  | U.TLocated (_, t) -> is_top_redex t
  | _ -> false

(* O3 entry points and the disable control. *)

let o3 term = Opt.optimize_at_level Cabol_common.Optimization_level.O3 term

(** The beta2-disabled side runs in a forked child (like the lazycase
    disable control): the child sets [CABOL_DEBUG_UPLC_DISABLE] in its own
    environment and marshals the O3 output back, so this process's
    environment — which OUnit requires to stay unchanged — is never
    touched. *)
let o3_disabled_beta2 term =
  let rd, wr = Unix.pipe () in
  match Unix.fork () with
  | 0 ->
      Unix.close rd;
      Unix.putenv "CABOL_DEBUG_UPLC_DISABLE" "beta2";
      let channel = Unix.out_channel_of_descr wr in
      (try Marshal.to_channel channel (o3 term) [] with _ -> ());
      close_out channel;
      Unix._exit 0
  | pid ->
      Unix.close wr;
      let channel = Unix.in_channel_of_descr rd in
      let out : U.term = Marshal.from_channel channel in
      close_in channel;
      let _, _ = Unix.waitpid [] pid in
      out
  | exception _ -> assert_failure "disabled control: fork failed"

(* Tests. *)

let test_list_leftover_reduced _ =
  let leftover = Opt.nulltest_to_list_case wbound_list in
  assert_bool "pv11list leaves a var-arg redex" (has_var_arg_redex leftover);
  let rw = Opt.beta2_reduce leftover in
  assert_bool "beta2 removes every var-arg redex" (not (has_var_arg_redex rw));
  assert_same_value ~label:"list leftover" leftover rw;
  assert_no_flop ~label:"list leftover" leftover rw

let test_pair_leftover_reduced _ =
  let leftover = Opt.pair_destructure_to_case wbound_pair in
  assert_bool "pv11pair leaves a var-arg redex" (has_var_arg_redex leftover);
  let rw = Opt.beta2_reduce leftover in
  assert_bool "beta2 removes every var-arg redex" (not (has_var_arg_redex rw));
  assert_same_value ~label:"pair leftover" leftover rw;
  assert_no_flop ~label:"pair leftover" leftover rw

let test_single_use_var_inlined _ =
  let term =
    app
      (lam "x" (app (lam "y" (head_of (var "y"))) (var "x")))
      cons2
  in
  let rw = Opt.beta2_reduce term in
  assert_bool "single-use var redex is gone" (not (has_var_arg_redex rw));
  assert_same_value ~label:"single-use var" term rw;
  assert_no_flop ~label:"single-use var" term rw

let test_capture_refused _ =
  (* Substituting [x] for [y] under the inner [lam x] (the exact same
     name) would capture: the open redex must come back physically
     unchanged. *)
  let inner = app (lam "y" (lam "x" (var "y"))) (var "x") in
  assert_bool "capture site is a var-arg redex" (has_var_arg_redex inner);
  assert_equal ~msg:"capture-blocked redex is physically unchanged" inner
    (Opt.beta2_reduce inner);
  (* Closed: the outer binding inlines (its argument is closed) while the
     same capture still refuses inside, with an equal value. *)
  let closed = app (lam "x" inner) (int 5) in
  let expected = app (lam "y" (lam "x" (var "y"))) (int 5) in
  let rw = Opt.beta2_reduce closed in
  assert_equal ~msg:"only the sound outer redex inlines" expected rw;
  assert_bool "inner capture still refuses" (is_top_redex rw);
  assert_same_value ~label:"capture closed" closed rw;
  assert_no_flop ~label:"capture closed" closed rw

let test_nontotal_multiuse_not_duplicated _ =
  assert_bool "fixture is a top redex" (is_top_redex nontotal_multiuse);
  let rw = Opt.beta2_reduce nontotal_multiuse in
  assert_bool "non-total multi-use redex stays" (is_top_redex rw);
  assert_equal ~msg:"failing arg builtin is not duplicated" 1
    (count_builtin U.TailList rw);
  assert_equal ~msg:"reads are not duplicated" 2
    (count_builtin U.HeadList rw);
  assert_same_value ~label:"non-total multi-use" nontotal_multiuse rw;
  assert_no_flop ~label:"non-total multi-use" nontotal_multiuse rw

let test_o3_end_to_end _ =
  List.iter
    (fun (label, term) ->
      let rw = o3 term in
      assert_bool
        (label ^ ": O3 output holds no var-arg redex")
        (not (has_var_arg_redex rw));
      assert_same_value ~label term rw;
      assert_no_flop ~label term rw;
      assert_costs_no_rise ~label term rw)
    [ ("wbound list", wbound_list);
      ("wbound pair", wbound_pair);
      ("non-total multi-use", nontotal_multiuse) ]

let test_disabled_beta2_keeps_redex_and_costs _ =
  let enabled = o3 wbound_list in
  let disabled = o3_disabled_beta2 wbound_list in
  assert_bool "disabled: var-arg redex survives O3"
    (has_var_arg_redex disabled);
  assert_bool "enabled: var-arg redex is gone" (not (has_var_arg_redex enabled));
  assert_same_value ~label:"disabled vs enabled" disabled enabled;
  assert_no_flop ~label:"disabled vs enabled" disabled enabled;
  let fee_disabled = fee_of_costs (costs_of_term ~label:"disabled" disabled) in
  let fee_enabled = fee_of_costs (costs_of_term ~label:"enabled" enabled) in
  assert_bool
    (Printf.sprintf "disabled fee must exceed enabled: %.4f vs %.4f"
       fee_disabled fee_enabled)
    (fee_enabled < fee_disabled)

let test_o3_idempotent _ =
  List.iter
    (fun (label, term) ->
      let once = o3 term in
      let twice = o3 once in
      assert_equal ~msg:(label ^ ": O3 is idempotent on the regression input")
        once twice)
    [ ("wbound list", wbound_list);
      ("wbound pair", wbound_pair);
      ("non-total multiuse", nontotal_multiuse) ]

let assert_both_fail_agree ~label before after =
  assert_same_value ~label before after;
  (match
     ( Eval_reference.run (mk_program before),
       Eval_reference.run (mk_program after) )
   with
  | Eval_reference.Failure _, Eval_reference.Failure _ -> ()
  | Eval_reference.Success _, Eval_reference.Success _ ->
      assert_failure (label ^ ": expected both to fail, both succeeded")
  | _ -> assert_failure (label ^ ": reference verdicts disagree"));
  if pluc_on_path () then (
    let rc_before = pluc_exit ~label:(label ^ " before") before in
    let rc_after = pluc_exit ~label:(label ^ " after") after in
    assert_equal ~msg:(label ^ ": pluc rc before") 6 rc_before;
    assert_equal ~msg:(label ^ ": pluc rc after") 6 rc_after)

let test_div_partial_preserved _ =
  let enabled = o3 div_partial_raw in
  let disabled = o3_disabled_beta2 div_partial_raw in
  assert_both_fail_agree ~label:"division witness O3 on vs off" disabled enabled

let test_force_late_preserved _ =
  let enabled = o3 force_late_raw in
  let disabled = o3_disabled_beta2 force_late_raw in
  assert_both_fail_agree ~label:"force witness O3 on vs off" disabled enabled

let test_var_partial_strict_kept _ =
  let rw = Opt.beta2_reduce var_partial_strict_raw in
  assert_bool "Var-headed partial arg stays (top redex kept)" (is_top_redex rw);
  assert_both_fail_agree ~label:"var partial beta2" var_partial_strict_raw rw;
  let enabled = o3 var_partial_strict_raw in
  let disabled = o3_disabled_beta2 var_partial_strict_raw in
  assert_both_fail_agree ~label:"var partial O3 on vs off" disabled enabled

let test_total_lambda_head_still_inlines _ =
  let rw = Opt.beta2_reduce total_lambda_head_raw in
  let expected = case (bool false) [ int 9; add (int 0) (int 1) ] in
  assert_equal ~msg:"total lambda head inlines" expected rw;
  assert_same_value ~label:"total lambda head" total_lambda_head_raw rw;
  assert_no_flop ~label:"total lambda head" total_lambda_head_raw rw

let test_force_delay_total_still_inlines _ =
  let rw = Opt.beta2_reduce force_delay_total_raw in
  let expected = case (bool false) [ int 9; force (delay (int 1)) ] in
  assert_equal ~msg:"forced delay of total inlines" expected rw;
  assert_same_value ~label:"forced delay total" force_delay_total_raw rw;
  assert_no_flop ~label:"forced delay total" force_delay_total_raw rw

(* Span-keeper tests (round 2). *)

module Span = Cabol_uplc.Span_final_complete
module PTracker = Cabol_uplc.Position_tracker

let with_keeper_decls names f =
  Opt.set_span_keeper_decls names;
  Fun.protect ~finally:Opt.clear_span_keeper_decls f

(** Flat UPLC bytes of a closed term (pluc text rendering is
    name-sensitive; flat encoding is de Bruijn, so equal flats mean the
    terms differ only in names). Skipped when pluc is not on PATH. *)
let flat_of_term ~label term =
  (if not (pluc_on_path ()) then skip_if true "pluc not on PATH");
  match
    Pluc.with_temp_files ~prefix:"beta2_flat_" (fun input _output ->
        match Pluc.try_write_text input (pp_closed_program term) with
        | Error message -> Error message
        | Ok () ->
            let argv =
              Array.of_list [ "pluc"; "--echo"; "--output-format"; "flat"; input ]
            in
            (match
               Pluc.run_contained ~program:"pluc" ~argv
                 ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
                 ~stdin:Pluc.Dev_null_stdin ~wall_seconds:60.0
                 ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
                 ~output_bytes:Pluc.max_output_bytes
             with
            | Error failure -> Error (Pluc.contained_failure_message failure)
            | Ok result -> (
                match result.Pluc.status with
                | Pluc.Signaled signal ->
                    Error (Printf.sprintf "pluc signaled %d" signal)
                | Pluc.Exited code ->
                    if code <> 0 then
                      Error (Printf.sprintf "%s: pluc flat rc=%d" label code)
                    else Ok (Bytes.to_string result.Pluc.stdout))))
  with
  | Error message -> assert_failure (label ^ ": " ^ message)
  | Ok flat -> flat

let assert_flat_equal ~label before after =
  let flat_before = flat_of_term ~label:(label ^ " before") before in
  let flat_after = flat_of_term ~label:(label ^ " after") after in
  assert_equal ~msg:(label ^ ": flat bytes differ with/without the keeper")
    flat_before flat_after

let mappings_of_term ~loc_map term =
  let _, enhanced =
    Span.generate_complete ~pretty:false ~use_locs:[] ~loc_map
      ~synthetic_names:(Hashtbl.create 1) term
  in
  Span.enhanced_to_source_map enhanced

let has_decl_entry ~loc name mappings =
  List.exists
    (fun (m : PTracker.mapping) ->
      m.source_loc = loc && m.name = Some name)
    mappings

let test_keeper_single_use_renamed _ =
  let rw =
    with_keeper_decls [ "TX-INFO" ] (fun () -> Opt.beta2_reduce keeper_single_use)
  in
  assert_equal ~msg:"keeper renames the surviving binder to TX_INFO"
    keeper_single_use_renamed rw;
  let plain =
    with_keeper_decls [] (fun () -> Opt.beta2_reduce keeper_single_use)
  in
  assert_equal ~msg:"without decls beta2 substitutes the binder away"
    keeper_single_use_plain plain;
  assert_same_value ~label:"keeper single use" plain rw;
  assert_no_flop ~label:"keeper single use" plain rw;
  assert_flat_equal ~label:"keeper single use" plain rw;
  assert_bool "keeper map keeps the TX_INFO declaration span"
    (has_decl_entry ~loc:keeper_loc "TX_INFO"
       (mappings_of_term ~loc_map:[ ("TX-INFO", keeper_loc) ] rw));
  assert_bool "plain map has no TX_INFO declaration span"
    (not
       (List.exists
          (fun (m : PTracker.mapping) -> m.source_loc = keeper_loc)
          (mappings_of_term ~loc_map:[ ("TX-INFO", keeper_loc) ] plain)))

let test_keeper_multi_use_renamed _ =
  let rw =
    with_keeper_decls [ "TX-INFO" ] (fun () -> Opt.beta2_reduce keeper_multi_use)
  in
  assert_equal ~msg:"keeper renames the surviving binder (multi-use)"
    keeper_multi_use_renamed rw;
  let plain =
    with_keeper_decls [] (fun () -> Opt.beta2_reduce keeper_multi_use)
  in
  assert_equal ~msg:"without decls beta2 substitutes the binder away"
    keeper_multi_use_plain plain;
  assert_same_value ~label:"keeper multi use" plain rw;
  assert_no_flop ~label:"keeper multi use" plain rw;
  assert_flat_equal ~label:"keeper multi use" plain rw;
  assert_bool "keeper map keeps the TX_INFO declaration span"
    (has_decl_entry ~loc:keeper_loc "TX_INFO"
       (mappings_of_term ~loc_map:[ ("TX-INFO", keeper_loc) ] rw))

let test_keeper_generated_binder_unchanged _ =
  let rw =
    with_keeper_decls [ "TX-INFO" ] (fun () -> Opt.beta2_reduce keeper_generated)
  in
  let plain =
    with_keeper_decls [] (fun () -> Opt.beta2_reduce keeper_generated)
  in
  assert_equal ~msg:"generated binder: keeper output equals plain output" plain
    rw;
  assert_bool "beta still inlined the inner var-arg redex"
    (not (has_var_arg_redex rw));
  assert_flat_equal ~label:"keeper generated" plain rw

let test_keeper_zed_not_renamed _ =
  let rw =
    with_keeper_decls [ "TX-INFO" ] (fun () -> Opt.beta2_reduce keeper_zed)
  in
  let plain =
    with_keeper_decls [] (fun () -> Opt.beta2_reduce keeper_zed)
  in
  assert_equal ~msg:"uppercase generated binder: keeper output equals plain output"
    plain rw

let test_keeper_app_arg_source_binder_kept _ =
  let rw =
    with_keeper_decls [ "SCRIPT-INFO" ] (fun () ->
        Opt.beta2_reduce keeper_app_arg)
  in
  assert_bool "strictness-declined app-arg redex stays" (is_top_redex rw);
  assert_equal ~msg:"binder keeps its source name" keeper_app_arg rw;
  assert_same_value ~label:"keeper app arg" keeper_app_arg rw;
  assert_no_flop ~label:"keeper app arg" keeper_app_arg rw

let suite =
  "o3 beta2 post-single-shot round" >::: [
    "pv11list leftover reduced" >:: test_list_leftover_reduced;
    "pv11pair leftover reduced" >:: test_pair_leftover_reduced;
    "single-use var redex inlined" >:: test_single_use_var_inlined;
    "capture refused" >:: test_capture_refused;
    "non-total multi-use not duplicated" >:: test_nontotal_multiuse_not_duplicated;
    "O3 end to end removes var redexes" >:: test_o3_end_to_end;
    "disabled beta2 keeps redex and costs" >:: test_disabled_beta2_keeps_redex_and_costs;
    "O3 idempotent on regression inputs" >:: test_o3_idempotent;
    "division witness preserved (beta2 on vs off)" >:: test_div_partial_preserved;
    "force witness preserved (beta2 on vs off)" >:: test_force_late_preserved;
    "var-headed partial arg kept strict" >:: test_var_partial_strict_kept;
    "total lambda head still inlines" >:: test_total_lambda_head_still_inlines;
    "forced delay of total still inlines" >:: test_force_delay_total_still_inlines;
    "keeper renames surviving source binder" >:: test_keeper_single_use_renamed;
    "keeper renames multi-use source binder" >:: test_keeper_multi_use_renamed;
    "keeper leaves generated binder alone" >:: test_keeper_generated_binder_unchanged;
    "keeper leaves uppercase generated binder alone" >:: test_keeper_zed_not_renamed;
    "keeper keeps strictness-declined app-arg binder" >:: test_keeper_app_arg_source_binder_kept;
  ]

let () = run_test_tt_main suite
