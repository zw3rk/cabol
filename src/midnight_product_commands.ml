open Midnight_product_bridge
exception Rejected of error
let fail kind = raise (Rejected (error kind))
let unwrap = function Ok value -> value | Error error -> raise (Rejected error)
let fields = function `Assoc xs -> xs | _ -> fail "PACKAGE"
let field key value = match List.assoc_opt key (fields value) with Some value -> value | None -> fail "PACKAGE"
let string = function `String value -> value | _ -> fail "PACKAGE"
let guard action = try Ok (action ()) with
  | Rejected error -> Error error
  | Sys_error _ | Unix.Unix_error _ | Yojson.Json_error _ | Invalid_argument _ | Failure _ ->
      Error (error "ENVIRONMENT")
let print_json value = Printf.printf "%s\n%!" (Yojson.Safe.to_string value)
let print_checked_errors errors =
  List.iter (fun (diag : Cabol_midnight.Checked_input.diagnostic) ->
    Printf.eprintf "%s:%d:%d: error: [%s] %s\n%!" diag.span.filename
      diag.span.line_start diag.span.col_start diag.code diag.message) errors;
  fail "INPUT"
let print_privacy_errors errors =
  List.iter (fun (diag : Cabol_midnight.Privacy_input.diagnostic) ->
    Printf.eprintf "%s:%d:%d: error: [%s] %s\n%!" diag.span.filename
      diag.span.line_start diag.span.col_start diag.code diag.message) errors;
  fail "INPUT"
let print_map_errors errors =
  List.iter (fun (diag : Cabol_midnight.Map_input.diagnostic) ->
    Printf.eprintf "%s:%d:%d: error: [%s] %s\n%!" diag.span.filename
      diag.span.line_start diag.span.col_start diag.code diag.message) errors;
  fail "INPUT"
let print_map_privacy_errors errors =
  List.iter (fun (diag : Cabol_midnight.Map_privacy_input.diagnostic) ->
    Printf.eprintf "%s:%d:%d: error: [%s] %s\n%!" diag.span.filename
      diag.span.line_start diag.span.col_start diag.code diag.message) errors;
  fail "INPUT"
let prepared = function
  | Ok value -> value
  | Error errors -> print_checked_errors errors
