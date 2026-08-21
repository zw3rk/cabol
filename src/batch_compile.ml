(** Batch compilation support for CABOL *)

open Cli_args

(** Reset all global counters per file so batch output is deterministic
    and matches standalone [cabol compile]. *)
let reset_all_counters () =
  Cabol_cps.Transform_utils.reset_var_counter ();
  Cabol_uplc.Span_tree_enhanced.reset_span_counter ();
  Cabol_uplc.Uplc_ast.reset_names ()

let chop_extension_or_identity path =
  try Filename.chop_extension path with Invalid_argument _ -> path

let midnight_output_dir output_file =
  chop_extension_or_identity output_file ^ ".midnight"

let print_validation_errors file errors =
  let has_errors = ref false in
  List.iter
    (fun (err : Cabol_validation.Validator.validation_error) ->
      let severity =
        match err.severity with
        | Cabol_validation.Validator.Error ->
            has_errors := true;
            "error"
        | Cabol_validation.Validator.Warning -> "warning"
        | Cabol_validation.Validator.Info -> "info"
      in
      Printf.eprintf "%s:%d:%d: %s: [%s] %s\n" file err.location.line_start
        err.location.col_start severity err.code err.message)
    errors;
  !has_errors

let print_type_warnings warnings =
  List.iter
    (fun (w : Cabol_validation.Type_checker.warning) ->
      Printf.eprintf "%s:%d:%d: warning: [%s] %s\n" w.w_loc.filename
        w.w_loc.line_start w.w_loc.col_start w.w_code w.w_message)
    warnings

let print_midnight_diagnostic (diag : Cabol_midnight.Midnight_ir.diagnostic) =
  let severity = Cabol_midnight.Midnight_ir.severity_to_string diag.severity in
  let loc = diag.loc in
  if loc.line_start > 0 then
    Printf.eprintf "%s:%d:%d: %s: [%s] %s\n" loc.filename loc.line_start
      loc.col_start severity diag.code diag.message
  else
    Printf.eprintf "%s: [%s] %s\n" severity diag.code diag.message

let load_midnight_official_serializer_pin = function
  | None -> Ok None
  | Some path ->
      Cabol_midnight.Direct_zkir_emit.official_serializer_pin_from_file path
      |> Result.map Option.some

let validate_for_batch file program =
  match Cabol_validation.Validator.validate_program program with
  | Cabol_validation.Validator.Valid ->
      print_type_warnings (Cabol_validation.Type_checker.check_program program);
      Ok ()
  | Cabol_validation.Validator.Invalid errors ->
      if print_validation_errors file errors then Error "validation failed"
      else (
        print_type_warnings (Cabol_validation.Type_checker.check_program program);
        Ok ())

let build_source_map_locs ~program ~output_file :
    Cabol_backend.Backend_input.source_map_locs =
  let decl_locs, use_locs =
    Cabol_cps.Add_locations_enhanced.build_split_loc_map program
  in
  let synthetic_loc_map =
    Hashtbl.fold
      (fun k v acc -> (k, v) :: acc)
      Cabol_cps.Transform_utils.fresh_var_locs []
  in
  let loc_map = use_locs @ synthetic_loc_map @ decl_locs in
  let use_site_names =
    let from_use = List.map fst use_locs in
    Hashtbl.fold
      (fun k _ acc -> k :: acc)
      Cabol_cps.Transform_utils.fresh_var_locs from_use
  in
  { loc_map; use_locs; use_site_names; output_file }

