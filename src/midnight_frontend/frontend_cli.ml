type command = Check | Compile | Direct

type options = {
  command : command;
  source_path : string;
  output_dir : string option;
  format : Midnight_product_cli.midnight_format option;
  prove : Midnight_product_cli.midnight_prove;
  verify : bool;
  common : Midnight_product_cli.common;
}

type parse_error = { message : string; json : bool }
type parse_result = Parsed of options | Help of string | Error of parse_error

type checked_snapshot = {
  checked : Cabol_midnight.Checked_input.checked;
  source_digest : string;
}

type privacy_source = {
  claims_source : filename:string -> source:string -> bool;
  check_source : filename:string -> source:string ->
    (Cabol_midnight.Privacy_input.checked,
     Cabol_midnight.Checked_input.diagnostic list) result;
}

type map_source = {
  claims_source : filename:string -> source:string -> bool;
  check_source : filename:string -> source:string ->
    (Cabol_midnight.Map_input.checked,
     Cabol_midnight.Checked_input.diagnostic list) result;
}

type composition_source = {
  claims_source : filename:string -> source:string -> bool;
  check_source : filename:string -> source:string ->
    (Cabol_midnight.Map_privacy_input.checked,
     Cabol_midnight.Checked_input.diagnostic list) result;
}

type bounded_source = {
  claims_source : filename:string -> source:string -> bool;
  check_source : filename:string -> source:string ->
    (Cabol_midnight.Bounded_vector_input.checked,
     Cabol_midnight.Checked_input.diagnostic list) result;
}

let parse args =
  match Midnight_product_cli.parse_midnight_direct args with
  | Midnight_product_cli.MParsed direct ->
      Parsed
        {
          command =
            (match direct.Midnight_product_cli.mode with
             | Midnight_product_cli.MCheck -> Check
             | Midnight_product_cli.MCompile -> Compile
             | Midnight_product_cli.MDirect -> Direct);
          source_path = direct.source_path;
          output_dir = direct.output_dir;
          format = direct.format;
          prove = direct.prove;
          verify = direct.verify;
          common = direct.common;
        }
  | Midnight_product_cli.MHelp text -> Help text
  | Midnight_product_cli.MError error ->
      Error { message = error.message; json = error.json }

let read_source path =
  let channel = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr channel) (fun () ->
    really_input_string channel (in_channel_length channel))

let selected ~claims_source args =
  let args =
    match args with "midnight" :: rest -> rest | args -> args
  in
  if Frontend_bundle.selected args then true else match args with
  | ("check" | "compile") :: rest ->
      let rec scan source = function
        (* Cabol backend targets ([--target uplcrane-v1] etc.) are not
           Midnight targets; keep them on the language compile route. *)
        | "--target" :: v :: rest
          when List.mem v
                 [ "uplcrane-v1"; "uplcrane-v1-ext"; "uplcrane-v2";
                   "cardano-uplc-v3";
                   "UPLCRANE-V1"; "UPLCRANE-V1-EXT"; "UPLCRANE_V1";
                   "UPLCRANE_V1_EXT"; "UPLCRANE-V2"; "UPLCRANE_V2";
                   "Plutus V1"; "Plutus V2"; "Plutus V3" ] ->
            scan source rest
        | "--target" :: _ -> true
        | "--source" :: path :: rest -> scan (Some path) rest
        | ("-o" | "--out" | "--compact-out" | "--map" | "--fingerprint"
          | "--params" | "--mode" | "--profile" | "--network" | "--timeout"
          | "--state-dir" | "--witness-config" | "--format"
          | "--zkir-version" | "--ledger-version" | "--ir-major")
          :: _ :: rest -> scan source rest
        | flag :: rest when String.starts_with ~prefix:"-" flag -> scan source rest
        | path :: rest -> scan (match source with None -> Some path | _ -> source) rest
        | [] -> (match source with
            | None -> false
            | Some filename ->
                try claims_source ~filename ~source:(read_source filename)
                with Sys_error _ | Unix.Unix_error _ -> false)
      in
      scan None rest
  | _ -> false

