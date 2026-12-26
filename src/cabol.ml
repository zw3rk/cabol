(** Main entry point for the CABOL compiler

    M10: CLI helpers shared with [batch_compile.ml] live in [Cli_support]. *)

open Cabol_parser
open Cli_args

(** Stop every CLI route before CPS or artifact production when the core type
    checker finds one of the unsafe scalar-category mismatches. *)
let require_type_safe ?(on_error=fun () -> exit 1) program =
  match Cabol_validation.Type_checker.check_program program with
  | [] -> ()
  | issues ->
      Cli_support.print_type_errors issues;
      on_error ()

let version_string =
  Cabol_common.Cli_common.version_banner ~tool:"cabol" ~version:"0.9.2"
    ~language_id:"cabol"

let version_command () =
  print_endline version_string;
  exit 0

(** Uniform [check]: parse, validate, and typecheck without writing any
    compiled artifacts (fast diagnostics for editors/CI). *)
let check_command filename copy_dirs =
  match Parse.parse_and_validate_file ~copy_dirs filename with
  | Ok program ->
      require_type_safe program;
      Printf.printf "ok: %s\n" filename;
      exit 0
  | Error err ->
      Parse.print_error err;
      exit 1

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
      require_type_safe program;
      let cps_prog =
        match Cabol_cir.lower_cps ~source_path:filename
                ~policy:(Cabol_common.Check_policy.merge
                  ~cli:Cabol_common.Check_policy.empty_cli
                  ~source:program.environment.node.check_directives) program with
        | Ok cps -> cps
        | Error ds ->
            List.iter (fun d -> prerr_endline (Cabol_backend.Diagnostic.to_string d)) ds;
            exit 1
      in
      (* CPS command always uses O1 optimization. *)
      let optimized_prog =
        Cabol_common.Phase_timings.with_phase
          Cabol_common.Phase_timings.Cps_optimize (fun () ->
            Cabol_cps.Optimize.optimize_at_level
              Cabol_common.Optimization_level.O1 cps_prog)
      in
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
      (* Create parent directories if needed (DEF-F-08: recursive mkdir —
         [Sys.mkdir] only created one level, so -o build/nested/out.uplc
         crashed with an uncaught Sys_error). *)
      Cli_support.ensure_dir (Filename.dirname filename);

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
  (* DEF-F-10: a pluc run can exit 0 while writing nothing (shell-level
     success with a dead pluc wrapper, full disk, ...). The empty byte
     string used to be CBOR-wrapped into a plausible-looking artifact;
     treat it as the failure it is. *)
  if Bytes.length bytes = 0 then
    failwith
      "pluc --output-format flat produced no output (exit 0, empty file). \
       Ensure the pluc on PATH is functional.";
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

let midnight_output_dir (opts : Cli_args.compile_options) =
  match opts.output with
  | Stdout ->
      Error
        "MIDNIGHT-ZKIR-V1 compile writes multiple artifacts; use -o DIR or omit --stdout."
  | File f ->
      let input_base = Cli_support.chop_extension_or_identity opts.input_file in
      let default_uplc = input_base ^ ".uplc" in
      Ok (if f = default_uplc then input_base ^ ".midnight" else f)

let compile_midnight_legacy_command (opts : Cli_args.compile_options) program =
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
      (* The legacy route resolves through the same single version authority
         as the product route: CLI flags win over env, env wins over the
         deployed defaults. Conflicting, cross-era, or unknown versions
         fail closed before any artifact is written. *)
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
        | Error detail ->
            Printf.eprintf "error: [MIDNIGHT-VERSION-001] %s\n" detail;
            exit 1
      in
      let ir_minor =
        match Sys.getenv_opt "CABOL_MIDNIGHT_IR_MINOR" with
        | Some value when String.trim value <> "" -> (
            match String.trim value with
            | "0" -> Some 0
            | "1" when sel.sel_ir_major <> 3 -> Some 1
            | _ ->
                Printf.eprintf
                  "error: [MIDNIGHT-VERSION-001] ZKIR IR minor is not \
                   supported: %s (want %s)\n"
                  value
                  (if sel.sel_ir_major = 3 then "0" else "0 or 1");
                exit 1)
        | _ ->
            Some (if sel.sel_ir_major = 3 then 0 else 1)
      in
      let official_serializer_pin =
        match
          Cli_support.load_midnight_official_serializer_pin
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
          ?ir_minor ~ir_major:sel.sel_ir_major
          ~ledger_v9:(sel.sel_ir_major = 3)
          ~output_dir program
      in
      List.iter Cli_support.print_midnight_diagnostic result.diagnostics;
      Printf.eprintf "Wrote Midnight artifacts %s\n" output_dir;
      if opts.midnight_summary_json || opts.midnight_product_common.json then
        Cabol_midnight.Phase_timings.with_phase
          (Cabol_midnight.Phase_timings.from_env ()) Legacy_summary (fun () ->
            Printf.printf "%s\n%!" (Cabol_midnight.Cli_summary.to_string result));
      if Cabol_midnight.Backend.has_errors result then exit 1 else exit 0

let compile_error_exit (opts : Cli_args.compile_options) kind =
  if opts.midnight_product_common.json then
    exit (Midnight_product_commands.report_error ~json:true (Midnight_product_bridge.error kind))
  else exit 1

