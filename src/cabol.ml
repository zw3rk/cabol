(** Main entry point for the CABOL compiler *)

open Cabol_parser
open Cli_args

let parse_command filename copy_dirs =
  match Parse.parse_and_validate_file ~copy_dirs filename with
  | Ok program ->
      Printf.printf "Successfully parsed: %s\n" filename;
      let meta = Parse.get_metadata program in
      Printf.printf "Contract: %s\n" meta.name;
      Option.iter (Printf.printf "Author: %s\n") meta.author;
      Option.iter (Printf.printf "Version: %s\n") meta.version;
      exit 0
  | Error err ->
      Parse.print_error err;
      exit 1

let ast_command filename copy_dirs =
  match Parse.parse_file ~copy_dirs filename with
  | Ok program ->
      print_string (Cabol_common.Ast_pp.show_contract program);
      print_newline ();
      exit 0
  | Error err ->
      Parse.print_error err;
      exit 1

let cps_command filename copy_dirs =
  match Parse.parse_file ~copy_dirs filename with
  | Ok program ->
      let cps_prog = Cabol_cps.Transform.transform_program program in
      (* CPS command always uses O1 optimization *)
      let optimized_prog = Cabol_cps.Optimize.optimize_at_level Cabol_common.Optimization_level.O1 cps_prog in
      Cabol_cps.Cps_pp.pp_program Format.std_formatter optimized_prog;
      Format.pp_print_newline Format.std_formatter ();
      exit 0
  | Error err ->
      Parse.print_error err;
      exit 1

let write_output output_dest content =
  match output_dest with
  | Stdout -> 
      print_string content
  | File filename ->
      (* Create parent directory if needed *)
      let dir = Filename.dirname filename in
      if not (Sys.file_exists dir) then
        Sys.mkdir dir 0o755;
      
      (* Write file *)
      let oc = open_out filename in
      output_string oc content;
      close_out oc;
      Printf.eprintf "Wrote %s\n" filename

let require_cardano_target command program =
  match program.Cabol_common.Ast.environment.node.compiler_target with
  | Cabol_common.Ast.CardanoUplcV3 -> ()
  | Cabol_common.Ast.MidnightZkirV1 ->
      Printf.eprintf
        "error: [TARGET-COMMAND] %s requires COMPILER-TARGET. CARDANO-UPLC-V3. Found MIDNIGHT-ZKIR-V1.\n"
        command;
      Printf.eprintf
        "Use `cabol compile` or `cabol batch` for Midnight artifact generation.\n";
      exit 1

