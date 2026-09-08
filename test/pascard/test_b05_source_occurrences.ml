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
    let positions = List.filter_map (fun loc ->
      if loc.A.line_start = 6 || loc.line_start = 7 then Some (loc.line_start,loc.col_start) else None) uses in
    assert_equal ~msg:"each occurrence retains its own position after UPLC reordering"
      [7,13;6,11] positions;

    List.iter (fun (line,col) -> assert_bool
      (Printf.sprintf "missing exact Context occurrence %d:%d at %s" line col (L.to_string level))
      (List.exists (fun loc -> loc.A.filename = filename && loc.line_start = line && loc.col_start = col && loc.col_end = col + 7) uses)) [6,11;7,13]
  ) [L.O0;O1;O2;O3]

let rec erase = function
  | U.TLocated (_, body) -> erase body
  | U.Apply (f, x) -> U.Apply (erase f, erase x)
  | U.Lambda (name, body) -> U.Lambda (name, erase body)
  | U.Delay body -> U.Delay (erase body)
  | U.Force body -> U.Force (erase body)
  | (U.Var _ | U.Constant _ | U.Error | U.Builtin _) as term -> term

let mapped_context_positions ?(use_locs = []) term =
  let _, mappings = Cabol_uplc.Span_final_complete.generate_complete
    ~loc_map:[] ~use_locs ~synthetic_names:(Hashtbl.create 1) term in
  List.filter_map (function
    | Cabol_uplc.Span_flatten_stack.SourceMapping { name = Some "ctx"; loc; _ } when loc.A.filename = filename ->
        Some (loc.A.line_start,loc.col_start)
    | _ -> None) mappings

let test_derived_map_and_bytes _ =
  List.iter (fun level ->
    let config = { (Cabol_backend.Backend_config.default ()) with optimization = level } in
    let a = artifact (V.compile_source ~config ~filename ~output_file:"b05/exact.uplc" source) in
    let raw = { a.uplc_program with term = erase a.uplc_program.term } in
    assert_equal ~msg:"locations do not change serialized UPLC"
      (Cabol_uplc.Uplc_pp.string_of_program_compact raw)
      (Cabol_uplc.Uplc_pp.string_of_program_compact a.uplc_program);
    let positions = mapped_context_positions a.uplc_program.term
      |> List.filter (fun (line, _) -> line = 6 || line = 7) in
    assert_equal ~msg:"derived mapping follows the term's reordered use sites"
      ~printer:(fun ps -> String.concat "," (List.map (fun (line,col) -> Printf.sprintf "%d:%d" line col) ps))
      [7,13;6,11] positions;
    assert_equal ~msg:"erased nodes cannot manufacture derived occurrences"
      [] (mapped_context_positions raw.term);
    let explicit = A.{ filename; line_start = 99; line_end = 99; col_start = 2; col_end = 9 } in
    let explicit_positions = mapped_context_positions ~use_locs:["ctx",explicit] a.uplc_program.term in
    assert_equal ~msg:"explicit use evidence overrides uses while leaving the structural parameter origin"
      ~printer:(fun ps -> String.concat "," (List.map (fun (line,col) -> Printf.sprintf "%d:%d" line col) ps))
      [3,1;99,2;99,2;99,2] explicit_positions;
    let json = Yojson.Safe.from_string (Option.get a.source_map_v3) in
    let open Yojson.Safe.Util in
    assert_equal "b05/exact.uplc" (json |> member "file" |> to_string);
    assert_equal [filename] (json |> member "sources" |> to_list |> List.map to_string)
  ) [L.O0;O1;O2;O3]


let record_source = String.concat "\n" [
  "program RecordOccurrences;";
  "plutus v3";
  "purpose spending";
  "type VestingDatum record beneficiary:PubKeyHash deadline:Integer";
  "params Context: ScriptContext of VestingDatum";
  "redeemer _";
  "begin";
  "  require Context.Tx.SignedBy(Context.Datum.beneficiary);";
  "    require Context.Validity.StartsAtOrAfter(Context.Datum.deadline);";
  "  accept"; "end."; ""]
let with_record level f =
  let path = Filename.temp_file "b05-record_" ".pascard" in
  Fun.protect ~finally:(fun () -> Sys.remove path) (fun () ->
    Out_channel.with_open_text path (fun channel -> output_string channel record_source);
    let config = { (Cabol_backend.Backend_config.default ()) with optimization = level } in
    f path (artifact (P.compile_file ~config ~output_file:"b05/record.uplc" path)))
let test_record_config _ =
  List.iter (fun level -> with_record level (fun _ a ->
    assert_equal ~msg:"record route honors requested optimizer" ~printer:L.to_string level a.effective_optimization
  )) [L.O0;O1;O2;O3]
let test_record_occurrences _ =
  List.iter (fun level -> with_record level (fun path a ->
    let uses = origins a.uplc_program.term in
    List.iter (fun (line,col) -> assert_bool
      (Printf.sprintf "missing record Context use %d:%d at %s" line col (L.to_string level))
      (List.exists (fun loc -> loc.A.filename = path && loc.line_start = line && loc.col_start = col && loc.col_end = col+7) uses))
      [8,11;8,31;9,13;9,46]
  )) [L.O0;O1;O2;O3]

let () = run_test_tt_main ("b05-source-occurrences" >::: [
  "canonical origins survive O0 through O3" >:: test_canonical_optimized_origins;
  "derived maps, explicit override, and transparent bytes" >:: test_derived_map_and_bytes;
  "record route forwards optional config" >:: test_record_config;
  "record context occurrences survive O0 through O3" >:: test_record_occurrences])