let compile_midnight_command (opts : Cli_args.compile_options) program =
  (match Cli_support.load_midnight_official_serializer_pin opts.midnight_official_serializer_pin with
   | Ok _ -> ()
   | Error _ ->
       Printf.eprintf "error: [MIDNIGHT-SERIALIZER-PIN-001] Cannot read the serializer provenance pin.\n";
       compile_error_exit opts "ENVIRONMENT");
  (* Frozen audit/replay surfaces remain on their explicit legacy route. The
     ordinary direct compile publishes a ready bundle without claiming proof. *)
  let configured name =
    match Sys.getenv_opt name with Some value -> String.trim value <> "" | None -> false
  in
  let common = opts.midnight_product_common in
  let product_selected = common.json || common.profile_path <> None ||
    common.network <> None || common.state_directory <> None || common.timeout_seconds <> None ||
    common.zkir_version <> None || common.ledger_version <> None || common.ir_major <> None ||
    opts.midnight_zkir_version <> None || opts.midnight_ledger_version <> None || opts.midnight_ir_major <> None ||
    List.exists (fun name -> Sys.getenv_opt name <> None)
      ["CABOL_MIDNIGHT_PROFILE";"CABOL_MIDNIGHT_DEFAULT_PROFILE";"CABOL_MIDNIGHT_STATE_DIR";
       "CABOL_MIDNIGHT_ZKIR_VERSION";"CABOL_MIDNIGHT_LEDGER_VERSION";"CABOL_MIDNIGHT_IR_MAJOR"] ||
    (match Midnight_product_config.state_directory common with
     | Ok state -> Sys.file_exists (Filename.concat state "profiles/active.json")
     | Error _ -> false) in
  let legacy_replay = not product_selected && List.exists configured
    [Cabol_midnight.Backend.official_proof_runner_env_var;
     Cabol_midnight.Backend.official_proof_runner_replay_input_env_var] in
  if opts.midnight_backend <> Cabol_midnight.Backend.Official_direct_zkir ||
     opts.midnight_summary_json || legacy_replay then compile_midnight_legacy_command opts program
  else begin
    (match opts.blaster_dir with None -> () | Some _ ->
      if opts.midnight_product_common.json then compile_error_exit opts "INPUT"
      else require_cardano_target "cabol compile --blaster" program);
    if opts.source_map then Printf.eprintf
      "warning: [MIDNIGHT-SOURCEMAP-SKIP] --source-map applies to Cardano UPLC; Midnight execution metadata carries source references.\n";
    match midnight_output_dir opts with
    | Error _ ->
        Printf.eprintf "error: [MIDNIGHT-OUTPUT-001] Midnight compile requires a bundle directory.\n";
        compile_error_exit opts "INPUT"
    | Ok output_dir -> exit (Midnight_product_commands.compile
        ~common:opts.midnight_product_common
        ~zkir_version:opts.midnight_zkir_version
        ~ledger_version:opts.midnight_ledger_version
        ~ir_major:opts.midnight_ir_major
        ~input_file:opts.input_file ~program ~output_dir
        ~serializer_pin_path:opts.midnight_official_serializer_pin ~summary_json:false)
  end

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

let backend_config_of_compile_opts
    ~(script_params : Cabol_backend.Backend_config.script_param list)
    (opts : Cli_args.compile_options) : Cabol_backend.Backend_config.t =
  let base = Cabol_backend.Backend_config.default () in
  {
    base with
    target =
      (match opts.compile_target with
      | None -> Cabol_backend.Backend_config.Cardano_uplc_v3
      | Some s -> Cabol_backend.Backend_config.target_of_string s);
    entry_mode =
      (match opts.compile_target with
      | Some ("uplcrane-v1" | "UPLCRANE-V1" | "UPLCRANE_V1") ->
          Cabol_backend.Backend_config.Main_zero
      | Some ("uplcrane-v1-ext" | "UPLCRANE-V1-EXT" | "UPLCRANE_V1_EXT") ->
          Cabol_backend.Backend_config.Main_zero
      | Some ("uplcrane-v2" | "UPLCRANE-V2" | "UPLCRANE_V2") ->
          Cabol_backend.Backend_config.Main_zero
      | _ -> Cabol_backend.Backend_config.Validator_v3);
    optimization = opts.optimization_level;
    (* Non-map path: compact flag selects single-line; map path uses
       [pretty] alone (legacy CLI: --source-map defaults to single-line
       unless --pretty). *)
    pretty =
      (if opts.source_map then opts.pretty else not opts.compact);
    validate_semantics = opts.validate;
    emit_source_map = opts.source_map;
    language_id = "cabol";
    script_params;
  }

(** Read the --params deployment sidecar and bind it against the
    program's SCRIPT-PARAMETERS declaration (CBL-41, SUB-PARAM-1).

    - [Some path]: the file text is parsed by the R4-P0 sidecar
      contract ([Apply_params.parse_and_bind]); any violation (JSON
      shape, unknown/missing/duplicate/out-of-order name, count
      mismatch, non-Data value) is a hard located BE-PARAM-* error and
      the compile is refused — values are deployment configuration, so
      they enter exactly through this seam and never through source.
    - [None] with a declared parameter list: every parameter is bound
      declared-unvalued, so the backend emits the curried AUDIT form
      with its BE-PARAM-AUDIT warning — the artifact compiles but is
      NOT deployable.
    - [None] with no SCRIPT-PARAMETERS section: [[]] — the plain
      compile, byte-identical to the pre-R4-P0 route. *)
let script_params_of_opts (opts : Cli_args.compile_options)
    declared : Cabol_backend.Backend_config.script_param list =
  match opts.params_sidecar with
  | None ->
      List.map
        (fun name ->
           { Cabol_backend.Backend_config.sp_name = name; sp_data = None })
        declared
  | Some path ->
      let text =
        try
          let ic = open_in_bin path in
          Fun.protect
            ~finally:(fun () -> close_in_noerr ic)
            (fun () -> really_input_string ic (in_channel_length ic))
        with Sys_error msg ->
          Printf.eprintf "error: [BE-PARAM-SIDECAR] %s\n" msg;
          exit 1
      in
      match
        Cabol_backend.Apply_params.parse_and_bind ~declared ~path ~text
      with
      | Ok params -> params
      | Error diagnostics ->
          List.iter
            (fun d ->
               Printf.eprintf "%s\n" (Cabol_backend.Diagnostic.to_string d))
            diagnostics;
          exit 1

let check_policy_for program cli =
  Cabol_common.Check_policy.merge ~cli
    ~source:program.Cabol_common.Ast.environment.node.check_directives

let cardano_artifacts ~source_path ~verbose ~on_error ~config ~policy program =
  Cabol_common.Check_policy.report policy;
  let outcome = Cabol_cir.compile ~source_path ~policy config program in
  let artifacts =
    match outcome with
    | Error ds ->
        print_backend_diagnostics ~verbose ds;
        on_error ()
    | Ok result ->
        print_backend_diagnostics ~verbose result.diagnostics;
        (match result.artifacts with Some a -> a | None -> on_error ())
  in
  R1_warning.warn_if_always_accept ~file:source_path program
    artifacts.Cabol_backend.Backend_artifacts.uplc_program;
  artifacts