(** Run [pluc --echo --output-format flat] on the given textual UPLC
    string and return the resulting flat-encoded bytes. We use a
    temporary file rather than a pipe because pluc reads its input
    file by name; the textual UPLC is usually small (<100kb) so the
    round-trip overhead is negligible.

    Raises [Failure] if [pluc] isn't on PATH or the conversion
    fails — downstream artifact generation can't be completed
    without the flat encoding, so we don't silently degrade. *)
let pluc_flat_encode uplc_text =
  let tmp_in = Filename.temp_file "cabol_bp_" ".uplc" in
  let tmp_out = Filename.temp_file "cabol_bp_" ".flat" in
  let oc = open_out tmp_in in
  output_string oc uplc_text;
  close_out oc;
  let cmd =
    Printf.sprintf "pluc --echo --output-format flat %s > %s 2>/dev/null"
      (Filename.quote tmp_in) (Filename.quote tmp_out)
  in
  let rc = Sys.command cmd in
  let bytes =
    if rc = 0 && Sys.file_exists tmp_out then begin
      let ic = open_in_bin tmp_out in
      let n = in_channel_length ic in
      let b = Bytes.create n in
      really_input ic b 0 n;
      close_in ic;
      b
    end else
      Bytes.empty
  in
  (try Sys.remove tmp_in with _ -> ());
  (try Sys.remove tmp_out with _ -> ());
  if rc <> 0 then
    failwith (Printf.sprintf
      "pluc --output-format flat failed (exit %d). \
       Ensure pluc is on PATH (e.g. via `nix develop`)." rc);
  bytes

let maybe_generate_blaster opts program uplc_text =
  match opts.Cli_args.blaster_dir with
  | None -> ()
  | Some output_dir ->
      if program.Cabol_common.Ast.verification.node.blaster_theorems = [] then
        Printf.eprintf
          "No Blaster theorems declared; skipped %s\n" output_dir
      else begin
        let flat_bytes =
          try pluc_flat_encode uplc_text with
          | Failure msg ->
              Printf.eprintf "Blaster artifact error: %s\n" msg;
              exit 1
          | e ->
              Printf.eprintf "Unexpected error during Blaster artifact generation: %s\n"
                (Printexc.to_string e);
              exit 1
        in
        (try
           Cabol_blaster.Blaster_gen.generate_with_prep_fuel
             ~program ~uplc_text ~flat_bytes ~output_dir
             ~prep_fuel:opts.Cli_args.blaster_prep_fuel
             ~solver_timeout:opts.Cli_args.blaster_solver_timeout;
           Printf.eprintf "Wrote Blaster project %s\n" output_dir
         with
         | Failure msg ->
             Printf.eprintf "Blaster generation error: %s\n" msg;
             exit 1
         | e ->
             Printf.eprintf "Unexpected error during Blaster generation: %s\n"
               (Printexc.to_string e);
             exit 1)
      end

let chop_extension_or_identity path =
  try Filename.chop_extension path with Invalid_argument _ -> path

let midnight_output_dir (opts : Cli_args.compile_options) =
  match opts.output with
  | Stdout ->
      Error
        "MIDNIGHT-ZKIR-V1 compile writes multiple artifacts; use -o DIR or omit --stdout."
  | File f ->
      let input_base = chop_extension_or_identity opts.input_file in
      let default_uplc = input_base ^ ".uplc" in
      Ok (if f = default_uplc then input_base ^ ".midnight" else f)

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

let compile_midnight_command (opts : Cli_args.compile_options) program =
  (match opts.blaster_dir with
  | None -> ()
  | Some _ -> require_cardano_target "cabol compile --blaster" program);
  if opts.source_map then
    Printf.eprintf
      "warning: [MIDNIGHT-SOURCEMAP-SKIP] --source-map is Cardano UPLC-only; Midnight artifacts carry source spans in contract.midnight-ir.json.\n";
  match midnight_output_dir opts with
  | Error msg ->
      Printf.eprintf "error: [MIDNIGHT-OUTPUT-001] %s\n" msg;
      exit 1
  | Ok output_dir ->
      let official_serializer_pin =
        match
          load_midnight_official_serializer_pin
            opts.midnight_official_serializer_pin
        with
        | Ok pin -> pin
        | Error msg ->
            Printf.eprintf "error: [MIDNIGHT-SERIALIZER-PIN-001] %s\n" msg;
            exit 1
      in
      let result =
        Cabol_midnight.Backend.compile_to_directory
          ?official_serializer_pin ~backend_mode:opts.midnight_backend
          ?managed_reference_root:opts.midnight_managed_reference_root
          ~output_dir program
      in
      List.iter print_midnight_diagnostic result.diagnostics;
      Printf.eprintf "Wrote Midnight artifacts %s\n" output_dir;
      if opts.midnight_summary_json then
        Printf.printf "%s\n%!" (Cabol_midnight.Cli_summary.to_string result);
      if Cabol_midnight.Backend.has_errors result then exit 1 else exit 0

(** Reset all global counters to ensure deterministic output.
    Without this, running multiple compilations in the same process
    (e.g. batch mode) would produce divergent variable names. *)
let reset_all_counters () =
  Cabol_cps.Transform_utils.reset_var_counter ();
  Cabol_uplc.Span_tree_enhanced.reset_span_counter ();
  Cabol_uplc.Uplc_ast.reset_names ()

(** BE-007-ROLLBACK: [CABOL_LEGACY_COMPILE=1] restores the pre-backend
    inline Cardano UPLC glue in [compile_command]. *)
let use_legacy_compile () =
  match Sys.getenv_opt "CABOL_LEGACY_COMPILE" with
  | Some "1" -> true
  | _ -> false

(** Snapshot CABOL loc tables for [Backend_input] *after* AST→CPS and
    *before* [compile_from_cps] (which clears [fresh_var_locs]). *)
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
  {
    loc_map;
    use_locs;
    use_site_names;
    output_file;
  }

let print_backend_diagnostics ~verbose
    (diags : Cabol_backend.Diagnostic.t list) =
  List.iter
    (fun (d : Cabol_backend.Diagnostic.t) ->
      match d.severity with
      | Cabol_backend.Diagnostic.Error ->
          Printf.eprintf "%s\n" (Cabol_backend.Diagnostic.to_string d)
      | Cabol_backend.Diagnostic.Warning
      | Cabol_backend.Diagnostic.Info
      | Cabol_backend.Diagnostic.Hint ->
          if verbose then
            Printf.eprintf "%s\n" (Cabol_backend.Diagnostic.to_string d))
    diags

let backend_config_of_compile_opts (opts : Cli_args.compile_options) :
    Cabol_backend.Backend_config.t =
  let base = Cabol_backend.Backend_config.default () in
  {
    base with
    optimization = opts.optimization_level;
    (* Non-map path: compact flag selects single-line; map path uses
       [pretty] alone (legacy CLI: --source-map defaults to single-line
       unless --pretty). *)
    pretty =
      (if opts.source_map then opts.pretty else not opts.compact);
    validate_semantics = opts.validate;
    emit_source_map = opts.source_map;
    language_id = "cabol";
  }

let transform_to_cps program =
  try Cabol_cps.Transform.transform_program program with
  | Cabol_cps.Transform_error.Error err ->
      Printf.eprintf "CPS transformation error: %s\n"
        (Cabol_cps.Transform_error.to_string err);
      exit 1
  | e ->
      Printf.eprintf "Unexpected error during CPS transformation: %s\n"
        (Printexc.to_string e);
      exit 1

(** Cardano UPLC via [Cabol_backend.Compile.compile_from_cps] (Phase D). *)
let compile_cardano_via_backend (opts : Cli_args.compile_options) program =
  let cps_prog = transform_to_cps program in
  (* Field analysis needs the CABOL AST. Analyze on the post-transform
     program; [compile_from_cps] applies CPS opt once (avoid pre-opt
     here so we do not double-run / double-log the optimizer). Extra
     unused fields in [field_info] do not change codegen of remaining
     [TSelect]s. *)
  let field_info =
    Cabol_cps.Field_analysis.analyze_program program cps_prog
  in
  let output_file_for_map =
    match opts.output with File f -> f | Stdout -> "stdout"
  in
  let source_map_locs =
    if opts.source_map then
      Some (build_source_map_locs ~program ~output_file:output_file_for_map)
    else None
  in
  let input : Cabol_backend.Backend_input.t =
    {
      program = cps_prog;
      source_files =
        [ { path = opts.input_file; content = None } ];
      field_strategy = Cabol_backend.Backend_input.Cabol_fields field_info;
      language_id = "cabol";
      language_version = "0.0.0";
      purpose = None;
      source_map_locs;
    }
  in
  let config = backend_config_of_compile_opts opts in
  let outcome = Cabol_backend.Compile.compile_from_cps config input in
  print_backend_diagnostics ~verbose:opts.verbose outcome.diagnostics;
  match outcome.artifacts with
  | None -> exit 1
  | Some artifacts ->
      if opts.validate && opts.verbose then
        Printf.eprintf "UPLC validation passed\n";
      write_output opts.output artifacts.uplc_text;
      maybe_generate_blaster opts program artifacts.uplc_text;
      if opts.source_map then begin
        let map_filename =
          match opts.source_map_file with
          | Some f -> f
          | None -> (
              match opts.output with
              | File f -> f ^ ".map"
              | Stdout ->
                  let base = Filename.chop_extension opts.input_file in
                  base ^ ".uplc.map")
        in
        match artifacts.source_map_v3 with
        | Some map_json ->
            write_output (File map_filename) map_json;
            Printf.eprintf "Wrote source map %s\n" map_filename
        | None ->
            Printf.eprintf
              "error: [BE-SOURCEMAP] source map requested but backend \
               returned none\n";
            exit 1
      end;
      exit 0

(** Pre-backend inline Cardano UPLC path (BE-007-ROLLBACK). *)
let compile_cardano_legacy (opts : Cli_args.compile_options) program =
  let cps_prog = transform_to_cps program in
  let final_prog =
    Cabol_cps.Optimize.optimize_at_level opts.optimization_level cps_prog
  in
  let cps_check = Cabol_cps.Cps_validator.validate_program final_prog in
  if cps_check.errors <> [] then begin
    Printf.eprintf "CPS well-formedness errors:\n";
    List.iter
      (fun err ->
        Printf.eprintf "  - %s\n" (Cabol_cps.Cps_validator.string_of_issue err))
      cps_check.errors;
    exit 1
  end;
  let field_info =
    Cabol_cps.Field_analysis.analyze_program program final_prog
  in
  let uplc_prog =
    Cabol_uplc.Codegen_textual.generate_validator_program_with_field_info
      field_info final_prog.params final_prog.body
  in
  let structural_result =
    Cabol_uplc.Structural_validator.validate_program_structure uplc_prog
  in
  if structural_result.errors <> [] then begin
    Printf.eprintf "UPLC structural errors:\n";
    List.iter
      (fun err ->
        Printf.eprintf "  - %s\n"
          (Cabol_uplc.Structural_validator.string_of_structural_issue err))
      structural_result.errors;
    exit 1
  end;
  if opts.verbose && structural_result.warnings <> [] then begin
    Printf.eprintf "UPLC structural warnings:\n";
    List.iter
      (fun warn ->
        Printf.eprintf "  - %s\n"
          (Cabol_uplc.Structural_validator.string_of_structural_issue warn))
      structural_result.warnings
  end;
  let optimized_term =
    Cabol_uplc.Optimize.optimize_at_level opts.optimization_level
      uplc_prog.Cabol_uplc.Uplc_ast.term
  in
  let uplc_prog =
    { uplc_prog with Cabol_uplc.Uplc_ast.term = optimized_term }
  in
  let post_opt_result =
    Cabol_uplc.Structural_validator.validate_program_structure uplc_prog
  in
  if post_opt_result.errors <> [] then begin
    Printf.eprintf
      "UPLC structural errors after optimization (compiler bug):\n";
    List.iter
      (fun err ->
        Printf.eprintf "  - %s\n"
          (Cabol_uplc.Structural_validator.string_of_structural_issue err))
      post_opt_result.errors;
    exit 1
  end;
  if opts.validate then begin
    match Cabol_uplc.Validator.validate_program uplc_prog with
    | Cabol_uplc.Validator.Invalid errors ->
        Printf.eprintf "UPLC validation failed:\n";
        List.iter
          (fun err ->
            Printf.eprintf "  - %s\n"
              (Cabol_uplc.Validator.string_of_validation_error err))
          errors;
        exit 1
    | Cabol_uplc.Validator.Valid ->
        if opts.verbose then Printf.eprintf "UPLC validation passed\n"
  end;
  if opts.source_map then begin
    let decl_locs, use_locs =
      Cabol_cps.Add_locations_enhanced.build_split_loc_map program
    in
    let synthetic_loc_map =
      Hashtbl.fold
        (fun k v acc -> (k, v) :: acc)
        Cabol_cps.Transform_utils.fresh_var_locs []
    in
    let loc_map = use_locs @ synthetic_loc_map @ decl_locs in
    let synthetic_names =
      let tbl = Hashtbl.create 256 in
      List.iter (fun (k, _) -> Hashtbl.replace tbl k ()) use_locs;
      Hashtbl.iter
        (fun k _ -> Hashtbl.replace tbl k ())
        Cabol_cps.Transform_utils.fresh_var_locs;
      tbl
    in
    let uplc_text, enhanced_mappings =
      Cabol_uplc.Span_final_complete.generate_complete ~pretty:opts.pretty
        ~use_locs ~loc_map ~synthetic_names
        uplc_prog.Cabol_uplc.Uplc_ast.term
    in
    let mappings =
      Cabol_uplc.Span_final_complete.enhanced_to_source_map enhanced_mappings
    in
    write_output opts.output uplc_text;
    maybe_generate_blaster opts program uplc_text;
    let map_filename =
      match opts.source_map_file with
      | Some f -> f
      | None -> (
          match opts.output with
          | File f -> f ^ ".map"
          | Stdout ->
              let base = Filename.chop_extension opts.input_file in
              base ^ ".uplc.map")
    in
    let output_file =
      match opts.output with File f -> f | Stdout -> "stdout"
    in
    let source_map_content =
      Cabol_uplc.Source_map_v3.generate ~input_file:opts.input_file
        ~output_file ~mappings
    in
    write_output (File map_filename) source_map_content;
    Printf.eprintf "Wrote source map %s\n" map_filename
  end else begin
    let uplc_content =
      if opts.compact then
        Cabol_uplc.Uplc_pp.string_of_program_compact uplc_prog
      else Cabol_uplc.Uplc_pp.string_of_program uplc_prog
    in
    write_output opts.output uplc_content;
    maybe_generate_blaster opts program uplc_content
  end;
  exit 0

let compile_command (opts : Cli_args.compile_options) =
  reset_all_counters ();
  match Parse.parse_file ~copy_dirs:opts.copy_dirs opts.input_file with
  | Ok program ->
      (* Run semantic validation before compilation *)
      (match Cabol_validation.Validator.validate_program program with
       | Cabol_validation.Validator.Valid -> ()
       | Cabol_validation.Validator.Invalid errors ->
           let has_errors = ref false in
           List.iter
             (fun (err : Cabol_validation.Validator.validation_error) ->
               let severity_str =
                 match err.severity with
                 | Cabol_validation.Validator.Error ->
                     has_errors := true;
                     "error"
                 | Cabol_validation.Validator.Warning -> "warning"
                 | Cabol_validation.Validator.Info -> "info"
               in
               Printf.eprintf "%s: [%s] %s\n" severity_str err.code
                 err.message)
             errors;
           if !has_errors then exit 1);

      (* Run type checker — reports warnings only, never blocks compilation *)
      let type_warnings =
        Cabol_validation.Type_checker.check_program program
      in
      if type_warnings <> [] then
        List.iter
          (fun (w : Cabol_validation.Type_checker.warning) ->
            Printf.eprintf "%s:%d:%d: warning: [%s] %s\n" w.w_loc.filename
              w.w_loc.line_start w.w_loc.col_start w.w_code w.w_message)
          type_warnings;

      if
        program.Cabol_common.Ast.environment.node.compiler_target
        = Cabol_common.Ast.MidnightZkirV1
      then compile_midnight_command opts program;

      if opts.midnight_summary_json then begin
        Printf.eprintf
          "error: [MIDNIGHT-SUMMARY-001] --midnight-summary-json requires \
           COMPILER-TARGET. MIDNIGHT-ZKIR-V1.\n";
        exit 1
      end;

      if use_legacy_compile () then compile_cardano_legacy opts program
      else compile_cardano_via_backend opts program
  | Error err ->
      Parse.print_error err;
      exit 1

let preprocess_command filename copy_dirs =
  try
    (* Read file content *)
    let channel = open_in filename in
    let content = really_input_string channel (in_channel_length channel) in
    close_in channel;
    
    (* Preprocess to expand COPY statements *)
    let preprocessed = 
      try
        Cabol_preprocessor.Preprocessor.preprocess_file ~copy_dirs ~filename ~content
      with
      | Cabol_preprocessor.Preprocessor.CopyFileNotFound name ->
          Printf.eprintf "Error: Copybook not found: %s\n" name;
          exit 1
      | Cabol_preprocessor.Preprocessor.CircularCopy files ->
          Printf.eprintf "Error: Circular COPY dependency: %s\n" 
            (String.concat " -> " files);
          exit 1
    in
    
    (* Output preprocessed content *)
    print_string preprocessed;
    exit 0
  with Sys_error msg ->
    Printf.eprintf "Error: %s\n" msg;
    exit 1

let batch_command (opts : Cli_args.batch_options) =
  Batch_compile.run_batch opts

(** Watch mode: uses `find` + `entr` to re-compile on .cabol file changes.

    Locates all .cabol files in the watch directories and pipes them to
    `entr -c` which clears the screen and re-runs the batch compile command
    whenever a source file is modified. Requires `entr` to be on PATH
    (available in the Nix devShell). *)
let watch_command (opts : Cli_args.watch_options) =
  (* Build the batch compile command to re-run on changes *)
  let batch_args = Buffer.create 128 in
  Buffer.add_string batch_args "cabol batch";
  List.iter (fun dir ->
    Buffer.add_string batch_args " ";
    Buffer.add_string batch_args (Filename.quote dir)
  ) opts.Cli_args.watch_dirs;
  Buffer.add_string batch_args " --output-dir ";
  Buffer.add_string batch_args (Filename.quote opts.output_dir);
  if opts.source_map then Buffer.add_string batch_args " --source-map";
  if opts.validate then Buffer.add_string batch_args " --validate";
  if opts.verbose then Buffer.add_string batch_args " --verbose";
  if opts.midnight_summary_json then
    Buffer.add_string batch_args " --midnight-summary-json";
  (match opts.midnight_managed_reference_root with
  | None -> ()
  | Some path ->
      Buffer.add_string batch_args " --midnight-managed-reference-root ";
      Buffer.add_string batch_args (Filename.quote path));
  Buffer.add_string batch_args " --midnight-backend ";
  Buffer.add_string batch_args
    (Filename.quote
       (Cabol_midnight.Backend.backend_mode_name opts.midnight_backend));
  (match opts.midnight_official_serializer_pin with
  | None -> ()
  | Some path ->
      Buffer.add_string batch_args " --midnight-official-serializer-pin ";
      Buffer.add_string batch_args (Filename.quote path));
  List.iter (fun dir ->
    Buffer.add_string batch_args " --copy-dir ";
    Buffer.add_string batch_args (Filename.quote dir)
  ) opts.copy_dirs;
  let batch_cmd = Buffer.contents batch_args in

  (* Build the find command to locate .cabol files in watch dirs *)
  let find_dirs = String.concat " " (List.map Filename.quote opts.watch_dirs) in
  let find_cmd = Printf.sprintf "find %s -name '*.cabol' -type f" find_dirs in

  Printf.eprintf "Watching %s for .cabol changes...\n%!"
    (String.concat ", " opts.watch_dirs);
  Printf.eprintf "Press q to quit.\n%!";

  let cmd = Printf.sprintf "%s | entr -c %s" find_cmd (Filename.quote batch_cmd) in
  let rc = Sys.command cmd in
  exit rc

(** Run command: compile to UPLC, write to a temp file, invoke pluc on it. *)
let run_command (opts : Cli_args.run_options) =
  reset_all_counters ();
  (* Compile the file to UPLC *)
  match Parse.parse_file ~copy_dirs:opts.copy_dirs opts.input_file with
  | Error err ->
      Parse.print_error err;
      exit 1
  | Ok program ->
      (* Semantic validation *)
      require_cardano_target "cabol run" program;
      (match Cabol_validation.Validator.validate_program program with
       | Cabol_validation.Validator.Valid -> ()
       | Cabol_validation.Validator.Invalid errors ->
           let has_errors = ref false in
           List.iter (fun (err : Cabol_validation.Validator.validation_error) ->
             let severity_str = match err.severity with
               | Cabol_validation.Validator.Error -> has_errors := true; "error"
               | Cabol_validation.Validator.Warning -> "warning"
               | Cabol_validation.Validator.Info -> "info"
             in
             Printf.eprintf "%s: [%s] %s\n" severity_str err.code err.message
           ) errors;
           if !has_errors then exit 1);

      (* CPS transform + optimize + codegen *)
      let cps_prog =
        try Cabol_cps.Transform.transform_program program
        with Cabol_cps.Transform_error.Error err ->
          Printf.eprintf "CPS transformation error: %s\n"
            (Cabol_cps.Transform_error.to_string err);
          exit 1
      in
      let final_prog =
        Cabol_cps.Optimize.optimize_at_level opts.optimization_level cps_prog
      in
      let field_info =
        Cabol_cps.Field_analysis.analyze_program program final_prog
      in
      let uplc_prog =
        Cabol_uplc.Codegen_textual.generate_validator_program_with_field_info
          field_info final_prog.params final_prog.body
      in

      (* Structural validation before optimization — catch free variables
         before dead binding elimination can mask them. *)
      let structural_result = Cabol_uplc.Structural_validator.validate_program_structure uplc_prog in
      if structural_result.errors <> [] then begin
        Printf.eprintf "UPLC structural errors:\n";
        List.iter (fun err ->
          Printf.eprintf "  - %s\n" (Cabol_uplc.Structural_validator.string_of_structural_issue err)
        ) structural_result.errors;
        exit 1
      end;

      let optimized_term =
        Cabol_uplc.Optimize.optimize_at_level opts.optimization_level
          uplc_prog.Cabol_uplc.Uplc_ast.term
      in
      let uplc_prog = { uplc_prog with Cabol_uplc.Uplc_ast.term = optimized_term } in

      (* Re-validate AFTER optimization: the aggressive O2/O3 passes
         (beta reduction, CSE, let-floating) rewrite the term, so a
         structural defect introduced by an optimizer bug would
         otherwise ship silently. The pre-optimization check above
         cannot see post-optimization output. *)
      let post_opt_result =
        Cabol_uplc.Structural_validator.validate_program_structure uplc_prog in
      if post_opt_result.errors <> [] then begin
        Printf.eprintf "UPLC structural errors after optimization (compiler bug):\n";
        List.iter (fun err ->
          Printf.eprintf "  - %s\n" (Cabol_uplc.Structural_validator.string_of_structural_issue err)
        ) post_opt_result.errors;
        exit 1
      end;

      let uplc_text = Cabol_uplc.Uplc_pp.string_of_program uplc_prog in

      (* Write to temp file *)
      let tmpfile = Filename.temp_file "cabol_run_" ".uplc" in
      Fun.protect ~finally:(fun () ->
        if Sys.file_exists tmpfile then Sys.remove tmpfile
      ) (fun () ->
        let oc = open_out tmpfile in
        output_string oc uplc_text;
        close_out oc;

        if opts.verbose then
          Printf.eprintf "Compiled %s → %s\n%!" opts.input_file tmpfile;

        (* Invoke pluc *)
        let pluc_cmd = Buffer.create 64 in
        Buffer.add_string pluc_cmd "pluc ";
        Buffer.add_string pluc_cmd (Filename.quote tmpfile);
        List.iter (fun arg ->
          Buffer.add_char pluc_cmd ' ';
          Buffer.add_string pluc_cmd (Filename.quote arg)
        ) opts.pluc_args;
        let cmd = Buffer.contents pluc_cmd in

        if opts.verbose then
          Printf.eprintf "Running: %s\n%!" cmd;

        let rc = Sys.command cmd in
        exit rc
      )

let replay_command (opts : Cli_args.replay_options) =
  try
    let result = Cabol_midnight.Replay_file.replay_path opts.input_path in
    if opts.replay_json then
      Printf.printf "%s\n%!" (Cabol_midnight.Replay_file.to_string result)
    else
      Printf.printf "%s\n%!" (Cabol_midnight.Replay_file.human_summary result);
    if Cabol_midnight.Replay_file.has_errors result then exit 1 else exit 0
  with Invalid_argument msg ->
    Printf.eprintf "error: [MIDNIGHT-REPLAY-001] %s\n" msg;
    exit 1

let blueprint_command (opts : Cli_args.blueprint_options) =
  reset_all_counters ();
  match Parse.parse_file ~copy_dirs:opts.copy_dirs opts.input_file with
  | Error err -> Parse.print_error err; exit 1
  | Ok program ->
      require_cardano_target "cabol blueprint" program;
      (* Reuse the compile pipeline at the requested optimisation
         level. Errors abort with a clear message; warnings only
         when --verbose since the blueprint usually runs from CI. *)
      let cps_prog =
        try Cabol_cps.Transform.transform_program program
        with Cabol_cps.Transform_error.Error err ->
          Printf.eprintf "CPS transformation error: %s\n"
            (Cabol_cps.Transform_error.to_string err);
          exit 1
      in
      let final_prog =
        Cabol_cps.Optimize.optimize_at_level opts.optimization_level cps_prog
      in
      let field_info = Cabol_cps.Field_analysis.analyze_program program final_prog in
      let uplc_prog =
        Cabol_uplc.Codegen_textual.generate_validator_program_with_field_info
          field_info final_prog.params final_prog.body
      in
      let optimized_term =
        Cabol_uplc.Optimize.optimize_at_level opts.optimization_level
          uplc_prog.Cabol_uplc.Uplc_ast.term
      in
      let uplc_prog = { uplc_prog with Cabol_uplc.Uplc_ast.term = optimized_term } in
      let uplc_text = Cabol_uplc.Uplc_pp.string_of_program uplc_prog in
      (* Round-trip through pluc to get flat bytes, then CBOR-wrap. *)
      let flat = pluc_flat_encode uplc_text in
      let compiled_code_hex = Cabol_common.Cip57.double_cbor_wrap_hex flat in
      (* Hash field is intentionally omitted — blake2b-224 isn't in
         OCaml's stdlib and pulling in a dependency for one helper
         isn't worth it. Off-chain tools (cardano-cli, blockfrost)
         and most blueprint consumers can derive the hash from
         [compiledCode] themselves. *)
      let blueprint =
        Cabol_common.Cip57.build_blueprint
          ~program
          ~compiled_code_hex
          ~hash_hex:None
      in
      write_output opts.output (Cabol_common.Cip57.to_string blueprint ^ "\n")

let read_text_file filename =
  let ic = open_in filename in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () -> really_input_string ic (in_channel_length ic))