let admit_source
    ~(check_source :
       filename:string -> source:string ->
       (Cabol_midnight.Checked_input.checked,
        Cabol_midnight.Checked_input.diagnostic list) result)
    ~filename ~source
    : (checked_snapshot, Cabol_midnight.Checked_input.diagnostic list) result =
  let source_digest =
    Digestif.SHA256.(to_hex (digest_string source))
  in
  match check_source ~filename ~source with
  | Error diagnostics -> Error diagnostics
  | Ok checked -> Ok { checked; source_digest }

let json_error ?diagnostics ?warnings code message exit_code =
  `Assoc (
    [
      "format", `String "cabol-midnight-product-result";
      "version", `Int 1;
      "ok", `Bool false;
      "error", `Assoc [
        "code", `String code;
        "message", `String message;
        "exitCode", `Int exit_code;
      ];
      "diagnostics", `List (Option.value diagnostics ~default:[]);
    ]
    @ (match warnings with
       | None -> []
       | Some warnings ->
           [ "warnings",
             `List (List.map (fun text -> `String text) warnings) ]))

let diagnostic_json (diagnostic : Cabol_midnight.Checked_input.diagnostic) =
  let span = diagnostic.span in
  `Assoc [
    "code", `String diagnostic.code;
    "message", `String diagnostic.message;
    "span", `Assoc [
      "filename", `String span.filename;
      "lineStart", `Int span.line_start;
      "columnStart", `Int span.col_start;
      "lineEnd", `Int span.line_end;
      "columnEnd", `Int span.col_end;
    ];
  ]

let report_diagnostics ~json diagnostics =
  List.iter (fun diagnostic ->
    let span = diagnostic.Cabol_midnight.Checked_input.span in
    Printf.eprintf "%s:%d:%d: error: [%s] %s\n%!"
      span.filename span.line_start span.col_start diagnostic.code diagnostic.message)
    diagnostics;
  if json then
    Yojson.Safe.to_channel stdout
      (json_error ~diagnostics:(List.map diagnostic_json diagnostics)
         "MIDNIGHT-PRODUCT-INPUT" "Invalid source input" 2);
  if json then output_char stdout '\n';
  flush stdout;
  2

let report_product_error ~json ?warnings error =
  let warnings = Option.value warnings ~default:[] in
  if json then
    Yojson.Safe.to_channel stdout
      (json_error
         ?warnings:(if warnings = [] then None else Some warnings)
         error.Midnight_product_bridge.code error.message error.exit_code)
  else
    Printf.eprintf "error: [%s] %s\n%!" error.code error.message;
  if json then output_char stdout '\n';
  flush stdout;
  error.exit_code

(** Preserve a [Direct_lifecycle] compile failure's actual code and
    detail instead of collapsing it to the generic ENVIRONMENT
    bridge error. The exit code stays the ENVIRONMENT one (4) so
    callers keying on exit status are unaffected. *)
let product_error_of_lifecycle
    (error : Cabol_midnight.Direct_lifecycle.error) :
    Midnight_product_bridge.error =
  let base = Midnight_product_bridge.error "ENVIRONMENT" in
  {
    Midnight_product_bridge.code = error.Cabol_midnight.Direct_lifecycle.code;
    message = error.detail;
    exit_code = base.exit_code;
    operation_id = None;
  }

let print_json value =
  Yojson.Safe.to_channel stdout value;
  output_char stdout '\n';
  flush stdout

let report_cli_error ~json message =
  if json then
    print_json
      (json_error "MIDNIGHT-PRODUCT-INPUT" "Invalid command input" 2)
  else Printf.eprintf "error: %s\n%!" message;
  2

let is_directory path =
  try (Unix.stat path).Unix.st_kind = Unix.S_DIR
  with Unix.Unix_error _ -> false

let rec mkdir_p path =
  if path = "" || path = "." || Sys.file_exists path then ()
  else begin
    mkdir_p (Filename.dirname path);
    try Unix.mkdir path 0o755 with Unix.Unix_error _ -> ()
  end

let write_text_file path text =
  let channel = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out_noerr channel) (fun () ->
    output_string channel text)

let read_text_file path =
  let channel = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr channel) (fun () ->
    really_input_string channel (in_channel_length channel))

(** Artifact text for the pure (toolchain-free) direct formats. [bundle]
    and [all] are handled by [Product_service.compile], never here. *)