let compile_cardano (opts : Cli_args.compile_options) program =
  let policy = check_policy_for program opts.check_cli in
  let script_params = script_params_of_opts opts
      (List.map fst program.Cabol_common.Ast.script_parameters) in
  let config = backend_config_of_compile_opts ~script_params opts in
  let artifacts =
    cardano_artifacts ~source_path:opts.input_file ~verbose:opts.verbose
      ~on_error:(fun () -> compile_error_exit opts "INPUT") ~config ~policy program
  in
  (match artifacts.script_params_info with
   | Some info when info.Cabol_backend.Backend_artifacts.params_mode
                     = Cabol_backend.Backend_artifacts.Params_audit ->
       Printf.eprintf
         "warning: [BE-PARAM-AUDIT] declared-unvalued script \
parameters [%s]: the emitted curried audit form is NOT \
deployable — supply the values with --params <sidecar> \
and deploy the applied instance by its own hash \
(SUB-PARAM-1).\n"
         (String.concat ", " info.Cabol_backend.Backend_artifacts.params_names)
   | _ -> ());
  if opts.validate && opts.verbose then
    Printf.eprintf "UPLC validation passed\n";
  if opts.flat then begin
    let allow_ffi, allow_ext =
      Cabol_backend.Foreign_ffi.gate_for_target config.target
    in
    let allow_v2 =
      Cabol_backend.Foreign_ffi.gate_for_target_v2 config.target
    in
    match
      Cabol_uplc.Flat_encode.encode_program_gated
        ~allow_uplcrane_ffi:allow_ffi ~allow_uplcrane_ext:allow_ext ~allow_uplcrane_v2:allow_v2
        artifacts.uplc_program.version artifacts.uplc_program.term
    with
    | Some bytes -> write_output opts.output (Bytes.to_string bytes)
    | None ->
        Printf.eprintf
          "error: [FFI-E4001] flat encoding refused (uplcrane builtin \
           on Cardano target, or unencodable term)\n";
        compile_error_exit opts "INPUT"
  end else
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
              let base = Cli_support.chop_extension_or_identity opts.input_file in
              base ^ ".uplc.map")
    in
    match artifacts.source_map_v3 with
    | Some map_json ->
        let map_json =
          Cabol_common.Check_policy.annotate_json map_json
            policy
        in
        write_output (File map_filename) map_json;
        Printf.eprintf "Wrote source map %s\n" map_filename
    | None ->
        Printf.eprintf
          "error: [BE-SOURCEMAP] source map requested but backend \
 returned none\n";
        compile_error_exit opts "INPUT"
  end;
  exit 0

(* ------------------------------------------------------------------ *)
(* Authentic foreign declarations: [FOREIGN-LIBRARY ...] (uplcrane)    *)
(* ------------------------------------------------------------------ *)

module FP = Cabol_backend.Ffi_program
module FF = Cabol_backend.Foreign_ffi
module U = Cabol_uplc.Uplc_ast

let ffi_fail (opts : Cli_args.compile_options) ~code msg =
  let d =
    FP.diag ~language_id:"cabol" ~filename:opts.Cli_args.input_file ~line:1
      ~code msg
  in
  Printf.eprintf "error: %s\n" (Cabol_backend.Diagnostic.to_string d);
  compile_error_exit opts "INPUT"

let pic_ty_of_text (t : string) : FF.ffi_ty =
  let norm =
    String.split_on_char ' ' t
    |> List.map String.trim
    |> List.filter (fun w -> w <> "")
    |> String.concat " "
    |> String.uppercase_ascii
  in
  let has needle = FP.contains_ci norm needle in
  if has "POINTER" then FF.Ffi_ptr
  else if has "ANY LENGTH" || has "CSTR" || has "PIC X" then FF.Ffi_cstr
  else if has "S9(18)" then FF.Ffi_i64
  else if has "9(18)" then FF.Ffi_u64
  else if has "S9(9)" then FF.Ffi_i32
  else if has "9(9)" then FF.Ffi_u32
  else if has "S9(4)" then FF.Ffi_i16
  else if has "9(4)" then FF.Ffi_u16
  else if has "S9(2)" then FF.Ffi_i8
  else if has "9(2)" then FF.Ffi_u8
  else FF.Ffi_void

type cp = { cs : string; mutable ci : int }

let cp_ws p =
  while
    p.ci < String.length p.cs
    && (p.cs.[p.ci] = ' ' || p.cs.[p.ci] = '\t' || p.cs.[p.ci] = '\n'
        || p.cs.[p.ci] = '\r')
  do
    p.ci <- p.ci + 1
  done

let cp_word p =
  cp_ws p;
  let start = p.ci in
  while
    p.ci < String.length p.cs
    && ((p.cs.[p.ci] >= 'a' && p.cs.[p.ci] <= 'z')
        || (p.cs.[p.ci] >= 'A' && p.cs.[p.ci] <= 'Z')
        || (p.cs.[p.ci] >= '0' && p.cs.[p.ci] <= '9')
        || p.cs.[p.ci] = '-')
  do
    p.ci <- p.ci + 1
  done;
  String.sub p.cs start (p.ci - start)

let cp_quoted p =
  cp_ws p;
  if p.ci >= String.length p.cs || p.cs.[p.ci] <> '"' then ""
  else begin
    p.ci <- p.ci + 1;
    let buf = Buffer.create 8 in
    let rec go () =
      if p.ci < String.length p.cs then
        let c = p.cs.[p.ci] in
        if c = '"' then begin
          if p.ci + 1 < String.length p.cs && p.cs.[p.ci + 1] = '"' then begin
            Buffer.add_char buf '"';
            p.ci <- p.ci + 2;
            go ()
          end
          else p.ci <- p.ci + 1
        end
        else begin
          Buffer.add_char buf c;
          p.ci <- p.ci + 1;
          go ()
        end
    in
    go ();
    Buffer.contents buf
  end

let cabol_ffi_target_of src =
  match FP.find_ci_from src 0 "compiler-target" with
  | -1 -> None
  | i ->
      let p = { cs = src; ci = i + String.length "compiler-target" } in
      cp_ws p;
      (if p.ci < String.length p.cs && p.cs.[p.ci] = '.' then p.ci <- p.ci + 1);
      let w = cp_word p in
      Cabol_backend.Backend_config.target_of_string_opt w

let parse_cabol_decls _opts src : FP.decl list =
  let decls = ref [] in
  let pos = ref 0 in
  let rec more () =
    let i = FP.find_ci_from src !pos "foreign-library" in
    if i >= 0 then begin
      let p = { cs = src; ci = i } in
      ignore (cp_word p);
      let lib = cp_quoted p in
      ignore (cp_word p);
      let sym = cp_quoted p in
      ignore (cp_word p);
      let name = cp_word p in
      ignore (cp_word p);
      ignore (cp_word p);
      ignore (cp_word p);
      let rest_start = p.ci in
      let dot =
        match String.index_from_opt src rest_start '.' with
        | Some j -> j
        | None -> String.length src
      in
      let ret_at = FP.find_ci_from src rest_start "returning" in
      let types_s, ret_ty =
        if ret_at >= 0 && ret_at < dot then begin
          let types_s = String.sub src rest_start (ret_at - rest_start) in
          let ret_s =
            String.sub src (ret_at + String.length "returning")
              (dot - ret_at - String.length "returning")
          in
          (types_s, pic_ty_of_text ret_s)
        end
        else
          (String.sub src rest_start (dot - rest_start), FF.Ffi_void)
      in
      let arg_tys =
        types_s
        |> FP.split_top_level ','
        |> List.map String.trim
        |> List.filter (fun t -> t <> "")
        |> List.map pic_ty_of_text
      in
      decls :=
        !decls
        @ [
            {
              FP.d_name = name;
              d_lib = lib;
              d_symbol = sym;
              d_cif =
                {
                  FF.cif_args = arg_tys;
                  cif_fixed = List.length arg_tys;
                  cif_variadic = false;
                  cif_ret = ret_ty;
                };
            };
          ];
      pos := dot + 1;
      more ()
    end
  in
  more ();
  !decls

