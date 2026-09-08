open OUnit2
module P = Cabol_pascard.Pascard
module V = Cabol_pascard.Canonical_v2
module K = Cabol_pascard.Pascore
module U = Cabol_uplc.Uplc_ast
module A = Cabol_common.Ast
module L = Cabol_common.Optimization_level

let source = "program Repeated;\nparams Context\npurpose spending\nconst owner: PaymentKeyHash = \"abababababababababababababababababababababababababababab\";\nbegin\n  require Context.Tx.SignedBy(owner);\n    require Context.Validity.StartsAtOrAfter(1000);\n  accept\nend.\n"

let filename = "b05/repeated.pascard"
let origins term =
  let rec walk inherited = function
    | U.TLocated (loc, body) -> walk (Some loc) body
    | U.Var (U.Name (name, _)) when name = "ctx" || name = "Context" ->
        Option.to_list inherited
    | U.Apply (f, x) -> walk inherited f @ walk inherited x
    | U.Lambda (_, body) | U.Delay body | U.Force body -> walk inherited body
    | U.Var _ | U.Constant _ | U.Error | U.Builtin _ -> []
  in walk None term
let artifact outcome =
  match outcome.Cabol_backend.Compile.artifacts with
  | Some a -> a
  | None -> assert_failure (String.concat "\n" (List.map Cabol_backend.Diagnostic.to_string outcome.diagnostics))
let test_canonical_optimized_origins _ =
  List.iter (fun level ->
    let config = { (Cabol_backend.Backend_config.default ()) with optimization = level } in
    let a = artifact (V.compile_source ~config ~filename ~output_file:"b05/exact.uplc" source) in
    assert_equal level a.effective_optimization;
    let uses = origins a.uplc_program.term in
    List.iter (fun (line,col) -> assert_bool
      (Printf.sprintf "missing exact Context occurrence %d:%d at %s" line col (L.to_string level))
      (List.exists (fun loc -> loc.A.filename = filename && loc.line_start = line && loc.col_start = col && loc.col_end = col + 7) uses)) [6,11;7,13]
  ) [L.O0;O1;O2;O3]
let () = run_test_tt_main ("b05-source-occurrences" >::: [
  "canonical origins survive O0 through O3" >:: test_canonical_optimized_origins])