let compile_cardano_file (opts : compile_options) file output_file program =
  let cps_prog =
    try Cabol_cps.Transform.transform_program program with
    | Cabol_cps.Transform_error.Error err ->
        Printf.eprintf "CPS transformation error in %s: %s\n" file
          (Cabol_cps.Transform_error.to_string err);
        raise (Failure "CPS transformation failed")
  in
  let field_info =
    Cabol_cps.Field_analysis.analyze_program program cps_prog
  in
  let source_map_locs =
    if opts.source_map then
      Some (build_source_map_locs ~program ~output_file)
    else None
  in
  let input : Cabol_backend.Backend_input.t =
    {
      program = cps_prog;
      source_files = [ { path = opts.input_file; content = None } ];
      field_strategy = Cabol_backend.Backend_input.Cabol_fields field_info;
      language_id = "cabol";
      language_version = "0.0.0";
      purpose = None;
      source_map_locs;
    }
  in
  let base = Cabol_backend.Backend_config.default () in
  let config : Cabol_backend.Backend_config.t =
    {
      base with
      optimization = opts.optimization_level;
      (* Batch legacy: single-line layout (pretty=false); compact when
         --source-map forces compact on the option record. *)
      pretty = (if opts.source_map then false else not opts.compact);
      validate_semantics = opts.validate;
      emit_source_map = opts.source_map;
      language_id = "cabol";
    }
  in
  let outcome = Cabol_backend.Compile.compile_from_cps config input in
  List.iter
    (fun (d : Cabol_backend.Diagnostic.t) ->
      match d.severity with
      | Cabol_backend.Diagnostic.Error ->
          Printf.eprintf "%s: %s\n" file
            (Cabol_backend.Diagnostic.to_string d)
      | Cabol_backend.Diagnostic.Warning
      | Cabol_backend.Diagnostic.Info
      | Cabol_backend.Diagnostic.Hint ->
          if opts.verbose then
            Printf.eprintf "%s: %s\n" file
              (Cabol_backend.Diagnostic.to_string d))
    outcome.diagnostics;
  match outcome.artifacts with
  | None -> Error (Printf.sprintf "backend compile failed for %s" file)
  | Some artifacts ->
      let oc = open_out output_file in
      output_string oc artifacts.uplc_text;
      close_out oc;
      if opts.source_map then begin
        match artifacts.source_map_v3 with
        | Some map_json ->
            let map_file = output_file ^ ".map" in
            let moc = open_out map_file in
            output_string moc map_json;
            close_out moc
        | None ->
            raise
              (Failure
                 (Printf.sprintf
                    "source map requested but backend returned none for %s"
                    file))
      end;
      if opts.verbose then Printf.eprintf "Wrote %s\n" output_file;
      Ok ()

let compile_midnight_file (opts : compile_options) output_file program =
  let output_dir = midnight_output_dir output_file in
  if opts.source_map then
    Printf.eprintf
      "warning: [MIDNIGHT-SOURCEMAP-SKIP] --source-map is Cardano UPLC-only; Midnight artifacts carry source spans in contract.midnight-ir.json.\n";
  let result =
    match
      load_midnight_official_serializer_pin
        opts.midnight_official_serializer_pin
    with
    | Error msg ->
        raise
          (Failure
             (Printf.sprintf
                "MIDNIGHT-SERIALIZER-PIN-001: %s" msg))
    | Ok official_serializer_pin ->
        Cabol_midnight.Backend.compile_to_directory
          ?official_serializer_pin ~backend_mode:opts.midnight_backend
          ?managed_reference_root:opts.midnight_managed_reference_root
          ~output_dir program
  in
  List.iter print_midnight_diagnostic result.diagnostics;
  if opts.verbose then Printf.eprintf "Wrote Midnight artifacts %s\n" output_dir;
  if opts.midnight_summary_json then
    Printf.printf "%s\n%!" (Cabol_midnight.Cli_summary.to_string result);
  if Cabol_midnight.Backend.has_errors result then
    Error "Midnight artifact generation failed"
  else Ok ()