let cabol_ffi_vars src =
  let env : (string, U.term) Hashtbl.t = Hashtbl.create 16 in
  let kinds : (string, bool) Hashtbl.t = Hashtbl.create 16 in
  List.iter
    (fun piece ->
      let t = String.trim piece in
      let is01 =
        String.length t >= 2 && t.[0] = '0' && t.[1] = '1'
        && (String.length t = 2 || t.[2] = ' ' || t.[2] = '\t'
            || t.[2] = '\n')
      in
      if is01 then begin
        let words =
          String.split_on_char ' ' t
          |> List.map String.trim
          |> List.filter (fun w -> w <> "")
        in
        (match words with
        | _ :: name :: _ ->
            let uname = String.uppercase_ascii name in
            let is_str = FP.contains_ci t "pic x" in
            Hashtbl.replace kinds uname is_str;
            let value =
              match FP.find_ci_from t 0 "value" with
              | -1 -> None
              | vi ->
                  let after =
                    String.trim
                      (String.sub t (vi + 5) (String.length t - vi - 5))
                  in
                  if String.length after > 0 && after.[0] = '"' then begin
                    let p = { cs = after; ci = 0 } in
                    Some (FP.bytes_term (cp_quoted p))
                  end
                  else begin
                    let p =
                      {
                        cs = after;
                        ci = (if String.length after > 0 && after.[0] = '-' then 1 else 0);
                      }
                    in
                    let digits = ref p.ci in
                    while
                      !digits < String.length after
                      && after.[!digits] >= '0' && after.[!digits] <= '9'
                    do incr digits done;
                    if !digits > p.ci then
                      Some
                        (FP.int_term
                           (Z.of_string
                              (String.sub after 0 !digits)))
                    else None
                  end
            in
            (match value with
            | Some v -> Hashtbl.replace env uname v
            | None ->
                Hashtbl.replace env uname
                  (if is_str then FP.bytes_term "" else FP.int_term Z.zero))
        | _ -> ())
      end)
    (FP.split_top_level '.' src);
  (env, kinds)

let ffi_compile_command (opts : Cli_args.compile_options) : bool =
  let src =
    try
      let ic = open_in_bin opts.Cli_args.input_file in
      Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
          really_input_string ic (in_channel_length ic))
    with Sys_error _ -> ""
  in
  if not (FP.contains_ci src "foreign-library") then false
  else begin
    let decls = parse_cabol_decls opts src in
    let cfg_target =
      match opts.Cli_args.compile_target with
      | Some s ->
          Cabol_backend.Backend_config.target_of_string_opt s
          |> Option.value
               ~default:Cabol_backend.Backend_config.Cardano_uplc_v3
      | None -> Cabol_backend.Backend_config.Cardano_uplc_v3
    in
    let eff =
      FP.effective_target ~cfg_target ~in_source:(cabol_ffi_target_of src)
    in
    (match
       FP.guard_target ~language_id:"cabol"
         ~filename:opts.Cli_args.input_file ~line:1 eff
     with
    | Error d ->
        Printf.eprintf "error: %s\n" (Cabol_backend.Diagnostic.to_string d);
        compile_error_exit opts "INPUT"
    | Ok () -> ());
    List.iter
      (fun d ->
        match
          FP.check_decl ~language_id:"cabol"
            ~filename:opts.Cli_args.input_file ~line:1 eff d
        with
        | Error diag ->
            Printf.eprintf "error: %s\n"
              (Cabol_backend.Diagnostic.to_string diag);
            compile_error_exit opts "INPUT"
        | Ok () -> ())
      decls;
    let ctx = FP.make_ctx decls in
    let env, kinds = cabol_ffi_vars src in
    let eval_arg text =
      let t = String.trim text in
      if String.length t > 0 && t.[0] = '"' then begin
        let p = { cs = t; ci = 0 } in
        FP.bytes_term (cp_quoted p)
      end
      else if
        t <> ""
        && ((t.[0] >= '0' && t.[0] <= '9')
            || (t.[0] = '-' && String.length t > 1
                && t.[1] >= '0' && t.[1] <= '9'))
        && String.for_all
             (fun c -> (c >= '0' && c <= '9') || c = '-')
             t
      then FP.int_term (Z.of_string t)
      else
        let uname = String.uppercase_ascii t in
        (match Hashtbl.find_opt env uname with
        | Some v -> v
        | None ->
            if Option.value (Hashtbl.find_opt kinds uname) ~default:false
            then FP.bytes_term ""
            else FP.int_term Z.zero)
    in
    let proc_at = FP.find_ci_from src 0 "procedure division" in
    let proc =
      if proc_at < 0 then ""
      else
        String.sub src (proc_at + String.length "procedure division")
          (String.length src - proc_at - String.length "procedure division")
    in
    let last = ref None in
    List.iter
      (fun stmt ->
        let t = String.trim stmt in
        let upper = String.uppercase_ascii t in
        if FP.contains_ci t "call " && FP.find_ci_from upper 0 "call " = 0
        then begin
          let p = { cs = t; ci = 0 } in
          ignore (cp_word p);
          let name = cp_word p in
          (match FP.find_decl ctx name with
          | None -> ffi_fail opts ~code:"CBL-EFFI1"
                        (Printf.sprintf "CALL to undeclared foreign %s" name)
          | Some d ->
              let using_at = FP.find_ci_from t p.ci "using" in
              let args_start =
                if using_at < 0 then p.ci
                else using_at + String.length "using"
              in
              let ret_at = FP.find_ci_from t args_start "returning" in
              let args_end =
                if ret_at < 0 then String.length t else ret_at
              in
              let args_s =
                String.sub t args_start (args_end - args_start)
              in
              let dest =
                if ret_at < 0 then None
                else begin
                  let rp =
                    {
                      cs = t;
                      ci = ret_at + String.length "returning";
                    }
                  in
                  let w = cp_word rp in
                  if w = "" then None else Some (String.uppercase_ascii w)
                end
              in
              let arg_texts =
                args_s
                |> FP.split_top_level ','
                |> List.map String.trim
                |> List.filter (fun a -> a <> "")
              in
              let tys = d.FP.d_cif.FF.cif_args in
              if List.length arg_texts <> List.length tys then
                ffi_fail opts ~code:"CBL-EFFI1"
                  (Printf.sprintf "%s expects %d argument(s)" name
                     (List.length tys));
              let data_args =
                List.map2
                  (fun ty a -> FP.data_arg ty (eval_arg a))
                  tys arg_texts
              in
              let result = FP.call ctx d data_args in
              (match dest with
              | Some dn -> Hashtbl.replace env dn result
              | None -> ());
              last := Some result)
        end
        else if String.length upper >= 7
                && String.sub upper 0 7 = "DISPLAY"
        then begin
          let rest =
            String.trim (String.sub t 7 (String.length t - 7))
          in
          (match FP.split_top_level ' ' rest with
          | w :: _ when w <> "" -> last := Some (eval_arg w)
          | _ -> ())
        end)
      (FP.split_top_level '.' proc);
    let body =
      match !last with
      | Some t -> t
      | None ->
          ffi_fail opts ~code:"CBL-EFFI1"
            "foreign program has no CALL in PROCEDURE DIVISION"
    in
    let base = backend_config_of_compile_opts ~script_params:[] opts in
    let cfg =
      {
        base with
        Cabol_backend.Backend_config.target = eff;
        Cabol_backend.Backend_config.entry_mode =
          Cabol_backend.Backend_config.Main_zero;
      }
    in
    let outcome = FP.finish ~config:cfg ~target:eff ~language_id:"cabol" ctx body in
    (match outcome.Cabol_backend.Compile.artifacts with
    | None ->
        List.iter
          (fun d ->
            Printf.eprintf "error: %s\n"
              (Cabol_backend.Diagnostic.to_string d))
          outcome.Cabol_backend.Compile.diagnostics;
        compile_error_exit opts "INPUT"
    | Some artifacts ->
        if opts.Cli_args.source_map then begin
          Printf.eprintf
            "error: [BE-SOURCEMAP] source map requested but FFI programs \
             emit no source map\n";
          compile_error_exit opts "INPUT"
        end;
        if opts.Cli_args.flat then begin
          let allow_ffi, allow_ext = FF.gate_for_target eff in
          let allow_v2 = FF.gate_for_target_v2 eff in
          match
            Cabol_uplc.Flat_encode.encode_program_gated
              ~allow_uplcrane_ffi:allow_ffi ~allow_uplcrane_ext:allow_ext ~allow_uplcrane_v2:allow_v2
              artifacts.Cabol_backend.Backend_artifacts.uplc_program.version
              artifacts.Cabol_backend.Backend_artifacts.uplc_program.term
          with
          | Some bytes ->
              write_output opts.Cli_args.output (Bytes.to_string bytes)
          | None ->
              Printf.eprintf
                "error: [FFI-E4001] flat encoding refused (uplcrane \
                 builtin on Cardano target, or unencodable term)\n";
              compile_error_exit opts "INPUT"
        end
        else
          write_output opts.Cli_args.output
            artifacts.Cabol_backend.Backend_artifacts.uplc_text);
    exit 0
  end

