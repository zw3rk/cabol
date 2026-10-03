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
let error_json (error:error) = `Assoc (
  ["format",`String "cabol-midnight-product-result";"version",`Int 1;
   "ok",`Bool false;"error",`Assoc ["code",`String error.code;
   "message",`String error.message;"exitCode",`Int error.exit_code]] @
  match error.operation_id with None -> [] | Some id -> ["operationId",`String id])
let report_error ~json error =
  if json then print_json (error_json error)
  else Printf.eprintf "error: [%s] %s\n%!" error.code error.message;
  error.exit_code
let lowered program =
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  List.iter (fun (diag:Cabol_midnight.Midnight_ir.diagnostic) ->
    if diag.severity = Cabol_midnight.Midnight_ir.Error then
      Printf.eprintf "%s:%d:%d: error: [%s] %s\n" diag.loc.filename
        diag.loc.line_start diag.loc.col_start diag.code diag.message) ir.diagnostics;
  if List.exists (fun (diag:Cabol_midnight.Midnight_ir.diagnostic) ->
    diag.severity = Cabol_midnight.Midnight_ir.Error) ir.diagnostics then fail "INPUT";
  let abi_text = Cabol_midnight.Backend.product_abi ir in
  let abi = Yojson.Safe.from_string abi_text in
  let exec = Cabol_midnight.Exec_ir_emit.to_yojson ir in
  let circuits = match Cabol_midnight.Direct_executor_template.validate ~abi ~exec with
    | Ok circuits -> circuits | Error _ -> fail "INPUT" in
  let provable = List.filter (fun (c:Cabol_midnight.Direct_executor_template.circuit) ->
    c.classification = "provable") circuits in
  if provable <> [] then begin
    (* Native eligibility is a source restriction. Check the same ready
       candidates used by compilation, without resolving tools or generating
       keys. Pure and witness-runtime circuits need no native candidate. *)
    let rows = Yojson.Safe.Util.(
      Cabol_midnight.Direct_zkir_emit.official_text_json ~ir_minor:0 ir
      |> member "circuits" |> to_list) in
    let ready = Cabol_midnight.Direct_zkir_emit.official_ir_source_candidate_file_rows rows
      |> List.map (fun (name, _, _) -> name) in
    let blocked = List.filter (fun (c:Cabol_midnight.Direct_executor_template.circuit) ->
      not (List.mem c.compact_name ready)) provable in
    List.iter (fun (c:Cabol_midnight.Direct_executor_template.circuit) ->
      let reasons = List.find_opt (fun row ->
        Yojson.Safe.Util.member "compactName" row = `String c.compact_name) rows
        |> Option.map (fun row -> Yojson.Safe.Util.(row
          |> member "officialIrSourceJsonCandidateBlockers" |> to_list |> List.map to_string))
        |> Option.value ~default:["native-candidate-unavailable"]
        |> List.map (fun reason ->
          let prefix = "official-irsource-" in
          if String.starts_with ~prefix reason then
            String.sub reason (String.length prefix) (String.length reason - String.length prefix)
          else reason) in
      let circuit = List.find_opt (fun (entry:Cabol_midnight.Midnight_ir.circuit) ->
        entry.compact_name = c.compact_name) ir.circuits in
      let location = match circuit with
        | Some entry -> Printf.sprintf "%s:%d:%d" entry.loc.filename
            entry.loc.line_start entry.loc.col_start
        | None -> "<source>" in
      Printf.eprintf "%s: error: [MIDNIGHT-SOURCE-UNSUPPORTED] Circuit %s cannot be lowered by direct-zkir: %s\n%!"
        location c.source_name (String.concat ", " reasons)) blocked;
    if blocked <> [] then fail "INPUT"
  end;
  ir, abi_text, circuits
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
            let _, _, circuits = lowered program in "MIDNIGHT-ZKIR-V1", circuits in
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
let with_compile_deadline seconds action =
  let handler = Sys.signal Sys.sigalrm (Sys.Signal_handle (fun _ -> fail "ENVIRONMENT")) in
  let previous = Unix.setitimer Unix.ITIMER_REAL {Unix.it_interval=0.;it_value=seconds} in
  Fun.protect ~finally:(fun () ->
    ignore (Unix.setitimer Unix.ITIMER_REAL previous);
    ignore (Sys.signal Sys.sigalrm handler)) action
let compile ~common ~input_file ~program ~output_dir ~serializer_pin_path ~summary_json =
  match guard (fun () ->
    let ir, abi_text, circuits = lowered program in
    let selected = unwrap (Midnight_product_config.load common) in
    let serializer_revision = serializer_revision serializer_pin_path in
    let toolchain = unwrap (Midnight_product_config.toolchain ?serializer_revision selected) in
    let source_digest = match Cabol_midnight.Direct_toolchain.file_sha256 input_file with
      | Ok digest -> digest | Error _ -> fail "INPUT" in
    let seconds = match common.Midnight_product_cli.timeout_seconds with
      | Some seconds -> seconds
      | None -> min 86400 (toolchain.profile.tool_seconds * max 1 (List.length circuits)) in
    let result = with_compile_deadline (float_of_int seconds) (fun () ->
      match Cabol_midnight.Direct_lifecycle.compile ~ir ~abi_text ~toolchain ~source_digest ~output_dir
          ~on_diagnostic:(fun text -> Printf.eprintf "%s\n%!" text) () with
      | Ok result -> result | Error _ -> fail "ENVIRONMENT") in
    if summary_json || common.Midnight_product_cli.json then
      print_json (bundle_report result.descriptor)
    else Printf.eprintf "[MIDNIGHT-COMPILE-READY] Compiled bundle %s\nProof verification: %s\n%!" output_dir result.proof_verified;
    0) with
  | Ok code -> code | Error error -> report_error ~json:(summary_json || common.json) error
