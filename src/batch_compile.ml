(** Batch compilation support for CABOL

    M10: CLI helpers shared with [cabol.ml] live in [Cli_support]. *)

open Cli_args

let midnight_output_dir output_file =
  Cli_support.chop_extension_or_identity output_file ^ ".midnight"

let require_type_safe program =
  match Cabol_validation.Type_checker.check_program program with
  | [] -> Ok ()
  | issues ->
      Cli_support.print_type_errors issues;
      Error "type checking failed"

let validate_for_batch file program =
  match Cabol_validation.Validator.validate_program program with
  | Cabol_validation.Validator.Valid ->
      require_type_safe program
  | Cabol_validation.Validator.Invalid errors ->
      if Cli_support.print_validation_errors file errors
      then Error "validation failed"
      else require_type_safe program

let compile_cardano_file (opts : compile_options) file output_file program =
  let cps_prog, synthetic_loc_map =
    try Cabol_cps.Transform.transform_program_with_locations program with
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
      Some
        (Cli_support.build_source_map_locs ~program ~synthetic_loc_map ~output_file)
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
      Cli_support.load_midnight_official_serializer_pin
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
  List.iter Cli_support.print_midnight_diagnostic result.diagnostics;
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
  (* Find all files matching the pattern.
     L3: a missing path used to crash with an uncaught Sys_error (from
     [Sys.is_directory]) or collapse into "No .cabol files found",
     blaming the pattern. The three cases are now distinct: missing
     path, existing path without .cabol files, and files found. *)
  let files =
    let pattern = opts.input_pattern in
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
    let glob = String.contains pattern '*' in
    if (not glob) && not (Sys.file_exists pattern) then None
    else if Sys.is_directory pattern then Some (find_files pattern)
    else if Filename.check_suffix pattern ".cabol" then Some [ pattern ]
    else
      (* Find in directory *)
      let dir = if pattern = "*.cabol" then "." else Filename.dirname pattern in
      Some (find_files dir)
  in

  let files =
    match files with
    | None ->
        Printf.eprintf "Input path does not exist: %s\n" opts.input_pattern;
        exit 1
    | Some [] ->
        Printf.eprintf "No .cabol files found in pattern: %s\n"
          opts.input_pattern;
        exit 1
    | Some files -> files
    in
  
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