let compile_command_raw (opts : Cli_args.compile_options) =
  if ffi_compile_command opts then ()
  else
  match
    Cabol_common.Phase_timings.with_phase Cabol_common.Phase_timings.Parse
      (fun () -> Parse.parse_file ~copy_dirs:opts.copy_dirs opts.input_file)
  with
  | Ok program ->
      (* Run semantic validation before compilation (DEF-F-09: the
         hand-rolled printer dropped the file/line/column that
         [Cli_support.print_validation_errors] keeps, so
         `cabol compile` diagnostics could not be located). *)
      (match
         Cabol_common.Phase_timings.with_phase
           Cabol_common.Phase_timings.Validate (fun () ->
             Cabol_validation.Validator.validate_program program)
       with
       | Cabol_validation.Validator.Valid -> ()
       | Cabol_validation.Validator.Invalid errors ->
           if Cli_support.print_validation_errors opts.input_file errors then
             compile_error_exit opts "INPUT");

      require_type_safe ~on_error:(fun () -> compile_error_exit opts "INPUT") program;

      if
        opts.params_sidecar <> None
        && program.Cabol_common.Ast.environment.node.compiler_target
           = Cabol_common.Ast.MidnightZkirV1
      then begin
        Printf.eprintf
          "error: [BE-PARAM-TARGET] --params requires COMPILER-TARGET. \
           CARDANO-UPLC-V3: script parameters are applied at compile time \
           to the Cardano UPLC entry (SUB-PARAM-1); the Midnight target \
           has no parameter channel.\n";
        compile_error_exit opts "INPUT"
      end;

      if
        program.Cabol_common.Ast.environment.node.compiler_target
        = Cabol_common.Ast.MidnightZkirV1
      then begin
        let policy = check_policy_for program opts.check_cli in
        Cabol_common.Check_policy.report policy;
        match Cabol_common.Check_policy.refusal ~route:"midnight" policy with
        | Some msg ->
            let open Cabol_common.Check_policy in
            let file, line, column =
              match
                List.find_map
                  (fun (_, origin) ->
                    match origin with
                    | Source directive ->
                        Some (directive.file, directive.line, directive.column)
                    | Command_line -> None)
                  policy.suppressed
              with
              (* D4 (user decision 2026-10-27): a directive-sourced
                 column is a 0-based loc column, so print it 1-based;
                 the no-directive default is already 1-based. *)
              | Some (file, line, column) -> (file, line, column + 1)
              | None -> (opts.input_file, 1, 1)
            in
            Printf.eprintf "error: [CABOL-CHECK-ROUTE] %s:%d:%d: %s\n" file
              line column msg;
            compile_error_exit opts "INPUT"
        | None -> compile_midnight_command opts program
      end;

      if opts.midnight_summary_json then begin
        Printf.eprintf
          "error: [MIDNIGHT-SUMMARY-001] --midnight-summary-json requires \
           COMPILER-TARGET. MIDNIGHT-ZKIR-V1.\n";
        compile_error_exit opts "INPUT"
      end;
      if opts.midnight_product_common.json ||
         opts.midnight_product_common.profile_path <> None ||
         opts.midnight_product_common.network <> None ||
         opts.midnight_product_common.state_directory <> None ||
         opts.midnight_product_common.timeout_seconds <> None ||
         opts.midnight_product_common.zkir_version <> None ||
         opts.midnight_product_common.ledger_version <> None ||
         opts.midnight_product_common.ir_major <> None ||
         opts.midnight_zkir_version <> None ||
         opts.midnight_ledger_version <> None ||
         opts.midnight_ir_major <> None then begin
        Printf.eprintf "error: [TARGET-COMMAND] Midnight product compile options require COMPILER-TARGET. MIDNIGHT-ZKIR-V1.\n";
        compile_error_exit opts "INPUT"
      end;

      compile_cardano opts program
  | Error err ->
      Parse.print_error err;
      compile_error_exit opts "INPUT"