(** Compile a single file, returning true on success *)
let compile_file_to (compile_opts : compile_options) file output_file =
  let opts : compile_options =
    { compile_opts with input_file = file; output = File output_file }
  in

  try
    reset_all_counters ();
    match Cabol_parser.Parse.parse_file ~copy_dirs:opts.copy_dirs opts.input_file with
    | Ok program -> (
        match validate_for_batch file program with
        | Error msg -> Error msg
        | Ok () -> (
            match program.Cabol_common.Ast.environment.node.compiler_target with
            | Cabol_common.Ast.MidnightZkirV1 ->
                compile_midnight_file opts output_file program
            | Cabol_common.Ast.CardanoUplcV3 ->
                if opts.midnight_summary_json then
                  Error
                    "MIDNIGHT-SUMMARY-001: --midnight-summary-json requires COMPILER-TARGET. MIDNIGHT-ZKIR-V1"
                else compile_cardano_file opts file output_file program))
    | Error err ->
        Cabol_parser.Parse.print_error err;
        Error (Printf.sprintf "Parse error in %s" file)
  with
  | Failure msg -> Error msg
  | e -> Error (Printexc.to_string e)

(** Run batch compilation *)
let run_batch opts =
  (* Find all files matching the pattern *)
  let files = 
    let pattern = opts.input_pattern in
    (* Simple implementation - find all .cabol files in directory *)
    let rec find_files dir =
      try
        let entries = Sys.readdir dir in
        Array.fold_left (fun acc entry ->
          let path = Filename.concat dir entry in
          if Sys.is_directory path then
            acc @ find_files path
          else if Filename.check_suffix entry ".cabol" then
            path :: acc
          else
            acc
        ) [] entries
      with Sys_error _ -> []
    in
    
    if Sys.is_directory pattern then
      find_files pattern
    else if Filename.check_suffix pattern ".cabol" then
      [pattern]
    else
      (* Find in directory *)
      let dir = if pattern = "*.cabol" then "." else Filename.dirname pattern in
      find_files dir
  in
  
  if files = [] then begin
    Printf.eprintf "No .cabol files found in pattern: %s\n" opts.input_pattern;
    exit 1
  end;
  
  Printf.eprintf "Found %d files to compile\n" (List.length files);
  
  (* Ensure output directory exists *)
  if not (Sys.file_exists opts.output_dir) then
    Unix.mkdir opts.output_dir 0o755;
  
  (* Compile options template *)
  let compile_opts = {
    input_file = "";  (* Will be set per file *)
    output = Stdout;  (* Will be set per file *)
    source_map = opts.source_map;
    source_map_file = None;
    optimization_level = opts.optimization_level;
    compact = opts.source_map;
    pretty = false;  (* batch mode keeps the legacy single-line layout *)
    copy_dirs = opts.copy_dirs;
    validate = opts.validate;
    verbose = opts.verbose;
    midnight_backend = opts.midnight_backend;
    midnight_managed_reference_root = opts.midnight_managed_reference_root;
    midnight_official_serializer_pin = opts.midnight_official_serializer_pin;
    midnight_summary_json = opts.midnight_summary_json;
    blaster_dir = None;
    blaster_prep_fuel = 10000;
    blaster_solver_timeout = 10;
  } in
  
  (* Compile each file *)
  let results = List.map (fun file ->
    let base = Filename.basename (Filename.chop_extension file) in
    let output_file = Filename.concat opts.output_dir (base ^ ".uplc") in
    
    if opts.verbose then
      Printf.eprintf "Compiling %s\n" file;
    
    match compile_file_to compile_opts file output_file with
    | Ok () -> (file, true, "")
    | Error msg -> (file, false, msg)
  ) files in
  
  (* Summary *)
  let successes = List.filter (fun (_, ok, _) -> ok) results in
  let failures = List.filter (fun (_, ok, _) -> not ok) results in
  
  Printf.eprintf "\nBatch compilation complete: %d/%d succeeded\n"
    (List.length successes) (List.length files);

  if failures <> [] then begin
    Printf.eprintf "\nFailed files:\n";
    List.iter (fun (file, _, msg) ->
      Printf.eprintf "  %s: %s\n" file msg
    ) failures;
    (* S7 exit-code honesty: a batch with any failed file must fail CI,
       not report success. Previously this printed the failure summary and
       returned normally, so `cabol batch` exited 0 even when every file
       failed. *)
    exit 1
  end
