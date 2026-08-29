(** CardaLog CLI — typed Horn/Datalog → residual UPLC.

    The public CLI uses the native **bounded-auth** typed route by default
    ([Cardalog_tooling.prepare_bounded_auth] / [compile_bounded_auth]).
    Family canonical plans compile via [--flagship fc01|fc03|fc05]. The retired
    line [.clog] surface is not reachable from this binary. *)

open Cabol_cardalog
open Cabol_backend

let emit_machine_diagnostic diags =
  if Family_diagnostic_emit.emit_failure ~empty_stdout:true diags then ()
  else List.iter (fun d -> prerr_endline (Diagnostic.to_string d)) diags

let emit_structured_failure ~command failure ~family_diagnostic =
  if family_diagnostic then
    emit_machine_diagnostic
      (Cardalog_tooling.compile_failure_diagnostics failure)
  else
    prerr_endline
      (Printf.sprintf "cardalog %s: %s" command
         (Cardalog_tooling.format_compile_failure failure))

(** Version line quoted verbatim by [cardalog version] and freeze docs. The
    [language_version] is the same string embedded by every compiled
    residual (see [Relcore.cardalog_config]). *)
let version_string =
  Printf.sprintf "cardalog %s (language_id=%s)" Smoke.language_version
    Smoke.language_id

let usage () =
  prerr_endline
    "Usage:\n\
    \  cardalog check FILE\n\
    \  cardalog format FILE\n\
    \  cardalog plan FILE [--flagship fc01|fc03|fc05]\n\
    \  cardalog explain FILE\n\
    \  cardalog eval FILE [--tx-signer KEY ...]\n\
    \  cardalog cost FILE [--tx-signer KEY ...]\n\
    \  cardalog map FILE\n\
    \  cardalog compile FILE [--flagship fc01|fc03|fc05] [-o OUT.uplc] [--source-map]\n\
    \  cardalog version\n\
    \  cardalog help"

let default_uplc_path (src : string) : string =
  let base =
    if Filename.check_suffix src ".clog" then Filename.chop_suffix src ".clog"
    else if Filename.check_suffix src ".cardalog" then
      Filename.chop_suffix src ".cardalog"
    else src
  in
  base ^ ".uplc"

let write_text ~path text =
  let oc = open_out path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr oc)
    (fun () ->
      output_string oc text;
      if text = "" || text.[String.length text - 1] <> '\n' then
        output_char oc '\n')

let write_uplc ~path_opt text =
  match path_opt with
  | None ->
      print_string text;
      if text = "" || text.[String.length text - 1] <> '\n' then print_newline ()
  | Some path -> write_text ~path text

let print_cli_text text =
  print_string text;
  if text = "" || text.[String.length text - 1] <> '\n' then print_newline ()

let cmd_version () =
  print_endline version_string;
  0

let cmd_compile_flagship (path : string) (out_opt : string option)
    ~(source_map : bool) (flagship : Cardalog_tooling.flagship)
    ~family_diagnostic : int =
  match Cardalog_tooling.compile_flagship ~input_file:path flagship with
  | Error message ->
      if family_diagnostic then (
        (* Flagship path has no structured prepare failure; keep empty machine
           output rather than inventing a Surface re-parse. *)
        flush stdout;
        print_string "";
        1)
      else (
        prerr_endline (Printf.sprintf "cardalog compile: %s" message);
        1)
  | Ok artifact ->
      let uplc_path =
        match out_opt with
        | Some p -> Some p
        | None when source_map -> Some (default_uplc_path path)
        | None -> None
      in
      write_uplc ~path_opt:uplc_path artifact.uplc_text;
      Printf.printf "stamp=%s ok\n"
        (Cabol_backend.Backend_artifacts.cli_stamp_of_option
           artifact.residual_mode);
      if source_map then
        match uplc_path with
        | None ->
            prerr_endline
              "cardalog compile: --source-map requires a file output (-o or default .uplc path)";
            1
        | Some uplc ->
            write_text ~path:(uplc ^ ".map") artifact.source_map;
            0
      else 0

let cmd_compile_native (path : string) (out_opt : string option)
    ~(source_map : bool) ~family_diagnostic : int =
  match Cardalog_tooling.compile_bounded_auth_structured ~input_file:path with
  | Error failure ->
      emit_structured_failure ~command:"compile" failure ~family_diagnostic;
      1
  | Ok artifact ->
      let uplc_path =
        match out_opt with
        | Some p -> Some p
        | None when source_map -> Some (default_uplc_path path)
        | None -> None
      in
      write_uplc ~path_opt:uplc_path artifact.uplc_text;
      Printf.printf "stamp=%s ok\n"
        (Cabol_backend.Backend_artifacts.cli_stamp_of_option artifact.residual_mode);
      if source_map then
        match uplc_path with
        | None ->
            prerr_endline
              "cardalog compile: --source-map requires a file output (-o or default .uplc path)";
            1
        | Some uplc ->
            write_text ~path:(uplc ^ ".map") artifact.source_map;
            0
      else 0

type tooling_cli_options = {
  input_file : string;
  signers : string list;
}

let tooling_cli_error command message =
  Error (Printf.sprintf "cardalog %s: %s\n" command message)