let compile_command (opts : Cli_args.compile_options) =
  match
    Cabol_testing.Test_cli.with_stripped_file Cabol_testing.Test_spec.Caboll
      ~path:opts.Cli_args.input_file
      ~f:(fun eff ->
        compile_command_raw { opts with Cli_args.input_file = eff })
  with
  | Ok () -> ()
  | Error msg ->
      Printf.eprintf "error: %s\n" msg;
      exit 2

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
          Printf.eprintf
            "Error: %s: copybook not found: %s (searched in: %s)\n" filename
            name
            (String.concat ", " (Filename.dirname filename :: copy_dirs));
          exit 1
      | Cabol_preprocessor.Preprocessor.CircularCopy files ->
          Printf.eprintf "Error: %s: circular COPY dependency: %s\n" filename
            (String.concat " -> " (List.rev files));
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
  Buffer.add_string batch_args (Filename.quote Sys.executable_name ^ " batch");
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
    (* DEF-F-02: this used to emit `--copy-dir`, a flag the batch parser
       has never registered (its specs are -I / --copy-path), so every
       watch re-run died in Arg.parse with "unknown option". *)
    Buffer.add_string batch_args " --copy-path ";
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

(** Compile [input_file] to backend artifacts (shared by [run]/[eval]
    and [cost]); exits with located diagnostics on any failure. *)
let compile_file_artifacts_raw ~input_file ~level ~copy_dirs ~verbose ~check_cli
    ~command_label =
  match Parse.parse_file ~copy_dirs input_file with
  | Error err ->
      Parse.print_error err;
      exit 1
  | Ok program ->
      require_cardano_target command_label program;
      (match Cabol_validation.Validator.validate_program program with
       | Cabol_validation.Validator.Valid -> ()
       | Cabol_validation.Validator.Invalid errors ->
           if Cli_support.print_validation_errors input_file errors then
             exit 1);
      require_type_safe program;
      let policy = check_policy_for program check_cli in
      let config =
        {
          (Cabol_backend.Backend_config.default ()) with
          optimization = level;
          language_id = "cabol";
        }
      in
      cardano_artifacts ~source_path:input_file ~verbose
        ~on_error:(fun () -> exit 1) ~config ~policy program

let compile_file_artifacts ~input_file ~level ~copy_dirs ~verbose ~check_cli
    ~command_label =
  match
    Cabol_testing.Test_cli.with_stripped_file Cabol_testing.Test_spec.Caboll
      ~path:input_file
      ~f:(fun eff ->
        compile_file_artifacts_raw ~input_file:eff ~level ~copy_dirs ~verbose
          ~check_cli ~command_label)
  with
  | Ok arts -> arts
  | Error msg ->
      Printf.eprintf "error: %s\n" msg;
      exit 2

let eval_inputs_of ~datum ~redeemer ~context =
  let parse label = function
    | None -> None
    | Some s -> (
        match Cabol_backend.Cli_eval.parse_data s with
        | Ok d -> Some d
        | Error msg ->
            Printf.eprintf "error: %s: %s\n" label msg;
            exit 2)
  in
  {
    Cabol_backend.Cli_eval.datum = parse "--datum" datum;
    redeemer = parse "--redeemer" redeemer;
    context = parse "--context" context;
  }

let exit_of_eval_outcome outcome =
  if Cabol_backend.Eval_reference.is_unit_success outcome then 0
  else if Cabol_backend.Eval_reference.is_unsupported outcome then 3
  else 1

(** Run command: compile and evaluate. Legacy routes are preserved:
    arguments after a literal [--] (the [pluc_args]) and the bare
    no-inputs form invoke external [pluc] exactly as before. When
    [--datum]/[--redeemer]/[--context] are supplied the in-tree
    reference evaluator runs, unless [--pluc] forces external pluc. *)
let run_command (opts : Cli_args.run_options) =
  let artifacts =
    compile_file_artifacts ~input_file:opts.input_file
      ~level:opts.optimization_level ~copy_dirs:opts.copy_dirs
      ~verbose:opts.verbose ~check_cli:opts.check_cli
      ~command_label:"cabol run"
  in
  let uplc_text = artifacts.uplc_text in
  let has_inputs =
    opts.datum <> None || opts.redeemer <> None || opts.context <> None
  in
  if opts.pluc && has_inputs then begin
    let inputs =
      eval_inputs_of ~datum:opts.datum ~redeemer:opts.redeemer
        ~context:opts.context
    in
    match Cabol_backend.Cli_eval.pluc_evaluate artifacts inputs with
    | Error msg ->
        Printf.eprintf "error: pluc: %s\n" msg;
        exit 1
    | Ok result ->
        output_bytes stdout result.stdout;
        output_bytes stderr result.stderr;
        (match result.status with
         | Cabol_backend.Pluc_process.Exited code -> exit code
         | Cabol_backend.Pluc_process.Signaled _ -> exit 1)
  end
  else if has_inputs then begin
    let inputs =
      eval_inputs_of ~datum:opts.datum ~redeemer:opts.redeemer
        ~context:opts.context
    in
    let outcome = Cabol_backend.Cli_eval.evaluate artifacts inputs in
    List.iter print_endline
      (Cabol_backend.Cli_eval.run_outcome_lines "run" outcome);
    exit (exit_of_eval_outcome outcome)
  end
  else begin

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
  end

(** Uniform [cost]: compile (honoring optimization and check-class
    flags) and print Flat bytes, AST size, and ExBudget. ExBudget comes
    from external [pluc] when evaluation inputs are supplied (or
    [--pluc] is given); otherwise the size lines plus an honest note. *)
