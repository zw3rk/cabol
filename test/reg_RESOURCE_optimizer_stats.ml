(** reg_RESOURCE — RESOURCE-1: the CPS optimizer's process-global
    counters are serialized across whole-level calls.

    Original repro: [Optimize.stats] is one mutable record;
    [optimize_at_level] called [reset_stats] and the passes bumped the
    counters with no lock, so two overlapping O1 compiles interleaved
    reset with increments and the published counter mixed both runs
    (up to 2× a single call's count). The fix holds [optimize_mutex]
    across reset→passes→report, so the global counter never exceeds
    what one call produces.

    The suite pins two properties:
    + single-threaded, one O1 run over [width] chained simple-value
      lets reports exactly [width] substitutions and folds the body to
      the value (the test's premise — passes pre- and post-fix);
    + under two hammering domains the snapshot taken right after each
      call returns never exceeds [width]. Pre-fix this fails: the other
      domain's increments accumulate on the same reset epoch (observed
      snapshots up to ~2× [width] on this machine). Post-fix the
      counter is reset to 0 and incremented exactly [width] times per
      atomic call, so no snapshot can exceed [width] — the assertion is
      exact, not statistical.
    (O1 prints one stderr line per call when substitutions fire; the
    contention loop runs with stderr on /dev/null and restores it.) *)

open OUnit2

let width = 400

let build_prog () =
  let open Cabol_cps.Cps_ast in
  let rec chain i =
    if i > width then TVar "x1"
    else TLet ("x" ^ string_of_int i, TValue (VInt i), chain (i + 1))
  in
  { name = "resource-test"; params = []; body = chain 1; var_encodings = [] }

let run_once () =
  let prog = build_prog () in
  let optimized =
    Cabol_cps.Optimize.optimize_at_level Cabol_common.Optimization_level.O1
      prog
  in
  (optimized, Cabol_cps.Optimize.stats.substitutions)

let rec unwrap = function
  | Cabol_cps.Cps_ast.TLocated (_, t) -> unwrap t
  | t -> t

let test_single_threaded_exact _ =
  let optimized, count = run_once () in
  assert_equal ~printer:string_of_int width count;
  let body_shape =
    match unwrap optimized.Cabol_cps.Cps_ast.body with
    | Cabol_cps.Cps_ast.TValue (Cabol_cps.Cps_ast.VInt i) ->
        "VInt " ^ string_of_int i
    | _ -> "<not a value>"
  in
  assert_equal "VInt 1" body_shape

let with_stderr_to_null f =
  let null_fd = Unix.openfile "/dev/null" [ Unix.O_WRONLY ] 0 in
  let saved = Unix.dup Unix.stderr in
  Unix.dup2 null_fd Unix.stderr;
  Fun.protect
    ~finally:(fun () ->
      Unix.dup2 saved Unix.stderr;
      Unix.close saved;
      Unix.close null_fd)
    f

let hammer iterations =
  let prog = build_prog () in
  let worst = ref 0 in
  for _ = 1 to iterations do
    ignore
      (Cabol_cps.Optimize.optimize_at_level Cabol_common.Optimization_level.O1
         prog);
    let s = Cabol_cps.Optimize.stats.substitutions in
    if s > !worst then worst := s
  done;
  !worst

let test_concurrent_counters_bounded _ =
  let worst =
    with_stderr_to_null (fun () ->
        let d1 = Domain.spawn (fun () -> hammer 60) in
        let d2 = Domain.spawn (fun () -> hammer 60) in
        let w1 = Domain.join d1 in
        let w2 = Domain.join d2 in
        max w1 w2)
  in
  assert_bool
    (Printf.sprintf
       "counter mixed two runs: snapshot %d exceeds single-call max %d" worst
       width)
    (worst <= width)

let suite =
  "RESOURCE optimizer stats"
  >::: [
        "one O1 run reports exactly its own substitutions" >:: test_single_threaded_exact;
        "concurrent O1 runs never exceed one run's count" >:: test_concurrent_counters_bounded;
      ]

let () = run_test_tt_main suite
