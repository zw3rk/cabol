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

(** Effective uplcrane target for [ast] under [config]: an explicit
    uplcrane config target wins, then the in-source [#pragma target]
    (already overridden by [?target] when present). *)
let effective_uplcrane_target config ast =
  let eff =
    Ffi_program.effective_target
      ~cfg_target:config.Backend_config.target
      ~in_source:(Backend_config.target_of_string_opt ast.Uplc_c_ast.target)
  in
  if Backend_config.is_uplcrane_target eff then Some eff else None

(** In-source [#pragma target ...] spelling, scanned before parsing so the
    uplcrane-v2 route can be taken even when the v2-only C surface (while,
    goto, arrays, function pointers) would fail the Cardano V3 parser.
    Only the directive line itself is read; all semantics stay in the
    dedicated v2 frontend. *)
let in_source_target_of_source source =
  let found = ref None in
  List.iter
    (fun line ->
      let line = String.trim line in
      if String.starts_with ~prefix:"#pragma" line then begin
        let rest = String.trim (String.sub line 7 (String.length line - 7)) in
        if String.starts_with ~prefix:"target" rest then begin
          let body = String.trim (String.sub rest 6 (String.length rest - 6)) in
          let word =
            let i = ref 0 in
            while !i < String.length body
                  && not (List.mem body.[!i] [' '; '\t'; '\r']) do incr i done;
            String.sub body 0 !i
          in
          (match Backend_config.target_of_string_opt word with
           | Some _ -> found := Some word
           | None -> ())
        end
      end)
    (String.split_on_char '\n' source);
  !found

let is_uplcrane_v2_route config ?target source =
  let in_source =
    match target with
    | Some t -> Backend_config.target_of_string_opt t
    | None ->
        (match in_source_target_of_source source with
         | Some w -> Backend_config.target_of_string_opt w
         | None -> None)
  in
  let eff =
    Ffi_program.effective_target ~cfg_target:config.Backend_config.target ~in_source
  in
  eff = Backend_config.Uplcrane_v2

let compile_source_with ?requested_optimization ?config ?cabol_checks
    ?(filename = "<input>") ?include_dirs ?target ?check_lengths source =
  let config = Option.value config ~default:(default_config ()) in
  if is_uplcrane_v2_route config ?target source then
    Uplc_c_v2_backend.compile_source_with ~config ~filename ?include_dirs source
  else
  match parse_source ~filename ?include_dirs source with
  | Error d -> { Compile.artifacts = None; diagnostics = [d] }
  | Ok ast0 ->
      let ast = match target with None -> ast0 | Some target -> { ast0 with Uplc_c_ast.target } in
      (match effective_uplcrane_target config ast with
       | Some eff_target ->
           let config =
             { config with Backend_config.target = eff_target;
                           Backend_config.entry_mode = Backend_config.Main_zero;
                           optimization =
                             Option.value requested_optimization ~default:config.optimization }
           in
           Uplc_c_lower.compile_ffi_program ~filename ~target:eff_target ~config ast
       | None ->
           (let check_lengths =
              match check_lengths with
              | Some _ -> check_lengths
              | None ->
                  Option.map
                    (fun cp ->
                      if cp.Cabol_common.Check_policy.fault_guards
                      then Cabol_backend.Cardano_ir.Strict_lengths
                      else Cabol_backend.Cardano_ir.Lenient_lengths)
                    cabol_checks
            in
            match Uplc_c_lower.lower_program ~filename ?check_policy:check_lengths ast with
            | Error d -> { Compile.artifacts = None; diagnostics = [d] }
            | Ok program ->
                let level = Option.value requested_optimization ~default:config.optimization in
                let cabol_checks =
                  Option.map (Cabol_common.Check_policy.with_d2_for_level level) cabol_checks
                in
                match Cardano_ir_lower.compile ?requested_optimization ?cabol_checks config program with
                | Ok outcome -> outcome
                | Error diagnostics -> { Compile.artifacts = None; diagnostics }))

let compile_source = compile_source_with

let program_of_source ?(path = "<input>") ?target source =
  match lower_source ~filename:path ?target source with
  | Ok program -> Ok program
  | Error d -> Error [ d ]

let check_source ?(filename = "<input>") ?include_dirs ?target source =
  if is_uplcrane_v2_route (default_config ()) ?target source then
    (Uplc_c_v2_backend.compile_source_with ~filename ?include_dirs source).diagnostics
  else
  match parse_source ~filename ?include_dirs source with
  | Error d -> [d]
  | Ok ast0 ->
      let ast = match target with None -> ast0 | Some target -> { ast0 with Uplc_c_ast.target } in
      (match effective_uplcrane_target (default_config ()) ast with
       | Some eff_target ->
           let config =
             { (default_config ()) with Backend_config.target = eff_target;
                 Backend_config.entry_mode = Backend_config.Main_zero }
           in
           (Uplc_c_lower.compile_ffi_program ~filename ~target:eff_target ~config ast).diagnostics
       | None ->
           (match Uplc_c_lower.lower_program ~filename ast with
            | Error d -> [d]
            | Ok program ->
                (match Cardano_ir.validate program with
                 | Error ds -> ds
                 | Ok () -> Option.to_list (Cardano_ir.unconditional_accept_warning program))))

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