let cost_command (opts : Cli_args.cost_options) =
  let artifacts =
    compile_file_artifacts ~input_file:opts.input_file
      ~level:opts.optimization_level ~copy_dirs:opts.copy_dirs
      ~verbose:opts.verbose ~check_cli:opts.check_cli
      ~command_label:"cabol cost"
  in
  let inputs =
    eval_inputs_of ~datum:opts.datum ~redeemer:opts.redeemer
      ~context:opts.context
  in
  let cpu_mem =
    if opts.pluc || inputs.Cabol_backend.Cli_eval.context <> None
       || inputs.datum <> None || inputs.redeemer <> None then
      match Cabol_backend.Cli_eval.pluc_evaluate artifacts inputs with
      | Ok result -> (
          let text =
            Bytes.to_string result.stdout ^ Bytes.to_string result.stderr
          in
          Option.map (fun c ->
              (c.Cabol_backend.Pluc_process.cpu, c.mem))
            (Cabol_backend.Pluc_process.cost_line_of_output text))
      | Error _ -> None
    else None
  in
  List.iter print_endline
    (match cpu_mem with
     | Some (cpu, mem) ->
         Cabol_backend.Cli_eval.cost_lines ~cpu_mem:(cpu, mem) artifacts
     | None -> Cabol_backend.Cli_eval.cost_lines artifacts);
  exit 0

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
  match Parse.parse_file ~copy_dirs:opts.copy_dirs opts.input_file with
  | Error err -> Parse.print_error err; exit 1
  | Ok program ->
      require_cardano_target "cabol blueprint" program;
      require_type_safe program;
      let check_policy = check_policy_for program opts.check_cli in
      let config = { (Cabol_backend.Backend_config.default ()) with
                     optimization = opts.optimization_level; language_id = "cabol" } in
      let artifacts = cardano_artifacts ~source_path:opts.input_file
          ~verbose:opts.verbose ~on_error:(fun () -> exit 1)
          ~config ~policy:check_policy program in
      let uplc_text = artifacts.uplc_text in
      (match
         Cabol_backend.Foreign_ffi.target_rejection
           Cabol_backend.Backend_config.Cardano_uplc_v3
           artifacts.uplc_program.term
       with
       | Some msg ->
           Printf.eprintf "error: [FFI-E4001] CIP-57 blueprint refused: %s\n" msg;
           exit 1
       | None -> ());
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
      let text =
        Cabol_common.Check_policy.annotate_json
          (Cabol_common.Cip57.to_string blueprint) check_policy
      in
      write_output opts.output (text ^ "\n")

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
  let url = strip_suffix url ".git" in
  (* DEF-F-11: normalization could emit a non-URL (e.g. `git@:path` from
     a malformed remote, or a caller-supplied plain word), which then
     flowed into the CIP-0171 manifest as sourceUrl. Validate the shape;
     the manifest field must be an actual URL. *)
  if has_prefix url "https://" || has_prefix url "http://" then url
  else
    failwith
      (Printf.sprintf
         "CIP-0171 sourceUrl %S is not an http(s) URL after normalization; \
          pass a valid --source-url URL" url)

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

let compile_json_requested () =
  let rec requested = function
    | [] | "--" :: _ -> false
    | "--json" :: _ -> true
    | _ :: rest -> requested rest in
  match Array.to_list Sys.argv with
  | _ :: "compile" :: args -> requested args
  | _ -> false

let reject_compile_json kind =
  if compile_json_requested () then
      exit (Midnight_product_commands.report_error ~json:true (Midnight_product_bridge.error kind))

(** [cabol check FILE.cabol] is the uniform source check; the Midnight
    product [check] claims bundle paths. A [.cabol] source file routes
    to the source checker (existing Midnight bundle checks unchanged). *)
let source_check_requested () =
  match Array.to_list Sys.argv with
  | _ :: "check" :: rest ->
      (* [--json] requests the structured Midnight source-check report
         from the product CLI; routing it to the plain source checker
         dies on the replay-only --json gate in Cli_args. *)
      not (List.mem "--json" rest)
      && List.exists
           (fun a -> Filename.check_suffix a ".cabol" && Sys.file_exists a)
           rest
  | _ -> false

(** [cabol blaster FILE -o DIR] uses the real CABOL parse/typecheck/
    [compile_from_cps] path and [Blaster_gen.generate_with_prep_fuel],
    the same generator as [cabol compile --blaster]. Unlike that flag,
    a source with no theorem is an error. Flags may precede or follow
    FILE. Intercepted before the Midnight product CLI and [Arg]. *)
let run_cabol_blaster () =
  match Array.to_list Sys.argv with
  | _ :: "blaster" :: rest -> (
      match
        Cabol_blaster.Blaster_family.parse_blaster_argv
          ~language:Cabol_blaster.Blaster_family.Cabol rest
      with
      | Error status -> exit status
      | Ok args ->
          let level =
            Option.value args.ba_optimization
              ~default:Cabol_common.Optimization_level.default
          in
          match Parse.parse_file ~copy_dirs:args.ba_copy_dirs args.ba_file with
          | Error err ->
              Parse.print_error err;
              exit 1
          | Ok program ->
              require_cardano_target "cabol blaster" program;
              (match Cabol_validation.Validator.validate_program program with
              | Cabol_validation.Validator.Valid -> ()
              | Cabol_validation.Validator.Invalid errors ->
                  if
                    Cli_support.print_validation_errors args.ba_file errors
                  then exit 1);
              require_type_safe program;
              if
                program.Cabol_common.Ast.verification.node.blaster_theorems
                = []
              then (
                Printf.eprintf "cabol blaster: no theorem declared in %s\n"
                  args.ba_file;
                exit 1);
              let policy = check_policy_for program args.ba_unchecked in
              let config =
                { (Cabol_backend.Backend_config.default ()) with
                  optimization = level;
                  language_id = "cabol" }
              in
              let artifacts =
                cardano_artifacts ~source_path:args.ba_file
                  ~verbose:args.ba_verbose ~on_error:(fun () -> exit 1)
                  ~config ~policy program
              in
              let flat_bytes =
                try
                  pluc_flat_encode
                    artifacts.Cabol_backend.Backend_artifacts.uplc_text
                with Failure msg ->
                  Printf.eprintf "cabol blaster: %s\n" msg;
                  exit 1
              in
              (try
                 Cabol_blaster.Blaster_gen.generate_with_prep_fuel ~program
                   ~uplc_text:
                     artifacts.Cabol_backend.Backend_artifacts.uplc_text
                   ~flat_bytes ~output_dir:args.ba_output_dir
                   ~prep_fuel:args.ba_prep_fuel
                   ~solver_timeout:args.ba_solver_timeout;
                 Printf.eprintf "Wrote Blaster project %s\n"
                   args.ba_output_dir;
                 exit 0
               with Failure msg ->
                 Printf.eprintf "cabol blaster: %s\n" msg;
                 exit 1))
  | _ -> ()

