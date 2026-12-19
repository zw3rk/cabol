(* One public route: C syntax -> Cardano_ir -> CPS -> compile_from_cps. *)
open Cabol_backend

let language_id = "uplc-c"
let language_version = "0.8.0"
let default_config () =
  { (Backend_config.default ()) with language_id; language_version;
    compiler_version = "uplcc-0.8.0"; deterministic_seed = "uplc-c";
    emit_source_map = true }

let parse_source ~filename ?include_dirs source =
  Uplc_c_parse.parse ~filename ?include_dirs source

let lower_source ~filename ?include_dirs ?target ?check_lengths source =
  match parse_source ~filename ?include_dirs source with
  | Error d -> Error d
  | Ok ast ->
      let ast = match target with None -> ast | Some target -> { ast with target } in
      Uplc_c_lower.lower_program ~filename ?check_policy:check_lengths ast

let compile_source_with ?requested_optimization ?config ?cabol_checks
    ?(filename = "<input>") ?include_dirs ?target ?check_lengths source =
  match lower_source ~filename ?include_dirs ?target ?check_lengths source with
  | Error d -> { Compile.artifacts = None; diagnostics = [d] }
  | Ok program ->
      let config = Option.value config ~default:(default_config ()) in
      let level = Option.value requested_optimization ~default:config.optimization in
      let cabol_checks =
        Option.map (Cabol_common.Check_policy.with_d2_for_level level) cabol_checks
      in
      match Cardano_ir_lower.compile ?requested_optimization ?cabol_checks config program with
      | Ok outcome -> outcome
      | Error diagnostics -> { Compile.artifacts = None; diagnostics }

let compile_source = compile_source_with

let check_source ?(filename = "<input>") ?include_dirs ?target source =
  match lower_source ~filename ?include_dirs ?target source with
  | Error d -> [d]
  | Ok program ->
      match Cardano_ir.validate program with
      | Error ds -> ds
      | Ok () -> Option.to_list (Cardano_ir.unconditional_accept_warning program)

let io_error path message =
  Diagnostic.error ~code:"UPLC-IO" ~message ~language_id
    ~primary:{ filename = path; line_start = 1; line_end = 1; col_start = 0; col_end = 0 } ()

let read_file path =
  try Ok (In_channel.with_open_bin path In_channel.input_all)
  with Sys_error msg -> Error (io_error path msg)

let compile_file_with ?requested_optimization ?config ?cabol_checks
    ?include_dirs ?target ?check_lengths path =
  match read_file path with
  | Error d -> { Compile.artifacts = None; diagnostics = [d] }
  | Ok source -> compile_source_with ?requested_optimization ?config ?cabol_checks
      ~filename:path ?include_dirs ?target ?check_lengths source

let compile_file = compile_file_with
let check_file ?include_dirs ?target path =
  match read_file path with
  | Error d -> [d]
  | Ok source -> check_source ~filename:path ?include_dirs ?target source