let parse_tooling_cli_args ~command ~allow_signers args =
  let rec loop file signers = function
    | [] ->
        (match file with
         | None -> tooling_cli_error command "missing FILE"
         | Some input_file ->
             Ok { input_file; signers = List.rev signers })
    | "--native" :: _ ->
        tooling_cli_error command "retired option --native (bounded-auth is the default route)"
    | "--flagship" :: _ ->
        tooling_cli_error command "--flagship is only valid for compile and plan"
    | "--tx-signer" :: [] when allow_signers ->
        tooling_cli_error command "--tx-signer requires a value"
    | "--tx-signer" :: value :: rest when allow_signers ->
        if String.length value > 0 && value.[0] = '-' then
          tooling_cli_error command "--tx-signer requires a value"
        else loop file (value :: signers) rest
    | "--tx-signer" :: _ when not allow_signers ->
        tooling_cli_error command "--tx-signer is not allowed for this command"
    | token :: _ when String.length token > 0 && token.[0] = '-' ->
        tooling_cli_error command (Printf.sprintf "unknown option %S" token)
    | path :: rest ->
        if file <> None then tooling_cli_error command "multiple FILE arguments"
        else loop (Some path) signers rest
  in
  loop None [] args

let bounded_auth_status_code command = function
  | Cardalog_tooling.Bounded_auth_accept -> 0
  | Cardalog_tooling.Bounded_auth_reject -> if command = "cost" then 0 else 2
  | Cardalog_tooling.Bounded_auth_unsupported -> 3

let cmd_bounded_auth command ~allow_signers ~family_diagnostic args =
  match parse_tooling_cli_args ~command ~allow_signers args with
  | Error message ->
      prerr_string message;
      1
  | Ok { input_file = path; signers } ->
      (match Cardalog_tooling.prepare_bounded_auth_structured ~input_file:path with
       | Error failure ->
           emit_structured_failure ~command failure ~family_diagnostic;
           1
       | Ok prepared ->
           let rendered, status =
             match command with
             | "check" -> Cardalog_tooling.check_bounded_auth prepared, None
             | "format" -> Cardalog_tooling.format_bounded_auth prepared, None
             | "plan" -> Cardalog_tooling.plan_bounded_auth prepared, None
             | "explain" -> Cardalog_tooling.explain_bounded_auth prepared, None
             | "eval" ->
                 let text, status =
                   Cardalog_tooling.eval_bounded_auth_with_status prepared signers
                 in
                 text, Some status
             | "cost" ->
                 let text, status =
                   Cardalog_tooling.cost_bounded_auth_with_status prepared signers
                 in
                 text, Some status
             | "map" -> Cardalog_tooling.map_bounded_auth prepared, None
             | _ -> assert false
           in
           print_cli_text rendered;
           match status with
           | None -> 0
           | Some status -> bounded_auth_status_code command status)

let main () =
  match Array.to_list Sys.argv with
  | [] | [ _ ] ->
      usage ();
      1
  | _ :: "help" :: _ | _ :: "-h" :: _ | _ :: "--help" :: _ ->
      usage ();
      0
  | _ :: "version" :: _ | _ :: "--version" :: _ | _ :: "-v" :: _ ->
      cmd_version ()
  | _ :: "explain" :: rest ->
      cmd_bounded_auth "explain" ~allow_signers:false ~family_diagnostic:false rest
  | _ :: "check" :: "--family-diagnostic" :: path :: [] ->
      cmd_bounded_auth "check" ~allow_signers:false ~family_diagnostic:true [ path ]
  | _ :: "check" :: rest ->
      cmd_bounded_auth "check" ~allow_signers:false ~family_diagnostic:false rest
  | _ :: "format" :: rest ->
      cmd_bounded_auth "format" ~allow_signers:false ~family_diagnostic:false rest
  | _ :: "eval" :: rest ->
      cmd_bounded_auth "eval" ~allow_signers:true ~family_diagnostic:false rest
  | _ :: "cost" :: rest ->
      cmd_bounded_auth "cost" ~allow_signers:true ~family_diagnostic:false rest
  | _ :: "map" :: rest ->
      cmd_bounded_auth "map" ~allow_signers:false ~family_diagnostic:false rest
  | _ :: "compile" :: rest -> (
      let family_diagnostic = List.mem "--family-diagnostic" rest in
      let rest = List.filter (fun token -> token <> "--family-diagnostic") rest in
      match Cardalog_tooling.parse_compile_args rest with
      | Error msg ->
          prerr_endline (Printf.sprintf "cardalog compile: %s" msg);
          1
      | Ok
          {
            input_file = path;
            output_file = out_opt;
            source_map;
            flagship = None;
            native = None;
          } ->
          cmd_compile_native path out_opt ~source_map ~family_diagnostic
      | Ok
          {
            input_file = path;
            output_file = out_opt;
            source_map;
            flagship = Some flagship;
            native = None;
          } ->
          cmd_compile_flagship path out_opt ~source_map flagship
            ~family_diagnostic
      | Ok
          {
            input_file = path;
            output_file = out_opt;
            source_map;
            flagship = None;
            native = Some Cardalog_tooling.Bounded_auth;
          } ->
          cmd_compile_native path out_opt ~source_map ~family_diagnostic
      | Ok { flagship = Some _; native = Some _; _ } ->
          prerr_endline "cardalog compile: cannot combine --flagship with --native";
          1)
  | _ :: "plan" :: rest
    when List.exists (fun token -> token = "--flagship") rest ->
      Cabol_cardalog.Cardalog_tooling.run_plan rest
  | _ :: "plan" :: rest ->
      cmd_bounded_auth "plan" ~allow_signers:false ~family_diagnostic:false rest
  | _ :: other :: _ ->
      prerr_endline (Printf.sprintf "cardalog: unknown command %S" other);
      usage ();
      1

let () = exit (main ())
