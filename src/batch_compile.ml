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

let compile_cardano_file_cir (opts : compile_options) file output_file program =
  let policy =
    Cabol_common.Check_policy.merge ~cli:opts.check_cli
      ~source:program.Cabol_common.Ast.environment.node.check_directives
  in
  Cabol_common.Check_policy.report policy;
  match Cabol_common.Check_policy.refusal ~route:"cardano-ir" policy with
  | Some message -> Error ("[CABOL-CHECK-ROUTE] " ^ message)
  | None ->
  match Cabol_cir.lower_program ~source_path:file program with
  | Error diags ->
      List.iter
        (fun d ->
          Printf.eprintf "%s: %s\n" file
            (Cabol_backend.Diagnostic.to_string d))
        diags;
      (match diags with
       | d :: _ -> Error d.Cabol_backend.Diagnostic.code
       | [] -> Error "cardano-ir lowering failed")
  | Ok cir_program ->
      let base = Cabol_backend.Backend_config.default () in
      let config : Cabol_backend.Backend_config.t =
        {
          base with
          optimization = opts.optimization_level;
          pretty = (if opts.source_map then false else not opts.compact);
          validate_semantics = opts.validate;
          emit_source_map = opts.source_map;
          language_id = "cabol";
        }
      in
      (match Cabol_backend.Cardano_ir_lower.compile
               ~requested_optimization:opts.optimization_level config cir_program with
       | Error diags ->
           List.iter
             (fun d ->
               Printf.eprintf "%s: %s\n" file
                 (Cabol_backend.Diagnostic.to_string d))
             diags;
           Error "backend compile failed for cardano-ir"
       | Ok outcome ->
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
           (match outcome.artifacts with
            | None -> Error (Printf.sprintf "backend compile failed for %s" file)
            | Some artifacts ->
                R1_warning.warn_if_always_accept ~file program
                  artifacts.Cabol_backend.Backend_artifacts.uplc_program;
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
                Ok ()))

let compile_cardano_file (opts : compile_options) file output_file program =
  let cps_prog, synthetic_loc_map =
    try Cabol_cps.Transform.transform_program_with_locations program with
    | Cabol_cps.Transform_error.Error
        (Cabol_cps.Transform_error.LinkageWrite _ as err)
      | Cabol_cps.Transform_error.Error
        (Cabol_cps.Transform_error.DuplicateWsLinkage _ as err)
      | Cabol_cps.Transform_error.Error
        (Cabol_cps.Transform_error.AmbiguousName _ as err)
      | Cabol_cps.Transform_error.Error
        (Cabol_cps.Transform_error.StringRule _ as err) ->
        (* CBL-57/CBL-61/CBL-77/CBL-63-65 carry their own registered
         file:line:col: form (Transform_error.to_string); print it
         bare, exactly as the compile/run/blueprint paths do. *)
        Printf.eprintf "%s\n" (Cabol_cps.Transform_error.to_string err);
        raise (Failure "CPS transformation failed")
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
      (* ADDENDUM 13(6): the R1 always-accept warning, same as compile. *)
      R1_warning.warn_if_always_accept ~file program
        artifacts.Cabol_backend.Backend_artifacts.uplc_program;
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
  (* Per-setting merge: each CLI flag overrides only its own
     CABOL_MIDNIGHT_* counterpart, so a CLI --ir-major cannot drop an
     unrelated env ledger pin past conflict detection. *)
  let sel =
    match
      Cabol_midnight.Official_external_contract.version_selection_of_env
        ?zkir_version:opts.midnight_zkir_version
        ?ledger_version:opts.midnight_ledger_version
        ?ir_major:opts.midnight_ir_major ()
    with
    | Ok sel -> sel
    | Error detail -> raise (Failure ("MIDNIGHT-VERSION-001: " ^ detail))
  in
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
          ~ir_major:sel.Cabol_midnight.Official_external_contract.sel_ir_major
          ~ledger_v9:
            (sel.Cabol_midnight.Official_external_contract.sel_ir_major = 3)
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
                else if opts.backend = Cardano_ir then
                  compile_cardano_file_cir opts file output_file program
                else compile_cardano_file opts file output_file program))
    | Error err ->
        Cabol_parser.Parse.print_error err;
        Error (Printf.sprintf "Parse error in %s" file)
  with
  | Failure msg -> Error msg
  | e -> Error (Printexc.to_string e)