let artifact_for format prepared =
  let module F = Midnight_product_cli in
  let module P = Cabol_midnight.Product_service in
  match format with
  | F.Abi -> Some ("contract.midnight-abi.json", P.abi_text prepared)
  | F.Compact ->
      Some ("contract.compact", Cabol_midnight.Compact_gen.render (P.ir prepared))
  | F.Zkir ->
      Some
        ( "contract.midnight-exec.json",
          Cabol_midnight.Exec_ir_emit.render (P.ir prepared) )
  | F.Json | F.Bundle | F.All -> None

let emit_artifact ~json ~output_dir format prepared =
  match artifact_for format prepared with
  | None -> assert false
  | Some (name, text) -> begin
      match output_dir with
      | None ->
          print_string text;
          if not (String.ends_with ~suffix:"\n" text) then print_newline ();
          flush stdout;
          0
      | Some dir ->
          mkdir_p dir;
          let path = Filename.concat dir name in
          write_text_file path text;
          if json then
            print_json (Cabol_midnight.Product_service.source_check_json prepared)
          else Printf.printf "Wrote %s.\n%!" path;
          0
    end

let default_bundle_dir source_path =
  let base =
    try Filename.chop_extension source_path
    with Invalid_argument _ -> source_path
  in
  base ^ ".midnight"

let output_or_stdout ~json ~output_dir name source_path : (unit, unit) result =
  let text : (string, unit) result =
    try Ok (read_text_file source_path)
    with Sys_error _ | Unix.Unix_error _ -> Error ()
  in
  match text with
  | Error () -> Error ()
  | Ok text -> begin
      match output_dir with
      | None ->
          print_string text;
          if not (String.ends_with ~suffix:"\n" text) then print_newline ();
          flush stdout;
          Ok ()
      | Some dir ->
          mkdir_p dir;
          let path = Filename.concat dir name in
          write_text_file path text;
          if not json then Printf.printf "Wrote %s.\n%!" path;
          Ok ()
    end

exception Bundle_abort of int

(** Direct [<lang> midnight BUNDLE ...]: offline package check, ABI
    extraction, or proof through the local runner. Never source admission. *)
let run_direct_bundle options =
  let json = options.common.Midnight_product_cli.json in
  let fail_with kind =
    raise (Bundle_abort (report_product_error ~json
                           (Midnight_product_bridge.error kind)))
  in
  try
    let descriptor =
      match
        Cabol_midnight.Direct_package_check.check
          ~root:(Midnight_product_config.absolute options.source_path)
      with
      | Ok descriptor -> descriptor
      | Error _ -> fail_with "PACKAGE"
    in
    let field key =
      match descriptor with
      | `Assoc rows -> (
          match List.assoc_opt key rows with
          | Some value -> value
          | None -> fail_with "PACKAGE")
      | _ -> fail_with "PACKAGE"
    in
    let module F = Midnight_product_cli in
    (match options.format with
     | Some (F.Compact | F.Zkir) ->
         report_cli_error ~json
           "--format compact/zkir is unavailable for a bundle directory; use abi, json, bundle, or all"
     | Some F.Abi ->
         let root = match field "root" with `String s -> s | _ -> "" in
         let abi_path = Filename.concat root "contract.midnight-abi.json" in
         (match output_or_stdout ~json ~output_dir:options.output_dir
                  "contract.midnight-abi.json" abi_path with
          | Ok () -> 0
          | Error () -> fail_with "PACKAGE")
     | _ -> begin
         match options.prove with
         | F.Prove_bare ->
             report_cli_error ~json
               "--prove requires a scenarios file (SCENARIOS.json)"
         | F.Prove_file scenarios -> begin
             match
               Frontend_bundle.prove_descriptor ~descriptor ~scenarios
                 options.common
             with
             | Error error -> report_product_error ~json error
             | Ok (result, code) ->
                 print_json result;
                 code
           end
         | F.No_prove ->
             let circuits = field "circuits" in
             let deployment_ready =
               match circuits with
               | `List rows ->
                   List.exists
                     (fun row ->
                       match row with
                       | `Assoc fields ->
                           List.assoc_opt "class" fields
                           = Some (`String "provable")
                       | _ -> false)
                     rows
               | _ -> false
             in
             let report =
               `Assoc
                 [
                   "format", `String "cabol-bundle-check";
                   "version", `Int 1;
                   "kind", `String "bundle";
                   "packageDigest", field "packageDigest";
                   "compileSucceeded", `Bool true;
                   "artifactReady", `Bool true;
                   "deploymentReady", `Bool deployment_ready;
                   "proofVerified", `String "not-requested";
                   "chainOutcome", `String "not-requested";
                   "circuits", circuits;
                 ]
             in
             if json then print_json report
             else Printf.printf "Check passed (bundle).\n%!";
             0
       end)
  with Bundle_abort code -> code