let error_json (error:error) = `Assoc (
  ["format",`String "cabol-midnight-product-result";"version",`Int 1;
   "ok",`Bool false;"error",`Assoc ["code",`String error.code;
   "message",`String error.message;"exitCode",`Int error.exit_code]] @
  match error.operation_id with None -> [] | Some id -> ["operationId",`String id])
let report_error ~json error =
  if json then print_json (error_json error)
  else Printf.eprintf "error: [%s] %s\n%!" error.code error.message;
  error.exit_code
let lowered ?ir_major program =
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  List.iter (fun (diag:Cabol_midnight.Midnight_ir.diagnostic) ->
    if diag.severity = Cabol_midnight.Midnight_ir.Error then
      Printf.eprintf "%s:%d:%d: error: [%s] %s\n" diag.loc.filename
        diag.loc.line_start diag.loc.col_start diag.code diag.message) ir.diagnostics;
  if List.exists (fun (diag:Cabol_midnight.Midnight_ir.diagnostic) ->
    diag.severity = Cabol_midnight.Midnight_ir.Error) ir.diagnostics then fail "INPUT";
  match Cabol_midnight.Cabol_boolean_adapter.of_ir ir with
  | Cabol_midnight.Cabol_boolean_adapter.Checked checked ->
      prepared (Cabol_midnight.Product_service.prepare_checked ?ir_major checked)
  | Cabol_midnight.Cabol_boolean_adapter.Invalid errors -> print_checked_errors errors
  | Cabol_midnight.Cabol_boolean_adapter.Outside_subset ->
      (match Cabol_midnight.Cabol_map_adapter.of_ir
          ~target:Cabol_midnight.Map_input.Midnight_zkir_v1 ir with
       | Cabol_midnight.Cabol_map_adapter.Checked checked ->
           prepared (Cabol_midnight.Product_service.prepare_map ?ir_major checked)
       | Cabol_midnight.Cabol_map_adapter.Invalid errors -> print_map_errors errors
       | Cabol_midnight.Cabol_map_adapter.Outside_subset ->
      (match Cabol_midnight.Cabol_map_privacy_adapter.of_ir
          ~target:Cabol_midnight.Map_input.Midnight_zkir_v1 ir with
       | Cabol_midnight.Cabol_map_privacy_adapter.Checked checked ->
           prepared (Cabol_midnight.Product_service.prepare_map_privacy ?ir_major checked)
       | Cabol_midnight.Cabol_map_privacy_adapter.Invalid errors -> print_map_privacy_errors errors
       | Cabol_midnight.Cabol_map_privacy_adapter.Outside_subset ->
      (match Cabol_midnight.Cabol_privacy_adapter.of_ir ir with
       | Cabol_midnight.Cabol_privacy_adapter.Checked checked ->
           prepared (Cabol_midnight.Product_service.prepare_privacy ?ir_major checked)
       | Cabol_midnight.Cabol_privacy_adapter.Invalid errors -> print_privacy_errors errors
       | Cabol_midnight.Cabol_privacy_adapter.Outside_subset ->
           prepared (Cabol_midnight.Product_service.prepare_legacy ?ir_major ir))))
let check_source ~copy_dirs path =
  match Cabol_parser.Parse.parse_and_validate_file ~copy_dirs path with
  | Error err -> Cabol_parser.Parse.print_error err; Error (error "INPUT")
  | Ok program -> guard (fun () ->
      let issues = Cabol_validation.Type_checker.check_program program in
      List.iter (fun (issue:Cabol_validation.Type_checker.warning) ->
        Printf.eprintf "%s:%d:%d: error: [%s] %s\n" issue.w_loc.filename
          issue.w_loc.line_start issue.w_loc.col_start issue.w_code issue.w_message) issues;
      if issues <> [] then fail "INPUT";
      let target, circuits = match program.Cabol_common.Ast.environment.node.compiler_target with
        | Cabol_common.Ast.CardanoUplcV3 -> "CARDANO-UPLC-V3", []
        | Cabol_common.Ast.MidnightZkirV1 ->
            let prepared = lowered program in "MIDNIGHT-ZKIR-V1", Cabol_midnight.Product_service.circuits prepared in
      `Assoc ["format",`String "cabol-source-check";"version",`Int 1;
        "kind",`String "source";"target",`String target;"sourceChecked",`Bool true;
        "compileSucceeded",`Bool false;"artifactReady",`Bool false;
        "deploymentReady",`Bool false;"proofVerified",`String "not-requested";
        "chainOutcome",`String "not-requested";
        "circuits",`List (List.map Cabol_midnight.Direct_executor_template.circuit_json circuits)])

let checked root = match Cabol_midnight.Direct_package_check.check ~root with
  | Ok descriptor -> descriptor | Error _ -> fail "PACKAGE"
let deployment_ready descriptor =
  match field "circuits" descriptor with
  | `List circuits -> List.exists (fun circuit ->
      List.assoc_opt "class" (fields circuit) = Some (`String "provable")) circuits
  | _ -> fail "PACKAGE"
let bundle_report descriptor = `Assoc [
  "format",`String "cabol-bundle-check";"version",`Int 1;"kind",`String "bundle";
  "packageDigest",field "packageDigest" descriptor;"compileSucceeded",`Bool true;
  "artifactReady",`Bool true;"deploymentReady",`Bool (deployment_ready descriptor);
  "proofVerified",`String "not-requested";"chainOutcome",`String "not-requested";
  "circuits",field "circuits" descriptor]
let abi descriptor =
  let path = Filename.concat (string (field "root" descriptor)) "contract.midnight-abi.json" in
  match Midnight_product_json.read_file path with Ok abi -> abi | Error _ -> fail "PACKAGE"
let encode descriptor entrypoint arguments arguments_file =
  let supplied = match arguments_file with
    | None -> Midnight_product_values.Text arguments
    | Some path ->
        (match Midnight_product_json.read_file path with
         | Ok value -> Midnight_product_values.Json value | Error _ -> fail "INPUT") in
  match Midnight_product_values.encode_arguments ~abi:(abi descriptor) ~entrypoint supplied with
  | Ok pair -> pair | Error _ -> fail "INPUT"
let deadline selected common =
  let seconds = match common.Midnight_product_cli.timeout_seconds with
    | Some value -> value
    | None ->
        (match List.assoc_opt "transactionSeconds" (fields (field "timeouts" selected.Midnight_product_config.profile_json)) with
         | Some (`Int value) when value > 0 && value <= 86400 -> value | _ -> fail "INPUT") in
  seconds, `Intlit (Int64.to_string (Int64.of_float ((Unix.gettimeofday () +. float_of_int seconds) *. 1000.)))
let bridge selected common operation extra =
  let runner = unwrap (Midnight_product_config.runner ()) in
  let seconds, deadline = deadline selected common in
  let operation_id = if List.mem operation ["deploy";"call"] then begin
      let id = unwrap (new_operation_id ~runner ()) in
      Printf.eprintf "Operation: %s\n%!" id;
      Some id
    end else None in
  let optional key = function None -> [] | Some value -> [key,`String value] in
  let request = `Assoc (
    ["format",`String "cabol-midnight-product-request";"version",`Int 1;
     "operation",`String operation;"stateDirectory",`String selected.state_directory;
     "deadlineEpochMs",deadline;"profilePath",`String selected.profile_path;
     "network",`String selected.tool_profile.network_id] @ extra @
    optional "witnessConfigPath" (Option.map Midnight_product_config.absolute common.witness_config_path) @
    optional "operationId" operation_id) in
  unwrap (invoke ~runner ~timeout_seconds:(float_of_int seconds) ~request ())
let output common operation (response:response) =
  if common.Midnight_product_cli.json || operation <> "deploy" then print_json response.result
  else if response.exit_code = 0 then begin
    let address = string (field "contractAddress" response.result) in
    if String.length address < 32 || String.length address > 256 ||
      not (String.for_all (function '0'..'9'|'a'..'f'|'A'..'F' -> true | _ -> false) address)
    then fail "ENVIRONMENT";
    Printf.printf "%s\n%!" address
  end else if response.exit_code = 7 then
    Printf.eprintf "Transaction outcome unresolved. Use the operation ID to inspect or resume it.\n%!"
  else Printf.eprintf "Deployment failed. Use the operation ID to inspect the recorded outcome.\n%!";
  response.exit_code
let run command =
  let common = Midnight_product_cli.common command in
  match guard (fun () -> match command with
    | Midnight_product_cli.Check {path;scenarios_file=None;copy_dirs;_} ->
        let kind = try (Unix.stat path).Unix.st_kind with
          | Unix.Unix_error (Unix.ENOENT, _, _) -> fail "INPUT" in
        let report = if kind = Unix.S_REG then
            unwrap (check_source ~copy_dirs path)
          else bundle_report (checked path) in
        if common.json then print_json report
        else Printf.printf "Check passed (%s).\n%!" (string (field "kind" report)); 0
    | Midnight_product_cli.Check {path;scenarios_file=Some scenarios;_} ->
        let descriptor = checked path in
        let selected = unwrap (Midnight_product_config.load common) in
        let response = bridge selected common "prove" ["validatedBundle",descriptor;
          "scenariosFile",`String (Midnight_product_config.absolute scenarios)] in
        output common "prove" response
    | Midnight_product_cli.Deploy {bundle;_} ->
        let descriptor = checked bundle in
        let selected = unwrap (Midnight_product_config.load common) in
        if not (deployment_ready descriptor) then fail "PACKAGE";
        let response = bridge selected common "deploy" ["validatedBundle",descriptor] in
        output common "deploy" response
    | Midnight_product_cli.Contract {address;package;action;_} ->
        let selected = unwrap (Midnight_product_config.load common) in
        let descriptor = unwrap (Midnight_product_config.checked_bundle
          ~state_directory:selected.state_directory ~network:selected.tool_profile.network_id ~address ~package) in
        let operation, extra = match action with
          | Midnight_product_cli.Read -> "read", []
          | Midnight_product_cli.Describe -> "describe", []
          | Midnight_product_cli.Call {entrypoint;arguments;arguments_file} ->
              let entrypoint, arguments = encode descriptor entrypoint arguments arguments_file in
              let circuits = match field "circuits" descriptor with `List xs -> xs | _ -> fail "PACKAGE" in
              let circuit = List.find_opt (fun circuit ->
                field "compactName" circuit = `String entrypoint) circuits in
              (match circuit with Some circuit when field "class" circuit = `String "provable" -> () | _ -> fail "INPUT");
              "call", ["entrypoint",`String entrypoint;"arguments",`List arguments] in
        let response = bridge selected common operation (["validatedBundle",descriptor;"address",`String address] @ extra) in
        output common operation response
    | Midnight_product_cli.Transaction {operation_id;resume;_} ->
        let selected = unwrap (Midnight_product_config.load common) in
        let operation = if resume then "transaction-resume" else "transaction-status" in
        let response = bridge selected common operation ["operationId",`String operation_id] in
        output common operation response) with
  | Ok code -> code | Error error -> report_error ~json:common.json error

let serializer_revision = function
  | None -> None
  | Some path ->
      (* Frozen provenance readers remain supported as explicit input aliases.
         The product itself uses its versioned OCaml serializer. *)
      let pin = match Cabol_midnight.Direct_zkir_emit.official_serializer_pin_from_file path with
        | Ok pin -> pin | Error _ -> fail "ENVIRONMENT" in
      if Cabol_midnight.Direct_zkir_emit.official_serializer_pin_failures pin <> [] ||
         pin.source_repository_ref <> Some Cabol_midnight.Direct_toolchain.serializer_revision
      then fail "ENVIRONMENT";
      pin.source_repository_ref
let compile ~common ~zkir_version:(zkir_version : string option) ~ledger_version:(ledger_version : string option) ~ir_major:(ir_major : int option) ~input_file ~program ~output_dir ~serializer_pin_path ~summary_json =
  match guard (fun () ->
    (* Readiness on a v9 profile must not depend on ambient env: the
       profile's IR major selects the candidate shape up front. The probe
       load preserves error precedence: a bad source still fails INPUT
       before a missing profile fails ENVIRONMENT. *)
    let profile_major =
      match Midnight_product_config.load common with
      | Ok probed -> Some probed.tool_profile.ir_major
      | Error _ -> None
    in
    let prepared = lowered ?ir_major:profile_major program in
    let selected = unwrap (Midnight_product_config.load common) in
    let serializer_revision = serializer_revision serializer_pin_path in
    let zkir_version = match zkir_version with Some _ as v -> v | None -> common.Midnight_product_cli.zkir_version in
    let ledger_version = match ledger_version with Some _ as v -> v | None -> common.Midnight_product_cli.ledger_version in
    let ir_major = match ir_major with Some _ as v -> v | None -> common.Midnight_product_cli.ir_major in
    let toolchain = unwrap (Midnight_product_config.toolchain ?serializer_revision ?zkir_version ?ledger_version ?ir_major selected) in
    let source_digest = match Cabol_midnight.Direct_toolchain.file_sha256 input_file with
      | Ok digest -> digest | Error _ -> fail "INPUT" in
    let result = match Cabol_midnight.Product_service.compile
      ?timeout_seconds:common.Midnight_product_cli.timeout_seconds
      ~on_diagnostic:(fun text -> Printf.eprintf "%s\n%!" text)
      prepared ~toolchain ~source_digest ~output_dir () with
      | Ok result -> result | Error _ -> fail "ENVIRONMENT" in
    if summary_json || common.Midnight_product_cli.json then
      print_json (bundle_report result.descriptor)
    else Printf.eprintf "[MIDNIGHT-COMPILE-READY] Compiled bundle %s\nProof verification: %s\n%!" output_dir result.proof_verified;
    0) with
  | Ok code -> code | Error error -> report_error ~json:(summary_json || common.json) error

(* ---- Uniform [cabol midnight [FLAGS] FILE] route ---- *)

let midnight_cli_error ~json message =
  if json then report_error ~json:true (error "INPUT")
  else begin Printf.eprintf "error: %s\n%!" message; 2 end

let midnight_common_flags (common : Midnight_product_cli.common) =
  let opt flag = function None -> [] | Some v -> [flag; v] in
  opt "--profile" common.profile_path
  @ opt "--network" common.network
  @ opt "--state-dir" common.state_directory
  @ opt "--witness-config" common.witness_config_path
  @ (match common.timeout_seconds with
     | None -> []
     | Some s -> ["--timeout"; string_of_int s])
  @ opt "--zkir-version" common.zkir_version
  @ opt "--ledger-version" common.ledger_version
  @ (match common.ir_major with
     | None -> []
     | Some n -> ["--ir-major"; string_of_int n])
  @ (if common.json then ["--json"] else [])

let midnight_is_directory path =
  try (Unix.stat path).Unix.st_kind = Unix.S_DIR
  with Unix.Unix_error _ -> false

let rec midnight_mkdir_p path =
  if path = "" || path = "." || Sys.file_exists path then ()
  else begin
    midnight_mkdir_p (Filename.dirname path);
    try Unix.mkdir path 0o755 with Unix.Unix_error _ -> ()
  end

let midnight_default_bundle_dir source_path =
  let base =
    try Filename.chop_extension source_path
    with Invalid_argument _ -> source_path
  in
  base ^ ".midnight"

let midnight_artifact_text format prepared =
  let module P = Cabol_midnight.Product_service in
  match format with
  | Midnight_product_cli.Abi ->
      Some ("contract.midnight-abi.json", P.abi_text prepared)
  | Midnight_product_cli.Compact ->
      Some ("contract.compact", Cabol_midnight.Compact_gen.render (P.ir prepared))
  | Midnight_product_cli.Zkir ->
      Some
        ( "contract.midnight-exec.json",
          Cabol_midnight.Exec_ir_emit.render (P.ir prepared) )
  | Midnight_product_cli.Json | Midnight_product_cli.Bundle
  | Midnight_product_cli.All ->
      None

let midnight_emit_artifact ~json ~output_dir format prepared =
  match midnight_artifact_text format prepared with
  | None -> assert false
  | Some (name, text) -> begin
      match output_dir with
      | None ->
          print_string text;
          if not (String.ends_with ~suffix:"\n" text) then print_newline ();
          flush stdout;
          0
      | Some dir ->
          midnight_mkdir_p dir;
          let path = Filename.concat dir name in
          let channel = open_out_bin path in
          Fun.protect ~finally:(fun () -> close_out_noerr channel) (fun () ->
            output_string channel text);
          if json then
            print_json
              (Cabol_midnight.Product_service.source_check_json prepared)
          else Printf.printf "Wrote %s.\n%!" path;
          0
    end

let midnight_bundle_direct (direct : Midnight_product_cli.midnight_direct) =
  let common = direct.common in
  let json = common.json in
  match direct.format with
  | Some (Midnight_product_cli.Compact | Midnight_product_cli.Zkir) ->
      midnight_cli_error ~json
        "--format compact/zkir is unavailable for a bundle directory; use abi, json, bundle, or all"
  | Some Midnight_product_cli.Abi ->
      (match guard (fun () -> abi (checked direct.source_path)) with
       | Error error -> report_error ~json error
       | Ok abi_json ->
           let text = Yojson.Safe.to_string abi_json in
           (match direct.output_dir with
            | None ->
                print_string text;
                if not (String.ends_with ~suffix:"\n" text) then print_newline ();
                flush stdout;
                0
            | Some dir ->
                midnight_mkdir_p dir;
                let path = Filename.concat dir "contract.midnight-abi.json" in
                let channel = open_out_bin path in
                Fun.protect
                  ~finally:(fun () -> close_out_noerr channel)
                  (fun () -> output_string channel text);
                if not json then Printf.printf "Wrote %s.\n%!" path;
                0))
  | _ -> begin
      match direct.prove with
      | Midnight_product_cli.Prove_bare ->
          midnight_cli_error ~json
            "--prove requires a scenarios file (SCENARIOS.json)"
      | Midnight_product_cli.Prove_file scenarios ->
          let argv =
            ["check"; direct.source_path; "--prove"; scenarios]
            @ midnight_common_flags common
          in
          (match Midnight_product_cli.parse argv with
           | Midnight_product_cli.Parsed command -> run command
           | _ -> midnight_cli_error ~json "Invalid prove arguments")
      | Midnight_product_cli.No_prove ->
          (match guard (fun () -> bundle_report (checked direct.source_path)) with
           | Error error -> report_error ~json error
           | Ok report ->
               if json then print_json report
               else Printf.printf "Check passed (bundle).\n%!";
               0)
    end

let midnight_source_direct (direct : Midnight_product_cli.midnight_direct)
    program =
  let common = direct.common in
  let json = common.json in
  let sel =
    match
      Cabol_midnight.Official_external_contract.version_selection_of_env
        ?zkir_version:common.zkir_version
        ?ledger_version:common.ledger_version ?ir_major:common.ir_major ()
    with
    | Error _ -> None
    | Ok sel -> Some sel
  in
  match sel with
  | None -> report_error ~json (error "ENVIRONMENT")
  | Some sel ->
      let outcome =
        guard (fun () ->
            let prepared = lowered ~ir_major:sel.sel_ir_major program in
            let check_output () =
              if json then
                print_json (Cabol_midnight.Product_service.source_check_json prepared)
              else Printf.printf "Check passed (source).\n%!";
              0
            in
            let compile_to output_dir =
              compile ~common ~zkir_version:common.zkir_version
                ~ledger_version:common.ledger_version
                ~ir_major:common.ir_major ~input_file:direct.source_path
                ~program ~output_dir ~serializer_pin_path:None
                ~summary_json:false
            in
            match direct.mode with
            | Midnight_product_cli.MCheck ->
                (match direct.prove with
                 | Midnight_product_cli.No_prove -> check_output ()
                 | _ -> fail "INPUT")
            | Midnight_product_cli.MCompile ->
                compile_to (Option.get direct.output_dir)
            | Midnight_product_cli.MDirect ->
                (match direct.prove with
                 | Midnight_product_cli.Prove_bare -> fail "INPUT"
                 | Midnight_product_cli.Prove_file scenarios ->
                     let output_dir =
                       match direct.output_dir with
                       | Some d -> d
                       | None -> midnight_default_bundle_dir direct.source_path
                     in
                     let code = compile_to output_dir in
                     if code <> 0 then code
                     else begin
                       let argv =
                         ["check"; output_dir; "--prove"; scenarios]
                         @ midnight_common_flags common
                       in
                       match Midnight_product_cli.parse argv with
                       | Midnight_product_cli.Parsed command -> run command
                       | _ -> fail "INPUT"
                     end
                 | Midnight_product_cli.No_prove ->
                     (match direct.format with
                      | None | Some Midnight_product_cli.Json -> check_output ()
                      | Some ((Midnight_product_cli.Abi
                                 | Midnight_product_cli.Compact
                                 | Midnight_product_cli.Zkir) as format) ->
                          midnight_emit_artifact ~json
                            ~output_dir:direct.output_dir format prepared
                      | Some (Midnight_product_cli.Bundle
                              | Midnight_product_cli.All) ->
                          let output_dir =
                            match direct.output_dir with
                            | Some d -> d
                            | None ->
                                midnight_default_bundle_dir direct.source_path
                          in
                          compile_to output_dir)))
      in
      (match outcome with
       | Ok code -> code
       | Error error -> report_error ~json error)

let midnight_direct args =
  match Midnight_product_cli.parse_midnight_direct args with
  | Midnight_product_cli.MHelp text ->
      print_string text;
      flush stdout;
      0
  | Midnight_product_cli.MError error ->
      midnight_cli_error ~json:error.json error.message
  | Midnight_product_cli.MParsed direct ->
      let json = direct.common.json in
      if midnight_is_directory direct.source_path then
        midnight_bundle_direct direct
      else begin
        match
          Cabol_parser.Parse.parse_and_validate_file ~copy_dirs:[]
            direct.source_path
        with
        | Error err ->
            Cabol_parser.Parse.print_error err;
            report_error ~json (error "INPUT")
        | Ok program ->
            let issues = Cabol_validation.Type_checker.check_program program in
            if issues <> [] then begin
              List.iter
                (fun (issue : Cabol_validation.Type_checker.warning) ->
                  Printf.eprintf "%s:%d:%d: error: [%s] %s\n%!"
                    issue.w_loc.filename issue.w_loc.line_start
                    issue.w_loc.col_start issue.w_code issue.w_message)
                issues;
              report_error ~json (error "INPUT")
            end
            else
              (match program.Cabol_common.Ast.environment.node.compiler_target with
               | Cabol_common.Ast.MidnightZkirV1 ->
                   (match direct.mode, direct.prove with
                    | Midnight_product_cli.MDirect,
                      Midnight_product_cli.Prove_bare ->
                        midnight_cli_error ~json
                          "--prove requires a scenarios file (SCENARIOS.json)"
                    | Midnight_product_cli.MCheck, Midnight_product_cli.Prove_file _
                    | Midnight_product_cli.MCheck, Midnight_product_cli.Prove_bare ->
                        midnight_cli_error ~json
                          "--prove requires a bundle directory; use midnight directly for a source file"
                    | _ -> midnight_source_direct direct program)
               | Cabol_common.Ast.CardanoUplcV3 ->
                   midnight_cli_error ~json
                     "midnight requires COMPILER-TARGET. MIDNIGHT-ZKIR-V1 in the CABOL source")
      end