(** Match a basename against a small `*`-glob: `*` matches any (possibly
    empty) run of characters, every other character matches itself.
    DEF-F-03: batch globs previously compiled every .cabol file under the
    pattern's directory — the basename was never matched. *)
let glob_matcher pattern =
  let starts_with s prefix =
    String.length s >= String.length prefix
    && String.sub s 0 (String.length prefix) = prefix
  in
  let ends_with s suffix =
    let s_len = String.length s and sfx_len = String.length suffix in
    s_len >= sfx_len
    && String.sub s (s_len - sfx_len) sfx_len = suffix
  in
  (* First index >= from where [seg] occurs in [name] (stdlib substring
     search starts at an index only for chars, so this is hand-rolled). *)
  let find_sub_from name from seg =
    let n = String.length name and m = String.length seg in
    if m = 0 then Some from
    else begin
      let rec loop i =
        if i + m > n then None
        else if String.sub name i m = seg then Some i
        else loop (i + 1)
      in
      loop from
    end
  in
  match String.split_on_char '*' pattern with
  | [ literal ] -> (fun name -> name = literal)
  | first :: middle_and_last ->
      let last = List.nth middle_and_last (List.length middle_and_last - 1) in
      (fun name ->
        if not (starts_with name first) then false
        else if ends_with name last
                 && String.length name
                    >= String.length first + String.length last then
          (* The middle segments must still appear in order between the
             anchored prefix and suffix. *)
          let pos = ref (String.length first) in
          let stop = String.length name - String.length last in
          let rec consume = function
            | [] -> true
            | [ _ ] -> true  (* suffix already checked *)
            | seg :: tl ->
                (match find_sub_from name !pos seg with
                 | Some i when i + String.length seg <= stop ->
                     pos := i + String.length seg;
                     consume tl
                 | _ -> false)
          in
          consume middle_and_last
        else false)
  | [] -> (fun _ -> true)

(** Run batch compilation *)
let run_batch opts =
  (* Find all files matching the pattern.
     L3: a missing path used to crash with an uncaught Sys_error (from
     [Sys.is_directory]) or collapse into "No .cabol files found",
     blaming the pattern. The three cases are now distinct: missing
     path, existing path without .cabol files, and files found.
     DEF-F-01: the default pattern "*.cabol" (installed by Cli_args when
     `cabol batch` is invoked with no positional input) still crashed:
     [Sys.is_directory "*.cabol"] raises Sys_error on OCaml 5.3 when the
     path does not exist, so the glob fell into the directory test and
     the whole invocation died with an unhandled exception. Globs are now
     resolved before any existence test, guarded by
     [Sys.file_exists && Sys.is_directory] as the packet prescribes.
     DEF-F-03: a glob's basename is now matched against each candidate,
     and an existing non-directory non-.cabol path is a usage error
     instead of a silent whole-directory compile. *)
  let rec find_files visited dir =
    (* DEF-F-05: directories are keyed by (st_dev, st_ino) and visited at
       most once, so a symlink cycle cannot recurse forever; results are
       accumulated by cons and reversed once per level (the old
       [acc @ find_files path] was quadratic); and an unreadable
       directory warns instead of silently vanishing. [Unix.stat] keeps
       the old follow-symlinks directory behavior. *)
    match
      (try
         let st = Unix.stat dir in
         Some (Sys.readdir dir, st.Unix.st_dev, st.Unix.st_ino)
       with Sys_error _ | Unix.Unix_error _ -> None)
    with
    | None ->
        Printf.eprintf
          "warning: [BATCH-DIR-UNREADABLE] skipping unreadable directory: %s\n"
          dir;
        (visited, [])
    | Some (_, dev, ino) when List.mem (dev, ino) visited ->
        (visited, [])
    | Some (entries, dev, ino) ->
        let visited = (dev, ino) :: visited in
        let (visited, acc) =
          Array.fold_left (fun (visited, acc) entry ->
            let path = Filename.concat dir entry in
            if Sys.file_exists path && Sys.is_directory path then
              let (visited, sub) = find_files visited path in
              (visited, List.rev_append sub acc)
            else if Filename.check_suffix entry ".cabol" then
              (visited, path :: acc)
            else
              (visited, acc))
            (visited, []) entries
        in
        (visited, List.rev acc)
  in
  let find dir = let (_, files) = find_files [] dir in files in
  let files =
    let pattern = opts.input_pattern in
    if String.contains pattern '*' then
      let dir = Filename.dirname pattern in
      let matcher = glob_matcher (Filename.basename pattern) in
      Some (List.filter (fun file -> matcher (Filename.basename file))
              (find dir))
    else if not (Sys.file_exists pattern) then None
    else if Sys.file_exists pattern && Sys.is_directory pattern then
      Some (find pattern)
    else if Filename.check_suffix pattern ".cabol" then Some [ pattern ]
    else begin
      Printf.eprintf
        "error: [BATCH-PATTERN-001] input path %s is not a directory and \
         does not end in .cabol; pass a .cabol file, a directory, or a glob\n"
        pattern;
      exit 1
    end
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

  (* DEF-F-04: two inputs can map to one output name (a/foo.cabol and
     b/foo.cabol both used to write <out>/foo.uplc — the second silently
     overwriting the first while both reported Ok). Compute every output
     path up front and refuse the batch on a collision. *)
  let output_path file =
    let base = Filename.basename (Filename.chop_extension file) in
    Filename.concat opts.output_dir (base ^ ".uplc")
  in
  let collisions =
    List.fold_left
      (fun acc file ->
         let out = output_path file in
         match acc with
         | (out', firsts) :: rest when out' = out -> (out, file :: firsts) :: rest
         | _ -> (out, [ file ]) :: acc)
      [] files
    |> List.filter (fun (_, fs) -> List.length fs > 1)
  in
  (match collisions with
   | [] -> ()
   | (out, fs) :: _ ->
       Printf.eprintf
         "error: [BATCH-COLLISION-001] multiple inputs produce output %s: %s\n"
         out (String.concat ", " (List.rev fs));
       exit 1);

  (* Ensure output directory exists (DEF-F-08: recursive mkdir — the
     single-level Unix.mkdir died on any nested --output-dir). *)
  Cli_support.ensure_dir opts.output_dir;
  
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
    (* R4-P1 wires --params on the compile verb only; batch has no
       sidecar wiring yet, so batch compiles of SCRIPT-PARAMETERS
       programs receive no valued declaration (see lane report). *)
    params_sidecar = None;
    midnight_backend = opts.midnight_backend;
    midnight_managed_reference_root = opts.midnight_managed_reference_root;
    midnight_official_serializer_pin = opts.midnight_official_serializer_pin;
    midnight_summary_json = opts.midnight_summary_json;
    midnight_zkir_version = None;
    midnight_ledger_version = None;
    midnight_ir_major = None;
    midnight_product_common = { Midnight_product_cli.profile_path=None;network=None;
      state_directory=None;witness_config_path=None;timeout_seconds=None;json=false;
      zkir_version=None;ledger_version=None;ir_major=None };
    blaster_dir = None;
    blaster_prep_fuel = 10000;
    blaster_solver_timeout = 10;
    check_cli = Cabol_common.Check_policy.empty_cli;
    backend = opts.backend;
  } in
  
  (* Compile each file *)
  let results = List.map (fun file ->
    let output_file = output_path file in
    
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
