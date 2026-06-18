open Cabol_common.Ast

module Frontend_validator = Cabol_validation.Validator

type compile_result = {
  ir : Midnight_ir.t;
  compact_source : string;
  diagnostics : Midnight_ir.diagnostic list;
  artifact_manifest : string;
  output_dir : string;
}

type toolchain_report = {
  diagnostic : Midnight_ir.diagnostic option;
  manifest : Yojson.Safe.t;
}

let ensure_dir path =
  let rec loop path =
    if path = "" || path = Filename.dirname path then ()
    else if Sys.file_exists path then ()
    else (
      loop (Filename.dirname path);
      Unix.mkdir path 0o755)
  in
  loop path

let write_file path content =
  ensure_dir (Filename.dirname path);
  let oc = open_out path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr oc)
    (fun () -> output_string oc content)

let command_exists exe =
  Sys.command
    (Printf.sprintf "command -v %s >/dev/null 2>&1" (Filename.quote exe))
  = 0

let env_is_set name =
  match Sys.getenv_opt name with
  | Some "" | None -> false
  | Some _ -> true

let toolchain_manifest ?tool ?command ?exit_code ~status message =
  let opt_string name value =
    match value with None -> [] | Some value -> [ (name, `String value) ]
  in
  let opt_int name value =
    match value with None -> [] | Some value -> [ (name, `Int value) ]
  in
  `Assoc
    ([
       ("status", `String status);
       ("message", `String message);
     ]
    @ opt_string "tool" tool
    @ opt_string "command" command
    @ opt_int "exitCode" exit_code)

let toolchain_report ?tool ?command ?exit_code ?diagnostic ~status message =
  { diagnostic; manifest = toolchain_manifest ?tool ?command ?exit_code ~status message }

let run_toolchain ~compact_file ~output_dir =
  if env_is_set "CABOL_MIDNIGHT_SKIP_COMPACT" then
    let message =
      "Skipped Compact toolchain because CABOL_MIDNIGHT_SKIP_COMPACT is set."
    in
    toolchain_report ~status:"skipped-env" message
      ~diagnostic:
        (Midnight_ir.diagnostic Midnight_ir.Info dummy_loc
           "MIDNIGHT-TOOLCHAIN-SKIPPED" message)
  else if command_exists "compact" then
    let cmd =
      Printf.sprintf "compact compile %s %s"
        (Filename.quote compact_file) (Filename.quote output_dir)
    in
    let rc = Sys.command cmd in
    if rc = 0 then
      let message =
        "Generated Compact-managed contract, ZKIR, and key artifacts with compact compile."
      in
      toolchain_report ~status:"success" ~tool:"compact" ~command:cmd
        ~exit_code:rc message
        ~diagnostic:
          (Midnight_ir.diagnostic Midnight_ir.Info dummy_loc
             "MIDNIGHT-TOOLCHAIN-COMPACT" message)
    else
      let message = Printf.sprintf "compact compile failed with exit code %d." rc in
      toolchain_report ~status:"failed" ~tool:"compact" ~command:cmd
        ~exit_code:rc message
        ~diagnostic:
          (Midnight_ir.diagnostic Midnight_ir.Error dummy_loc
             "MIDNIGHT-TOOLCHAIN-FAILED" message)
  else if command_exists "compactc" then
    let cmd =
      Printf.sprintf "compactc %s %s"
        (Filename.quote compact_file) (Filename.quote output_dir)
    in
    let rc = Sys.command cmd in
    if rc = 0 then
      let message =
        "Generated Compact-managed contract, ZKIR, and key artifacts with compactc."
      in
      toolchain_report ~status:"success" ~tool:"compactc" ~command:cmd
        ~exit_code:rc message
        ~diagnostic:
          (Midnight_ir.diagnostic Midnight_ir.Info dummy_loc
             "MIDNIGHT-TOOLCHAIN-COMPACTC" message)
    else
      let message = Printf.sprintf "compactc failed with exit code %d." rc in
      toolchain_report ~status:"failed" ~tool:"compactc" ~command:cmd
        ~exit_code:rc message
        ~diagnostic:
          (Midnight_ir.diagnostic Midnight_ir.Error dummy_loc
             "MIDNIGHT-TOOLCHAIN-FAILED" message)
  else
    let message =
      "Compact toolchain not found on PATH; emitted Midnight IR and Compact source only."
    in
    toolchain_report ~status:"missing" message
      ~diagnostic:
        (Midnight_ir.diagnostic Midnight_ir.Warning dummy_loc
           "MIDNIGHT-TOOLCHAIN-MISSING" message)

let diagnostics_json diagnostics =
  `Assoc [ ("diagnostics", `List (List.map Midnight_ir.diagnostic_to_yojson diagnostics)) ]
  |> Midnight_ir.pp_json

let diagnostics_have_errors diagnostics =
  List.exists
    (fun d -> match d.Midnight_ir.severity with Midnight_ir.Error -> true | _ -> false)
    diagnostics

let skipped_for_ir_errors =
  Midnight_ir.diagnostic Midnight_ir.Info dummy_loc "MIDNIGHT-TOOLCHAIN-SKIPPED"
    "Skipped Compact toolchain because Midnight IR validation produced errors."

let skipped_for_ir_errors_report =
  toolchain_report ~status:"skipped-ir-errors"
    "Skipped Compact toolchain because Midnight IR validation produced errors."
    ~diagnostic:skipped_for_ir_errors

let not_requested_report =
  toolchain_report ~status:"not-requested"
    "Compact toolchain invocation was disabled by the caller."

let diagnostic_of_validation_error (err : Frontend_validator.validation_error) =
  let severity =
    match err.severity with
    | Frontend_validator.Error -> Midnight_ir.Error
    | Frontend_validator.Warning -> Midnight_ir.Warning
    | Frontend_validator.Info -> Midnight_ir.Info
  in
  Midnight_ir.diagnostic severity err.location err.code err.message

let frontend_validation_diagnostics program =
  match Frontend_validator.validate_program program with
  | Frontend_validator.Valid -> []
  | Frontend_validator.Invalid errors ->
      List.map diagnostic_of_validation_error errors

let count_diagnostics severity diagnostics =
  List.fold_left
    (fun count diagnostic ->
      if diagnostic.Midnight_ir.severity = severity then count + 1 else count)
    0 diagnostics

let artifact_manifest_json ~ir ~output_dir ~toolchain diagnostics =
  let artifact name = `String name in
  `Assoc
    [
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("contract", `String ir.Midnight_ir.contract_name);
      ("outputDir", `String output_dir);
      ( "artifacts",
        `Assoc
          [
            ("midnightIr", artifact "contract.midnight-ir.json");
            ("compact", artifact "contract.compact");
            ("diagnostics", artifact "diagnostics.json");
            ("manifest", artifact "contract.midnight-artifacts.json");
            ("compilerDirectory", artifact "compiler/");
            ("contractDirectory", artifact "contract/");
            ("keysDirectory", artifact "keys/");
            ("zkirDirectory", artifact "zkir/");
          ] );
      ( "diagnostics",
        `Assoc
          [
            ("errors", `Int (count_diagnostics Midnight_ir.Error diagnostics));
            ("warnings", `Int (count_diagnostics Midnight_ir.Warning diagnostics));
            ("infos", `Int (count_diagnostics Midnight_ir.Info diagnostics));
          ] );
      ("toolchain", toolchain.manifest);
    ]