let capture_command cmd =
  let tmp = Filename.temp_file "cabol_cmd_" ".out" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove tmp with _ -> ())
    (fun () ->
      let full_cmd =
        Printf.sprintf "%s > %s 2>/dev/null" cmd (Filename.quote tmp)
      in
      let rc = Sys.command full_cmd in
      if rc = 0 && Sys.file_exists tmp then
        let out = read_text_file tmp |> String.trim in
        if out = "" then None else Some out
      else
        None)

let git_output args =
  let cwd = Filename.quote (Sys.getcwd ()) in
  capture_command (Printf.sprintf "git -C %s %s" cwd args)

let has_prefix s prefix =
  let s_len = String.length s and p_len = String.length prefix in
  s_len >= p_len && String.sub s 0 p_len = prefix

let has_suffix s suffix =
  let s_len = String.length s and suffix_len = String.length suffix in
  s_len >= suffix_len
  && String.sub s (s_len - suffix_len) suffix_len = suffix

let strip_suffix s suffix =
  if has_suffix s suffix then
    String.sub s 0 (String.length s - String.length suffix)
  else
    s

let strip_trailing_slash s =
  if s <> "/" && has_suffix s "/" then
    String.sub s 0 (String.length s - 1)
  else
    s

let strip_leading_dot_slash s =
  if has_prefix s "./" then String.sub s 2 (String.length s - 2) else s