let run ?(bounded_source : bounded_source option)
    ?(composition_source : composition_source option)
    ?(map_source : map_source option) ?(privacy_source : privacy_source option)
    ~check_source args =
  match Frontend_bundle.run args with
  | Some status -> status
  | None -> match parse args with
  | Help text -> print_string text; flush stdout; 0
  | Error error -> report_cli_error ~json:error.json error.message
  | Parsed options ->
      let json = options.common.Midnight_product_cli.json in
      (* Version flags are validated up front (each CLI flag wins only over
         its own CABOL_MIDNIGHT_* counterpart): conflicts fail closed
         before any source admission or artifact output. *)
      (match
         Cabol_midnight.Official_external_contract.version_selection_of_env
           ?zkir_version:options.common.zkir_version
           ?ledger_version:options.common.ledger_version
           ?ir_major:options.common.ir_major ()
       with
      | Error _ ->
          report_product_error ~json
            (Midnight_product_bridge.error "ENVIRONMENT")
      | Ok sel ->
          if options.command = Direct && is_directory options.source_path then
            run_direct_bundle options
          else
          let admitted = try
        let source = read_source options.source_path in
        let filename = options.source_path in
        let source_digest = Digestif.SHA256.(to_hex (digest_string source)) in
        let prepared : (Cabol_midnight.Product_service.prepared,
                        Cabol_midnight.Checked_input.diagnostic list) result =
          match composition_source, map_source, privacy_source, bounded_source with
          | _, _, _, Some bounded when bounded.claims_source ~filename ~source ->
              (match bounded.check_source ~filename ~source with
               | Error diagnostics -> Error diagnostics
               | Ok checked -> Cabol_midnight.Product_service.prepare_bounded_vector ~ir_major:sel.sel_ir_major checked)
          | Some composition, _, _, _ when composition.claims_source ~filename ~source ->
              (match composition.check_source ~filename ~source with
               | Error diagnostics -> Error diagnostics
               | Ok checked -> Cabol_midnight.Product_service.prepare_map_privacy ~ir_major:sel.sel_ir_major checked)
          | _, Some map, _, _ when map.claims_source ~filename ~source ->
              (match map.check_source ~filename ~source with
               | Error diagnostics -> Error diagnostics
               | Ok checked -> Cabol_midnight.Product_service.prepare_map ~ir_major:sel.sel_ir_major checked)
          | _, _, Some privacy, _ when privacy.claims_source ~filename ~source ->
              (match privacy.check_source ~filename ~source with
               | Error diagnostics -> Error diagnostics
               | Ok checked -> Cabol_midnight.Product_service.prepare_privacy ~ir_major:sel.sel_ir_major checked)
          | _ ->
              (match admit_source ~check_source ~filename ~source with
               | Error diagnostics -> Error diagnostics
               | Ok snapshot ->
                   Cabol_midnight.Product_service.prepare_checked ~ir_major:sel.sel_ir_major snapshot.checked)
        in
        Result.map (fun prepared -> prepared, source_digest) prepared
      with
      | Sys_error _ | Unix.Unix_error _ ->
          Error [ {
            Cabol_midnight.Checked_input.code = "MIDNIGHT-SOURCE-READ";
            message = "Could not read source file";
            span = {
              Cabol_midnight.Checked_input.filename = options.source_path;
              line_start = 1; col_start = 1; line_end = 1; col_end = 1;
            };
          } ]
      in
      (match admitted with
       | Error diagnostics -> report_diagnostics ~json diagnostics
       | Ok (prepared, source_digest) ->
           (* R2: post-commit SIGALRM/toolchain diagnostics from
              [Product_service.compile] are forwarded to stderr here
              AND collected into the JSON report's [warnings] field
              (uniform with midnight_product_commands, which already
              forwards to stderr). Previously this frontend dropped
              [~on_diagnostic] entirely, so a success-with-diagnostic
              compile deadline was invisible on this route. *)
           let compile_diagnostics : string list ref = ref [] in
           let do_compile (output_dir : string) :
               (Cabol_midnight.Direct_lifecycle.compilation,
                Midnight_product_bridge.error)
               result =
             match Midnight_product_config.load options.common with
             | Error error -> Error error
             | Ok selected ->
                 let toolchain =
                   Midnight_product_config.toolchain
                     ?zkir_version:options.common.zkir_version
                     ?ledger_version:options.common.ledger_version
                     ?ir_major:options.common.ir_major
                     selected
                 in
                 (match toolchain with
                  | Error error -> Error error
                  | Ok toolchain ->
                      (match Cabol_midnight.Product_service.compile
                               ?timeout_seconds:options.common.timeout_seconds
                               ~on_diagnostic:(fun text ->
                                 Printf.eprintf "%s\n%!" text;
                                 compile_diagnostics := text :: !compile_diagnostics)
                               prepared ~toolchain ~source_digest ~output_dir () with
                       | Error lifecycle_error ->
                           Error (product_error_of_lifecycle lifecycle_error)
                       | Ok result -> Ok result))
           in
           let print_compiled (output_dir : string)
               (result : Cabol_midnight.Direct_lifecycle.compilation) =
             let descriptor = result.descriptor in
             let report = `Assoc [
               "format", `String "cabol-bundle-check";
               "version", `Int 1;
               "kind", `String "bundle";
               "packageDigest", Yojson.Safe.Util.member "packageDigest" descriptor;
               "compileSucceeded", `Bool result.compile_succeeded;
               "artifactReady", `Bool result.artifact_ready;
               "deploymentReady", `Bool result.deployment_ready;
               "proofVerified", `String result.proof_verified;
               "chainOutcome", `String "not-requested";
               "circuits", Yojson.Safe.Util.member "circuits" descriptor;
               "warnings", `List (List.rev_map (fun text -> `String text) !compile_diagnostics);
             ] in
             if json then print_json report
             else Printf.printf "Compiled bundle %s.\n%!" output_dir;
             0
           in
           let check_output () =
             let report = Cabol_midnight.Product_service.source_check_json prepared in
             if json then print_json report
             else Printf.printf "Check passed (source).\n%!";
             0
           in
           (match options.command with
            | Check ->
                (match options.prove with
                 | Midnight_product_cli.No_prove -> check_output ()
                 | _ ->
                     report_cli_error ~json
                       "--prove requires a bundle directory; use midnight directly for a source file")
            | Compile ->
                let output_dir = Option.get options.output_dir in
                (match do_compile output_dir with
                 | Error error ->
                     report_product_error ~json
                       ~warnings:(List.rev !compile_diagnostics) error
                 | Ok result -> print_compiled output_dir result)
            | Direct ->
                (match options.prove with
                 | Midnight_product_cli.Prove_bare ->
                     report_cli_error ~json
                       "--prove requires a scenarios file (SCENARIOS.json)"
                 | Midnight_product_cli.Prove_file scenarios ->
                     let output_dir =
                       match options.output_dir with
                       | Some dir -> dir
                       | None -> default_bundle_dir options.source_path
                     in
                     (match do_compile output_dir with
                      | Error error ->
                          report_product_error ~json
                            ~warnings:(List.rev !compile_diagnostics) error
                      | Ok result ->
                          (match Frontend_bundle.prove_descriptor
                                   ~descriptor:result.descriptor ~scenarios
                                   options.common with
                           | Error error -> report_product_error ~json error
                           | Ok (prove_result, code) ->
                               print_json prove_result;
                               code))
                 | Midnight_product_cli.No_prove ->
                     (match options.format with
                      | None | Some Midnight_product_cli.Json -> check_output ()
                      | Some ((Midnight_product_cli.Abi | Midnight_product_cli.Compact
                                 | Midnight_product_cli.Zkir) as format) ->
                          emit_artifact ~json ~output_dir:options.output_dir
                            format prepared
                      | Some (Midnight_product_cli.Bundle | Midnight_product_cli.All) ->
                          let output_dir =
                            match options.output_dir with
                            | Some dir -> dir
                            | None -> default_bundle_dir options.source_path
                          in
                          (match do_compile output_dir with
                           | Error error ->
                               report_product_error ~json
                                 ~warnings:(List.rev !compile_diagnostics) error
                           | Ok result -> print_compiled output_dir result))))))