(* [cabol test FILE]: compile the stripped source through the real
    pipeline (same parse/validate/typecheck/backend route as
    [run]/[cost]) and evaluate inline tests against the compiled
    UPLC. Parse errors of the contract itself exit 2 (usage class);
    other compile failures exit 1 via the runner's compile hook. *)
let test_compile_artifacts ~(path : string) ~(level : Cabol_common.Optimization_level.t option)
    ~(copy_dirs : string list) ~(check_cli : Cabol_common.Check_policy.cli)
    (stripped : string) : Cabol_backend.Backend_artifacts.t option =
  let dir = Filename.dirname path in
  let base = Filename.basename path in
  (* O_EXCL create: a pre-planted symlink at the predictable temp name
     must never be followed (that would clobber its target). Retry with a
     numeric suffix; fail closed if every candidate exists. *)
  let rec create_tmp attempt =
    let suffix =
      if attempt = 0 then "" else Printf.sprintf "-%d" attempt
    in
    let candidate =
      Filename.concat dir
        (Printf.sprintf ".teststrip-%d%s-%s" (Unix.getpid ()) suffix base)
    in
    match
      (try
         Some
           (Unix.openfile candidate [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_EXCL ]
              0o600)
       with Unix.Unix_error (Unix.EEXIST, _, _) -> None)
    with
    | Some fd -> (candidate, fd)
    | None ->
        if attempt >= 100 then failwith "cabol test: cannot create temp file"
        else create_tmp (attempt + 1)
  in
  let tmp, tmp_fd = create_tmp 0 in
  Fun.protect
    ~finally:(fun () -> if Sys.file_exists tmp then Sys.remove tmp)
    (fun () ->
      let oc = Unix.out_channel_of_descr tmp_fd in
      output_string oc stripped;
      close_out oc;
      match Parse.parse_file ~copy_dirs tmp with
      | Error err ->
          Parse.print_error err;
          None
      | Ok program -> (
          require_cardano_target "cabol test" program;
          match Cabol_validation.Validator.validate_program program with
          | Cabol_validation.Validator.Invalid errors
            when Cli_support.print_validation_errors path errors ->
              None
          | _ -> (
              match Cabol_validation.Type_checker.check_program program with
              | [] -> (
                  let policy = check_policy_for program check_cli in
                  let config =
                    {
                      (Cabol_backend.Backend_config.default ()) with
                      optimization =
                        (match level with
                        | Some l -> l
                        | None -> Cabol_common.Optimization_level.default);
                      language_id = "cabol";
                    }
                  in
                  (match Cabol_cir.compile ~source_path:path ~policy config program with
                   | Error ds ->
                       print_backend_diagnostics ~verbose:false ds;
                       None
                   | Ok result -> (
                       print_backend_diagnostics ~verbose:false
                         result.diagnostics;
                       result.artifacts)))
              | issues ->
                  Cli_support.print_type_errors issues;
                  None)))

let test_command (opts : Cli_args.test_options) =
  let seed =
    match Int64.of_string_opt opts.Cli_args.seed with
    | Some v -> v
    | None -> (
        match int_of_string_opt opts.Cli_args.seed with
        | Some n -> Int64.of_int n
        | None ->
            Printf.eprintf "error: cabol test: bad --seed %S\n" opts.Cli_args.seed;
            exit 2)
  in
  let test_opts : Cabol_testing.Test_cli.options =
    {
      file = opts.input_file;
      cases = opts.cases;
      seed;
      max_shrinks = opts.max_shrinks;
      level = Some opts.optimization_level;
      pluc = opts.pluc;
      check_cli = opts.check_cli;
    }
  in
  let code =
    Cabol_testing.Test_cli.run_with_compile ~tool:"cabol"
      Cabol_testing.Test_spec.Caboll test_opts
      ~compile:(fun level check_cli stripped ->
        test_compile_artifacts ~path:opts.input_file
          ~level:(match level with Some l -> Some l | None -> Some opts.optimization_level)
          ~copy_dirs:opts.copy_dirs ~check_cli stripped)
  in
  exit code

let test_requested () =
  match Array.to_list Sys.argv with
  | _ :: "test" :: _ -> true
  | _ -> false

let main () =
  run_cabol_blaster ();
  (match Array.to_list Sys.argv with
   | _ :: ("midnight" :: _ as args) ->
       exit (Midnight_product_commands.midnight_direct args)
   | _ -> ());
  try
    (match
       (if source_check_requested () then Midnight_product_cli.Unhandled
        else Midnight_product_cli.parse (Array.to_list Sys.argv |> List.tl))
     with
     | Midnight_product_cli.Unhandled -> ()
     | Midnight_product_cli.Parsed command -> exit (Midnight_product_commands.run command)
     | Midnight_product_cli.Help help -> print_string help; exit 0
     | Midnight_product_cli.Error message ->
         if Array.exists ((=) "--json") Sys.argv then
           exit (Midnight_product_commands.report_error ~json:true
             (Midnight_product_bridge.error "INPUT"))
         else begin Printf.eprintf "error: [MIDNIGHT-PRODUCT-INPUT] %s\n" message; exit 2 end);
    match Cli_args.parse_args ~raise_errors:(compile_json_requested ()) () with
    | Parse (filename, copy_dirs) -> parse_command filename copy_dirs
    | Ast (filename, copy_dirs) -> ast_command filename copy_dirs
    | Cps (filename, copy_dirs) -> cps_command filename copy_dirs
    | Compile opts -> compile_command opts
    | Check (filename, copy_dirs) -> check_command filename copy_dirs
    | Cost opts -> cost_command opts
    | Version -> version_command ()
    | Batch opts -> batch_command opts
    | Watch opts -> watch_command opts
    | Run opts -> run_command opts
    | Replay opts -> replay_command opts
    | Preprocess (filename, copy_dirs) -> preprocess_command filename copy_dirs
    | Blueprint opts -> blueprint_command opts
    | Cip171 opts -> cip171_command opts
    | Test opts -> test_command opts
  with
  | Failure msg ->
      reject_compile_json "INPUT";
      Printf.eprintf "Error: %s\n" msg;
      exit (if test_requested () then 2 else 1)
  (* DEF-F-08: a missing file, unwritable path, or failed mkdir used to
     escape as a raw unhandled Sys_error/Unix_error crash. *)
  | Sys_error msg ->
      reject_compile_json "ENVIRONMENT";
      Printf.eprintf "Error: %s\n" msg;
      exit 1
  | Unix.Unix_error (err, fn, arg) ->
      reject_compile_json "ENVIRONMENT";
      Printf.eprintf "Error: %s: %s: %s\n" fn (Unix.error_message err) arg;
      exit 1
  (* Wave P0 safety net: unexpected internal raises become a coded
     BE-INTERNAL diagnostic instead of a raw OCaml crash dump. The
     [Failure] arm above stays bare-message because CABOL commands
     raise [Failure] deliberately for user-facing errors. *)
  | Invalid_argument msg ->
      reject_compile_json "INPUT";
      Printf.eprintf "%s\n"
        (Cabol_backend.Diagnostic.to_string
           (Cabol_backend.Diagnostic.error ~code:"BE-INTERNAL"
              ~message:("internal compiler error: " ^ msg)
              ~help:"internal compiler error — please report" ()));
      exit 1
  | Assert_failure _ ->
      reject_compile_json "INPUT";
      Printf.eprintf "%s\n"
        (Cabol_backend.Diagnostic.to_string
           (Cabol_backend.Diagnostic.error ~code:"BE-INTERNAL"
              ~message:"internal compiler error: assertion failure"
              ~help:"internal compiler error — please report" ()));
      exit 1
  | Arg.Bad msg ->
      reject_compile_json "INPUT";
      Printf.eprintf "%s" msg;
      exit (if test_requested () then 2 else 1)
  | Arg.Help msg ->
      Printf.printf "%s" msg;
      exit 0

let () = main ()