let find_char_opt c s =
  try Some (String.index s c) with Not_found -> None

let normalize_source_url url =
  let url = String.trim url in
  let url =
    if has_prefix url "git@" then
      match find_char_opt '@' url, find_char_opt ':' url with
      | Some at_pos, Some colon_pos when at_pos < colon_pos ->
          let host =
            String.sub url (at_pos + 1) (colon_pos - at_pos - 1)
          in
          let path =
            String.sub url (colon_pos + 1)
              (String.length url - colon_pos - 1)
          in
          "https://" ^ host ^ "/" ^ path
      | _ -> url
    else
      url
  in
  strip_suffix url ".git"

let default_source_path input_file =
  let input_path =
    if Filename.is_relative input_file then
      Filename.concat (Sys.getcwd ()) input_file
    else
      input_file
  in
  match git_output "rev-parse --show-toplevel" with
  | Some root ->
      let root = strip_trailing_slash root in
      let prefix = root ^ "/" in
      if has_prefix input_path prefix then
        String.sub input_path (String.length prefix)
          (String.length input_path - String.length prefix)
        |> strip_leading_dot_slash
      else
        strip_leading_dot_slash input_file
  | None -> strip_leading_dot_slash input_file

let default_source_url () =
  match git_output "config --get remote.origin.url" with
  | Some url -> Some (normalize_source_url url)
  | None -> None

