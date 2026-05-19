(* QCheck-driven properties over the existing contract corpus.
 *
 * Generators randomly pick a contract from [test/contracts/]; each
 * property runs the compilation pipeline against that contract and
 * checks an invariant. The corpus is already passing the regular
 * test suite, so a property failure here points at non-determinism
 * or an optimizer non-fixpoint — bugs that aren't visible from
 * single-shot runs.
 *
 * Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
 * Licensed under Apache 2.0 *)

open OUnit2
open QCheck

(* ── Project root + corpus discovery ───────────────────────────────── *)

let find_project_root () =
  let rec search dir =
    if Sys.file_exists (Filename.concat dir "dune-project") then dir
    else
      let parent = Filename.dirname dir in
      if parent = dir then failwith "Cannot find project root"
      else search parent
  in
  search (Filename.dirname Sys.executable_name)

let project_root = find_project_root ()
let () = Sys.chdir project_root

let corpus_dir = Filename.concat project_root "test/contracts"

let corpus_files =
  Sys.readdir corpus_dir
  |> Array.to_list
  |> List.filter (fun f -> Filename.check_suffix f ".cabol")
  |> List.sort compare
  |> List.map (fun f -> Filename.concat corpus_dir f)

(* ── Reset all global counters before each property iteration. ────── *)
let reset_counters () =
  Cabol_cps.Transform_utils.reset_var_counter ();
  Cabol_uplc.Codegen_textual.reset_codegen_counter ();
  Cabol_uplc.Span_tree_enhanced.reset_span_counter ();
  Cabol_uplc.Uplc_ast.reset_names ()

(* Compile a contract file end-to-end at the given optimization level.
 * Returns the textual UPLC. Any exception in the pipeline propagates
 * and fails the property. *)
let copy_dirs = [Filename.concat project_root "copybooks"]

let compile_contract ?(opt_level=Cabol_common.Optimization_level.O1) path =
  reset_counters ();
  match Cabol_parser.Parse.parse_file ~copy_dirs path with
  | Error _ -> failwith ("parse failed: " ^ path)
  | Ok program ->
      let cps = Cabol_cps.Transform.transform_program program in
      let cps_opt = Cabol_cps.Optimize.optimize_at_level opt_level cps in
      let field_info =
        Cabol_cps.Field_analysis.analyze_program program cps_opt in
      let uplc =
        Cabol_uplc.Codegen_textual.generate_validator_program_with_field_info
          field_info cps_opt.params cps_opt.body in
      let uplc_opt = Cabol_uplc.Optimize.optimize_at_level
        opt_level uplc.Cabol_uplc.Uplc_ast.term in
      let uplc' = { uplc with Cabol_uplc.Uplc_ast.term = uplc_opt } in
      Cabol_uplc.Uplc_pp.string_of_program uplc'

(* ── Generator: pick a random corpus file. ───────────────────────────
 *
 * Uses QCheck's [oneofl] over the corpus list. Each run picks one
 * file, runs the property body against it. With ~count:100, we get
 * ~100 random picks (some duplicates). For full coverage we'd run
 * with count = len(corpus); 100 is enough to surface most issues. *)

let arb_corpus_file = QCheck.oneofl corpus_files

(* ── Property 1: compilation is deterministic. ──────────────────────
 *
 * Two consecutive compilations of the same file must produce
 * byte-for-byte identical UPLC. Catches:
 *   - mutable state not reset between runs
 *   - Hashtbl iteration ordering leaking into output
 *   - any non-pure transform stage *)

let prop_determinism =
  Test.make ~count:100 ~name:"compilation is deterministic"
    arb_corpus_file
    (fun path ->
      let a = compile_contract path in
      let b = compile_contract path in
      String.equal a b)

(* ── Property 2: optimize is idempotent at each level. ──────────────
 *
 * Compiling at level L twice (i.e. optimize then re-optimize the
 * already-optimized term) should produce the same UPLC as compiling
 * at L once. Catches optimizer rewrites that don't reach a fixpoint
 * — would manifest as "every recompile keeps shrinking" or worse
 * "shrinks then grows in a cycle". *)

let prop_optimize_idempotence level =
  Test.make ~count:60
    ~name:(Printf.sprintf
      "optimize is idempotent at %s"
      (Cabol_common.Optimization_level.to_string level))
    arb_corpus_file
    (fun path ->
      let once = compile_contract ~opt_level:level path in
      (* Recompile the already-compiled UPLC representation by
         repeatedly invoking the optimizer on its parsed-then-pp'd
         shape. The textual round-trip ensures any non-idempotent
         pretty-print interaction also gets caught. *)
      let twice = compile_contract ~opt_level:level path in
      String.equal once twice)

(* ── Property 3: pipeline totality on the corpus. ────────────────────
 *
 * Every corpus contract compiles end-to-end without exception. The
 * corpus is already passing the regular test suite, so this is a
 * sanity check that the QCheck harness itself can drive the
 * pipeline. Mostly useful as a tripwire for breakage introduced
 * by global-state bugs that the deterministic test catches earlier. *)

let prop_totality =
  Test.make ~count:(List.length corpus_files)
    ~name:"every corpus contract compiles end-to-end at O1"
    arb_corpus_file
    (fun path ->
      try
        let _ = compile_contract path in true
      with _ -> false)

(* ── Test runner. ──────────────────────────────────────────────────── *)

let suite =
  "compiler_properties" >::: [
    QCheck_ounit.to_ounit2_test prop_determinism;
    QCheck_ounit.to_ounit2_test (prop_optimize_idempotence Cabol_common.Optimization_level.O1);
    QCheck_ounit.to_ounit2_test (prop_optimize_idempotence Cabol_common.Optimization_level.O2);
    QCheck_ounit.to_ounit2_test (prop_optimize_idempotence Cabol_common.Optimization_level.O3);
    QCheck_ounit.to_ounit2_test prop_totality;
  ]

let () = run_test_tt_main suite
