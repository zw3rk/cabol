(* Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0 *)
let directory path =
  try (Unix.stat path).Unix.st_kind = Unix.S_DIR
  with Unix.Unix_error _ -> false

let strip_midnight = function
  | "midnight" :: rest -> rest
  | args -> args

let selected args =
  let args = strip_midnight args in
  match args with
  | "check" :: rest when List.mem "--prove" rest -> true
  | _ ->
      match Midnight_product_cli.parse args with
      | Parsed (Check { path; _ }) -> directory path
      | _ -> false

let print_json value =
  Yojson.Safe.to_channel stdout value;
  output_char stdout '\n';
  flush stdout

exception Rejected of Midnight_product_bridge.error
let fail kind = raise (Rejected (Midnight_product_bridge.error kind))
let unwrap = function Ok value -> value | Error error -> raise (Rejected error)
let field key = function
  | `Assoc rows -> (match List.assoc_opt key rows with Some v -> v | None -> fail "PACKAGE")
  | _ -> fail "PACKAGE"

let checked path =
  match Cabol_midnight.Direct_package_check.check ~root:(Midnight_product_config.absolute path) with
  | Ok descriptor -> descriptor
  | Error _ -> fail "PACKAGE"

let offline_report descriptor =
  let circuits = field "circuits" descriptor in
  let deployment_ready = match circuits with
    | `List rows -> List.exists (fun row -> field "class" row = `String "provable") rows
    | _ -> fail "PACKAGE" in
  `Assoc ["format", `String "cabol-bundle-check"; "version", `Int 1;
    "kind", `String "bundle"; "packageDigest", field "packageDigest" descriptor;
    "compileSucceeded", `Bool true; "artifactReady", `Bool true;
    "deploymentReady", `Bool deployment_ready; "proofVerified", `String "not-requested";
    "chainOutcome", `String "not-requested"; "circuits", circuits]

let prove descriptor scenarios (common : Midnight_product_cli.common) =
  let selected = unwrap (Midnight_product_config.load common) in
  let runner = unwrap (Midnight_product_config.runner ()) in
  let seconds = match common.timeout_seconds with
    | Some seconds -> seconds
    | None ->
        (match field "transactionSeconds" (field "timeouts" selected.profile_json) with
         | `Int seconds when seconds > 0 && seconds <= 86400 -> seconds
         | _ -> fail "INPUT") in
  let request = `Assoc ([
    "format", `String "cabol-midnight-product-request"; "version", `Int 1;
    "operation", `String "prove"; "stateDirectory", `String selected.state_directory;
    "deadlineEpochMs", `Intlit (Int64.to_string (Int64.of_float
      ((Unix.gettimeofday () +. float_of_int seconds) *. 1000.)));
    "profilePath", `String selected.profile_path;
    "network", `String selected.tool_profile.network_id;
    "validatedBundle", descriptor;
    "scenariosFile", `String (Midnight_product_config.absolute scenarios)] @
    match common.witness_config_path with
    | None -> []
    | Some path -> ["witnessConfigPath", `String (Midnight_product_config.absolute path)]) in
  unwrap (Midnight_product_bridge.invoke ~runner ~timeout_seconds:(float_of_int seconds) ~request ())

let prove_descriptor ~descriptor ~scenarios common =
  try
    let response = prove descriptor scenarios common in
    Ok (response.Midnight_product_bridge.result, response.exit_code)
  with
  | Rejected error -> Error error
  | Sys_error _ | Unix.Unix_error _ | Yojson.Json_error _ ->
      Error (Midnight_product_bridge.error "ENVIRONMENT")

let run args =
  let args = strip_midnight args in
  if not (selected args) then None else
  let json = List.mem "--json" args in
  let result = try
    match Midnight_product_cli.parse args with
    | Help _ ->
        print_endline "frontend check BUNDLE [--prove SCENARIOS.json] [--profile PATH] [--state-dir PATH] [--witness-config PATH] [--timeout SECONDS] [--json]";
        Ok 0
    | Parsed (Check { path; scenarios_file; copy_dirs; common }) ->
        if copy_dirs <> [] then fail "INPUT";
        let descriptor = checked path in
        (match scenarios_file with
         | None ->
             if common.json then print_json (offline_report descriptor)
             else Printf.printf "Check passed (bundle).\n%!";
             Ok 0
         | Some scenarios ->
             let response = prove descriptor scenarios common in
             print_json response.result;
             Ok response.exit_code)
    | _ -> fail "INPUT"
  with
  | Rejected error -> Error error
  | Sys_error _ | Unix.Unix_error _ | Yojson.Json_error _ ->
      Error (Midnight_product_bridge.error "ENVIRONMENT") in
  Some (match result with
    | Ok status -> status
    | Error error ->
        if json then print_json (`Assoc ["format", `String "cabol-midnight-product-result";
          "version", `Int 1; "ok", `Bool false;
          "error", `Assoc ["code", `String error.code; "message", `String error.message;
            "exitCode", `Int error.exit_code]])
        else Printf.eprintf "error: [%s] %s\n%!" error.code error.message;
        error.exit_code)