let artifact_manifest ~ir ~output_dir ~toolchain diagnostics =
  artifact_manifest_json ~ir ~output_dir ~toolchain diagnostics
  |> Midnight_ir.pp_json

let compile_to_directory ?(invoke_toolchain = true) ~output_dir program =
  ensure_dir output_dir;
  let frontend_diagnostics = frontend_validation_diagnostics program in
  let lowered_ir = Midnight_ir.lower_program program in
  let ir =
    { lowered_ir with
      diagnostics = frontend_diagnostics @ lowered_ir.diagnostics }
  in
  let compact_source = Compact_gen.render ir in
  let ir_file = Filename.concat output_dir "contract.midnight-ir.json" in
  let compact_file = Filename.concat output_dir "contract.compact" in
  let diagnostics_file = Filename.concat output_dir "diagnostics.json" in
  let manifest_file =
    Filename.concat output_dir "contract.midnight-artifacts.json"
  in
  write_file ir_file (Midnight_ir.pp_json (Midnight_ir.to_yojson ir));
  write_file compact_file compact_source;
  let toolchain =
    if not invoke_toolchain then not_requested_report
    else if diagnostics_have_errors ir.diagnostics then skipped_for_ir_errors_report
    else run_toolchain ~compact_file ~output_dir
  in
  let diagnostics =
    ir.diagnostics
    @
    match toolchain.diagnostic with
    | None -> []
    | Some d -> [ d ]
  in
  let artifact_manifest =
    artifact_manifest ~ir ~output_dir ~toolchain diagnostics
  in
  write_file diagnostics_file (diagnostics_json diagnostics);
  write_file manifest_file artifact_manifest;
  { ir; compact_source; diagnostics; artifact_manifest; output_dir }

let has_errors result =
  diagnostics_have_errors result.diagnostics