let default_commit_hash () = git_output "rev-parse HEAD"

let cip171_command (opts : Cli_args.cip171_options) =
  reset_all_counters ();
  match Parse.parse_and_validate_file ~copy_dirs:opts.copy_dirs opts.input_file with
  | Error err -> Parse.print_error err; exit 1
  | Ok program ->
      require_cardano_target "cabol cip171" program;
      let source_url =
        match opts.source_url with
        | Some url -> normalize_source_url url
        | None ->
            match default_source_url () with
            | Some url -> url
            | None ->
                failwith
                  "CIP-0171 sourceUrl unavailable; pass --source-url URL"
      in
      let commit_hash =
        match opts.commit_hash with
        | Some hash -> hash
        | None ->
            match default_commit_hash () with
            | Some hash -> hash
            | None ->
                failwith
                  "CIP-0171 commitHash unavailable; pass --commit-hash HEX"
      in
      let source_path =
        match opts.source_path with
        | Some path -> Some path
        | None -> Some (default_source_path opts.input_file)
      in
      let compiler_version =
        match opts.compiler_version with
        | Some version -> version
        | None -> Cabol_common.Cip171.default_compiler_version
      in
      if opts.verbose then begin
        Printf.eprintf "CIP-0171 sourceUrl: %s\n" source_url;
        Printf.eprintf "CIP-0171 commitHash: %s\n" commit_hash;
        Option.iter (Printf.eprintf "CIP-0171 sourcePath: %s\n") source_path;
        Printf.eprintf "CIP-0171 compilerVersion: %s\n" compiler_version;
        Printf.eprintf "CIP-0171 constructorId: %d\n" opts.constructor_id
      end;
      let manifest =
        Cabol_common.Cip171.build_manifest
          ~constructor_id:opts.constructor_id
          ~source_url
          ~commit_hash
          ?source_path
          ~compiler_version
          ()
      in
      write_output opts.output (Cabol_common.Cip57.to_string manifest ^ "\n")

let main () =
  try
    match Cli_args.parse_args () with
    | Parse (filename, copy_dirs) -> parse_command filename copy_dirs
    | Ast (filename, copy_dirs) -> ast_command filename copy_dirs
    | Cps (filename, copy_dirs) -> cps_command filename copy_dirs
    | Compile opts -> compile_command opts
    | Batch opts -> batch_command opts
    | Watch opts -> watch_command opts
    | Run opts -> run_command opts
    | Replay opts -> replay_command opts
    | Preprocess (filename, copy_dirs) -> preprocess_command filename copy_dirs
    | Blueprint opts -> blueprint_command opts
    | Cip171 opts -> cip171_command opts
  with
  | Failure msg ->
      Printf.eprintf "Error: %s\n" msg;
      exit 1
  | Arg.Bad msg ->
      Printf.eprintf "%s" msg;
      exit 1
  | Arg.Help msg ->
      Printf.printf "%s" msg;
      exit 0

let () = main ()
