open Cabol_common.Ast

module Frontend_validator = Cabol_validation.Validator

type compile_result = {
  ir : Midnight_ir.t;
  compact_source : string;
  diagnostics : Midnight_ir.diagnostic list;
  output_dir : string;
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

let run_toolchain ~compact_file ~output_dir =
  if env_is_set "CABOL_MIDNIGHT_SKIP_COMPACT" then
    Some
      (Midnight_ir.diagnostic Midnight_ir.Info dummy_loc
         "MIDNIGHT-TOOLCHAIN-SKIPPED"
         "Skipped Compact toolchain because CABOL_MIDNIGHT_SKIP_COMPACT is set.")
  else if command_exists "compact" then
    let cmd =
      Printf.sprintf "compact compile %s %s"
        (Filename.quote compact_file) (Filename.quote output_dir)
    in
    let rc = Sys.command cmd in
    if rc = 0 then
      Some
        (Midnight_ir.diagnostic Midnight_ir.Info dummy_loc
           "MIDNIGHT-TOOLCHAIN-COMPACT"
           "Generated Compact-managed contract, ZKIR, and key artifacts with compact compile.")
    else
      Some
        (Midnight_ir.diagnostic Midnight_ir.Error dummy_loc
           "MIDNIGHT-TOOLCHAIN-FAILED"
           (Printf.sprintf "compact compile failed with exit code %d." rc))
  else if command_exists "compactc" then
    let cmd =
      Printf.sprintf "compactc %s %s"
        (Filename.quote compact_file) (Filename.quote output_dir)
    in
    let rc = Sys.command cmd in
    if rc = 0 then
      Some
        (Midnight_ir.diagnostic Midnight_ir.Info dummy_loc
           "MIDNIGHT-TOOLCHAIN-COMPACTC"
           "Generated Compact-managed contract, ZKIR, and key artifacts with compactc.")
    else
      Some
        (Midnight_ir.diagnostic Midnight_ir.Error dummy_loc
           "MIDNIGHT-TOOLCHAIN-FAILED"
           (Printf.sprintf "compactc failed with exit code %d." rc))
  else
    Some
      (Midnight_ir.diagnostic Midnight_ir.Warning dummy_loc
         "MIDNIGHT-TOOLCHAIN-MISSING"
         "Compact toolchain not found on PATH; emitted Midnight IR and Compact source only.")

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
  write_file ir_file (Midnight_ir.pp_json (Midnight_ir.to_yojson ir));
  write_file compact_file compact_source;
  let toolchain_diag =
    if not invoke_toolchain then None
    else if diagnostics_have_errors ir.diagnostics then Some skipped_for_ir_errors
    else run_toolchain ~compact_file ~output_dir
  in
  let diagnostics =
    ir.diagnostics
    @
    match toolchain_diag with
    | None -> []
    | Some d -> [ d ]
  in
  write_file diagnostics_file (diagnostics_json diagnostics);
  { ir; compact_source; diagnostics; output_dir }

let has_errors result =
  diagnostics_have_errors result.diagnostics
