type command = Check | Compile

type options = {
  command : command;
  source_path : string;
  output_dir : string option;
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

let help = {|Midnight source commands:
  frontend check SOURCE [--target MIDNIGHT-ZKIR-V1] [--json]
  frontend compile SOURCE -o BUNDLE --profile PATH
      [--network NAME] [--timeout SECONDS] [--target MIDNIGHT-ZKIR-V1] [--json]
      [--zkir-version VERSION] [--ledger-version VERSION] [--ir-major 2|3]
  frontend check BUNDLE [--prove SCENARIOS.json] [--profile PATH]
      [--state-dir PATH] [--witness-config PATH] [--timeout SECONDS] [--json]

Only the MIDNIGHT-ZKIR-V1 target is accepted by this frontend.
|}

exception Invalid of string * bool

let parse args =
  let json_requested = List.mem "--json" args in
  let bad message = raise (Invalid (message, json_requested)) in
  match args with
  | ("check" | "compile" as command_name) :: rest ->
      (try
         let profile_path = ref None and network = ref None in
         let timeout_seconds = ref None and json = ref false in
         let target = ref None and output_dir = ref None in
         let zkir_version = ref None and ledger_version = ref None in
         let ir_major = ref None in
         let source_path = ref None and seen = Hashtbl.create 8 in
         let once option =
           if Hashtbl.mem seen option then bad ("Duplicate option " ^ option);
           Hashtbl.add seen option ()
         in
         let value option = function
           | value :: remaining
             when value <> "" && not (String.starts_with ~prefix:"--" value) ->
               value, remaining
           | _ -> bad ("Missing value for " ^ option)
         in
         let set_text option target_ref remaining =
           once option;
           let value, remaining = value option remaining in
           target_ref := Some value;
           remaining
         in
         let rec collect = function
           | [] -> ()
           | ("--help" | "-h") :: _ -> raise Exit
           | "--profile" :: remaining -> collect (set_text "--profile" profile_path remaining)
           | "--network" :: remaining -> collect (set_text "--network" network remaining)
           | "--target" :: remaining -> collect (set_text "--target" target remaining)
           | "--timeout" :: remaining ->
               once "--timeout";
               let value, remaining = value "--timeout" remaining in
               (match int_of_string_opt value with
                | Some seconds when seconds > 0 && seconds <= 86400 ->
                    timeout_seconds := Some seconds
                | _ -> bad "--timeout requires a positive whole number at most 86400");
               collect remaining
           | "--zkir-version" :: remaining ->
               collect (set_text "--zkir-version" zkir_version remaining)
           | "--ledger-version" :: remaining ->
               collect (set_text "--ledger-version" ledger_version remaining)
           | "--ir-major" :: remaining ->
               once "--ir-major";
               let value, remaining = value "--ir-major" remaining in
               (match int_of_string_opt value with
                | Some major when major = 2 || major = 3 ->
                    ir_major := Some major
                | _ -> bad "--ir-major requires 2 or 3");
               collect remaining
           | "--json" :: remaining ->
               once "--json";
               json := true;
               collect remaining
           | "-o" :: remaining when command_name = "compile" ->
               collect (set_text "-o" output_dir remaining)
           | "-o" :: _ -> bad "-o is available only for compile"
           | "--" :: _ -> bad "Literal trailing arguments are unsupported"
           | value :: _ when String.starts_with ~prefix:"-" value ->
               bad "Unknown option"
           | value :: remaining ->
               (match !source_path with
                | None -> source_path := Some value; collect remaining
                | Some _ -> bad "Extra positional input")
         in
         collect rest;
         let target_ok = function
           | None | Some "MIDNIGHT-ZKIR-V1" | Some "MidnightZkirV1" -> true
           | Some _ -> false
         in
         if not (target_ok !target) then bad "Unsupported target";
         let source_path = match !source_path with
           | Some path when path <> "-" -> path
           | Some _ -> bad "Standard input is unsupported"
           | None -> bad "Missing source path" in
         let command = if command_name = "check" then Check else Compile in
         (match command, !output_dir with
          | Check, None -> ()
          | Check, Some _ -> bad "-o is available only for compile"
          | Compile, Some _ -> ()
          | Compile, None -> bad "compile requires -o BUNDLE");
         Parsed {
           command;
           source_path;
           output_dir = !output_dir;
           common = {
             Midnight_product_cli.profile_path = !profile_path;
             network = !network;
             state_directory = None;
             witness_config_path = None;
             timeout_seconds = !timeout_seconds;
             json = !json;
            zkir_version = !zkir_version; ledger_version = !ledger_version;
            ir_major = !ir_major;
           };
         }
       with
       | Invalid (message, json) -> Error { message; json }
       | Exit -> Help help)
  | _ -> Error { message = "Expected check or compile"; json = json_requested }

let read_source path =
  let channel = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr channel) (fun () ->
    really_input_string channel (in_channel_length channel))

let selected ~claims_source args =
  if Frontend_bundle.selected args then true else match args with
  | ("check" | "compile") :: rest ->
      let rec scan source = function
        | "--target" :: _ -> true
        | "--source" :: path :: rest -> scan (Some path) rest
        | ("-o" | "--out" | "--compact-out" | "--map" | "--fingerprint"
          | "--params" | "--mode" | "--profile" | "--network" | "--timeout"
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

let json_error ?diagnostics code message exit_code =
  `Assoc [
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

let report_product_error ~json error =
  if json then
    Yojson.Safe.to_channel stdout
      (json_error error.Midnight_product_bridge.code error.message error.exit_code)
  else
    Printf.eprintf "error: [%s] %s\n%!" error.code error.message;
  if json then output_char stdout '\n';
  flush stdout;
  error.exit_code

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
                match options.command with
                | Check ->
                    let report = Cabol_midnight.Product_service.source_check_json prepared in
                    if json then print_json report
                    else Printf.printf "Check passed (source).\n%!";
                    0
                | Compile ->
                    let selected = Midnight_product_config.load options.common in
                    (match selected with
                     | Error error -> report_product_error ~json error
                     | Ok selected ->
                         let toolchain =
                           Midnight_product_config.toolchain
                             ?zkir_version:options.common.zkir_version
                             ?ledger_version:options.common.ledger_version
                             ?ir_major:options.common.ir_major
                             selected
                         in
                         (match toolchain with
                          | Error error -> report_product_error ~json error
                          | Ok toolchain ->
                              let output_dir = Option.get options.output_dir in
                              match Cabol_midnight.Product_service.compile
                                ?timeout_seconds:options.common.timeout_seconds
                                prepared ~toolchain ~source_digest ~output_dir () with
                              | Error _ ->
                                  report_product_error ~json
                                    (Midnight_product_bridge.error "ENVIRONMENT")
                              | Ok result ->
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
                                  ] in
                                  if json then print_json report
                                  else Printf.printf "Compiled bundle %s.\n%!" output_dir;
                                  0))))
