(** CardaLog CLI — typed Horn/Datalog → residual UPLC.

    The public CLI uses the native **bounded-auth** typed route by default
    ([Cardalog_tooling.prepare_bounded_auth] / [compile_bounded_auth]).
    Family canonical plans compile via [--flagship fc01|fc03|fc05]. The retired
    line [.clog] surface is not reachable from this binary. *)

open Cabol_cardalog

let emit_structured_failure ~command failure ~family_diagnostic =
  if family_diagnostic then (
    flush stdout;
    print_string "";
    (* [family_diagnostic_json] already ends with [\n] via encode_stderr. *)
    prerr_string (Cardalog_tooling.family_diagnostic_json failure))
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
    \  cardalog compile --family-diagnostic --source FILE.clog --out PRETTY --compact-out COMPACT --map MAP --fingerprint FINGERPRINT --blueprint BLUEPRINT\n\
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

let newline_terminated text =
  if text = "" || text.[String.length text - 1] <> '\n' then text ^ "\n"
  else text

type pending_output = { path : string; contents : bytes }

type staged_output = {
  destination : string;
  stage : string;
  backup : string option;
}

let remove_noerr path = try Sys.remove path with _ -> ()

let exception_message = function
  | Sys_error message -> message
  | Unix.Unix_error (error, function_name, path) ->
      Printf.sprintf "%s(%s): %s" function_name path
        (Unix.error_message error)
  | exn -> Printexc.to_string exn

let destination_state path =
  let directory = Filename.dirname path in
  let writable_parent () =
    try
      Unix.access directory [ Unix.W_OK ];
      Ok ()
    with Unix.Unix_error (error, function_name, accessed_path) ->
      Error
        (Printf.sprintf "%s(%s): %s" function_name accessed_path
           (Unix.error_message error))
  in
  try
    match (Unix.lstat path).Unix.st_kind with
    | Unix.S_REG -> Result.map (fun () -> true) (writable_parent ())
    | _ -> Error (Printf.sprintf "destination is not a regular file: %s" path)
  with
  | Unix.Unix_error (Unix.ENOENT, _, _) ->
      Result.map (fun () -> false) (writable_parent ())
  | Unix.Unix_error (error, function_name, accessed_path) ->
      Error
        (Printf.sprintf "%s(%s): %s" function_name accessed_path
           (Unix.error_message error))

let write_bytes path contents =
  let output = open_out_bin path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr output)
    (fun () ->
      output_bytes output contents;
      flush output)

let copy_file source destination =
  let input_channel = open_in_bin source in
  Fun.protect
    ~finally:(fun () -> close_in_noerr input_channel)
    (fun () ->
      let output_channel = open_out_bin destination in
      Fun.protect
        ~finally:(fun () -> close_out_noerr output_channel)
        (fun () ->
          let buffer = Bytes.create 65536 in
          let rec loop () =
            let count = input input_channel buffer 0 (Bytes.length buffer) in
            if count > 0 then (
              output output_channel buffer 0 count;
              loop ())
          in
          loop ();
          flush output_channel))

let temporary_path path kind =
  Filename.temp_file ~temp_dir:(Filename.dirname path)
    (Filename.basename path ^ ".cardalog-" ^ kind ^ "-") ".tmp"

(** Stage every output before replacing any destination. If a later rename
    fails, restore every pre-existing destination from its same-directory
    backup and remove each newly-created destination. *)
let publish_outputs_atomically (files : pending_output list) =
  let rec preflight acc = function
    | [] -> Ok (List.rev acc)
    | file :: rest -> (
        match destination_state file.path with
        | Error _ as error -> error
        | Ok existed -> preflight ((file, existed) :: acc) rest)
  in
  match preflight [] files with
  | Error _ as error -> error
  | Ok states ->
      let temporary_paths = ref [] in
      let staged = ref [] in
      let cleanup ~keep =
        List.iter
          (fun path -> if not (List.mem path keep) then remove_noerr path)
          !temporary_paths
      in
      (try
         List.iter
           (fun (file, existed) ->
             let stage = temporary_path file.path "stage" in
             temporary_paths := stage :: !temporary_paths;
             write_bytes stage file.contents;
             let backup =
               if existed then (
                 let backup = temporary_path file.path "backup" in
                 temporary_paths := backup :: !temporary_paths;
                 copy_file file.path backup;
                 Some backup)
               else None
             in
             staged := { destination = file.path; stage; backup } :: !staged)
           states;
         let ordered = List.rev !staged in
         let installed = ref [] in
         (try
            List.iter
              (fun file ->
                Unix.rename file.stage file.destination;
                installed := file.destination :: !installed)
              ordered;
            cleanup ~keep:[];
            Ok ()
          with install_error ->
            List.iter remove_noerr !installed;
            let restore_failures = ref [] in
            let retained_backups = ref [] in
            List.iter
              (fun file ->
                match file.backup with
                | None -> ()
                | Some backup ->
                    (try Unix.rename backup file.destination
                     with restore_error ->
                       retained_backups := backup :: !retained_backups;
                       restore_failures :=
                         (file.destination, backup, exception_message restore_error)
                         :: !restore_failures))
              ordered;
            cleanup ~keep:!retained_backups;
            let install_message = exception_message install_error in
            (match List.rev !restore_failures with
             | [] -> Error install_message
             | failures ->
                 let details =
                   List.map
                     (fun (destination, backup, message) ->
                       Printf.sprintf
                         "restore of %s from retained backup %s failed: %s"
                         destination backup message)
                     failures
                 in
                 Error
                   (Printf.sprintf "%s; rollback incomplete: %s" install_message
                      (String.concat "; " details))))
       with stage_error ->
         cleanup ~keep:[];
         Error (exception_message stage_error))

let publish_compile_artifact ~uplc_path ~source_map artifact =
  let files =
    { path = uplc_path;
      contents = Bytes.of_string (newline_terminated artifact.Cardalog_tooling.uplc_text) }
    ::
    if source_map then
      [
        { path = uplc_path ^ ".map";
          contents =
            Bytes.of_string
              (newline_terminated artifact.Cardalog_tooling.source_map) };
      ]
    else []
  in
  publish_outputs_atomically files

type public_compile_profile = {
  source : string;
  pretty : string;
  compact : string;
  source_map : string;
  fingerprint : string;
  blueprint : string;
}

let read_file path =
  try
    Ok
      (In_channel.with_open_bin path (fun channel ->
           In_channel.input_all channel))
  with Sys_error message -> Error message

let source_names source_map =
  try
    match Yojson.Safe.from_string source_map with
    | `Assoc fields -> (
        match List.assoc_opt "sources" fields with
        | Some (`List values) ->
            let names =
              List.filter_map
                (function `String name -> Some name | _ -> None)
                values
            in
            if List.length names = List.length values && names <> [] then Ok names
            else Error "source map needs a nonempty string sources array"
        | _ -> Error "source map needs a sources array")
    | _ -> Error "source map root is not an object"
  with Yojson.Json_error message -> Error ("invalid source-map JSON: " ^ message)

let public_source_map ~actual_source source_map =
  match source_names source_map with
  | Error _ as error -> error
  | Ok [ source ] when String.equal source actual_source -> Ok source_map
  | Ok [ source ] ->
      Cardalog_tooling.For_test.rewrite_source_map_provenance
        ~canonical_sources:[ source ] ~actual_source source_map
  | Ok _ ->
      Error
        "the single-source public compile profile received a multi-source map"

let pluc_flat_encode uplc_text =
  let module Pluc = Cabol_backend.Pluc_process in
  Pluc.with_temp_files ~prefix:"cardalog_blueprint_" (fun input _output ->
      match Pluc.try_write_text input uplc_text with
      | Error _ as error -> error
      | Ok () -> (
          match
            Pluc.run_contained ~program:"pluc"
              ~argv:[| "pluc"; "--echo"; "--output-format"; "flat"; input |]
              ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
              ~stdin:Pluc.Dev_null_stdin ~wall_seconds:20.0
              ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
              ~output_bytes:Pluc.max_output_bytes
          with
          | Error failure -> Error (Pluc.contained_failure_message failure)
          | Ok result -> (
              match result.Pluc.status with
              | Pluc.Exited 0 when Bytes.length result.stdout > 0 ->
                  Ok result.stdout
              | Pluc.Exited 0 -> Error "pluc flat encode produced empty output"
              | Pluc.Exited code ->
                  Error (Printf.sprintf "pluc flat encode exited %d" code)
              | Pluc.Signaled signal ->
                  Error
                    (Printf.sprintf "pluc flat encode was killed by signal %d"
                       signal))))

let public_blueprint ~title ~source_map ~artifact compiled_code =
  Yojson.Safe.to_string
    (`Assoc
      [
        ( "preamble",
          `Assoc
            [
              ("title", `String title);
              ( "description",
                `String
                  "CardaLog CIP-57 blueprint (double-CBOR via pluc flat encode)" );
              ("version", `String Smoke.language_version);
              ("plutusVersion", `String "v3");
              ("license", `String "Apache-2.0");
              ("language", `String Smoke.language_id);
            ] );
        ( "validators",
          `List
            [
              `Assoc
                [
                  ("title", `String title);
                  ("compiledCode", `String compiled_code);
                  ("sourceMapPresent", `Bool (String.trim source_map <> ""));
                  ( "uplcTextChars",
                    `Int
                      (String.length artifact.Cardalog_tooling.uplc_text) );
                ];
            ] );
        ("definitions", `Assoc []);
        ("cardalogStub", `Bool false);
        ( "buildFingerprint",
          `String artifact.Cardalog_tooling.build_fingerprint );
      ])

let syntax_span_of_diagnostic (diagnostic : Cabol_backend.Diagnostic.t)
    (loc : Cabol_backend.Diagnostic.loc) : Syntax.span =
  let column value =
    if String.equal diagnostic.code "CLOG-RESIDUAL-SC" then max 1 value
    else max 1 (value + 1)
  in
  {
    Syntax.start_pos =
      {
        filename = loc.filename;
        line = loc.line_start;
        column = column loc.col_start;
      };
    end_pos =
      {
        filename = loc.filename;
        line = loc.line_end;
        column = column loc.col_end;
      };
  }

let emit_public_compile_diagnostic ~source diagnostics =
  match
    List.find_opt
      (fun (diagnostic : Cabol_backend.Diagnostic.t) ->
        diagnostic.severity = Cabol_backend.Diagnostic.Error)
      diagnostics
  with
  | None ->
      prerr_endline
        "cardalog compile: public compile produced no artifact without an Error diagnostic"
  | Some diagnostic ->
      let span =
        match diagnostic.primary with
        | Some primary -> syntax_span_of_diagnostic diagnostic primary
        | None ->
            {
              Syntax.start_pos = { filename = source; line = 1; column = 1 };
              end_pos = { filename = source; line = 1; column = 1 };
            }
      in
      let failure : Cardalog_tooling.compile_failure =
        {
          phase = Cardalog_tooling.Phase_surface;
          code = diagnostic.code;
          span;
          message = diagnostic.message;
        }
      in
      emit_structured_failure ~command:"compile" failure ~family_diagnostic:true

let compile_public_fc00 ~source_path ~source ~output_file ~line =
  let module Fragment = Cabol_backend.Residual_sc_fragment in
  let bind result next =
    match result with
    | Ok value -> next value
    | Error error -> Error (Fragment.error_message error)
  in
  match Fragment.scope "cardalog-public-fc00" with
  | Error error -> Error (Fragment.error_message error)
  | Ok scope ->
      let located stable_name : Fragment.site =
        {
          stable_name;
          loc =
            {
              Cabol_common.Ast.filename = source_path;
              line_start = line;
              line_end = line;
              col_start = 0;
              col_end = 0;
            };
        }
      in
      let success_site = located "cardalog-fc00-always-accept" in
      let purpose_site = located "cardalog-fc00-spending" in
      bind (Fragment.unit_success ~scope ~site:success_site) (fun success ->
          bind
            (Fragment.declare_purpose ~purpose:Fragment.Guard_spending ~scope
               ~context_var:"ctx" ~site:purpose_site
               ~reject:"S-02: script purpose is not Spending" ~success)
            (fun fragment ->
              bind
                (Fragment.to_source_map_locs ~output_file fragment)
                (fun source_map_locs ->
                  let program =
                    Cabol_backend.Cps_builder.program
                      ~name:"CardaLog-public-FC00" ~params:[ "ctx" ]
                      ~body:(Fragment.term fragment) ()
                  in
                  let config =
                    let base = Cabol_backend.Backend_config.default () in
                    {
                      base with
                      language_id = Smoke.language_id;
                      language_version = Smoke.language_version;
                      compiler_version = "cardalog-public-fc00";
                      deterministic_seed = "cardalog-public-fc00-v1";
                      optimization = Cabol_common.Optimization_level.O3;
                      pretty = true;
                      emit_source_map = true;
                      residual_mode =
                        Some Cabol_backend.Backend_artifacts.Residual;
                    }
                  in
                  let input : Cabol_backend.Backend_input.t =
                    {
                      program;
                      source_files =
                        [ { path = source_path; content = Some source } ];
                      field_strategy = Cabol_backend.Backend_input.No_fields;
                      language_id = Smoke.language_id;
                      language_version = Smoke.language_version;
                      purpose = Some Cabol_kernel.Script_context.Spending;
                      source_map_locs = Some source_map_locs;
                    }
                  in
                  Ok (Cabol_backend.Compile.compile_from_cps config input))))

let compile_public_source ~source_path ~source ~output_file =
  match Surface.parse source with
  | Ok
      [
        Surface.Cardano
          { predicate = Surface.Clog_always_accept; line };
      ] ->
      compile_public_fc00 ~source_path ~source ~output_file ~line
  | _ ->
      (try Ok (Surface.compile ~name:source_path source)
       with Invalid_argument message -> Error message)

let cmd_compile_public_profile (profile : public_compile_profile) =
  match read_file profile.source with
  | Error message ->
      prerr_endline
        (Printf.sprintf "cardalog compile: cannot read %S: %s" profile.source
           message);
      2
  | Ok source -> (
      match
        compile_public_source ~source_path:profile.source ~source
          ~output_file:profile.pretty
      with
      | Error message ->
          prerr_endline ("cardalog compile: " ^ message);
          2
      | Ok outcome ->
          if Cabol_backend.Diagnostic.has_error outcome.diagnostics then (
            emit_public_compile_diagnostic ~source:profile.source
              outcome.diagnostics;
            2)
          else
            match outcome.artifacts with
            | None ->
                emit_public_compile_diagnostic ~source:profile.source
                  outcome.diagnostics;
                2
            | Some artifacts -> (
                match artifacts.uplc_compact_text, artifacts.source_map_v3 with
                | None, _ ->
                    prerr_endline
                      "cardalog compile: public compile produced no compact UPLC";
                    2
                | _, None ->
                    prerr_endline
                      "cardalog compile: public compile produced no source map";
                    2
                | Some compact, Some retained_source_map -> (
                    match
                      public_source_map ~actual_source:profile.source
                        retained_source_map
                    with
                    | Error message ->
                        prerr_endline ("cardalog compile: " ^ message);
                        2
                    | Ok source_map -> (
                        match pluc_flat_encode artifacts.uplc_text with
                        | Error message ->
                            prerr_endline
                              ("cardalog compile: cannot build real blueprint: "
                             ^ message);
                            2
                        | Ok flat ->
                            let artifact : Cardalog_tooling.compile_artifact =
                              {
                                uplc_text = artifacts.uplc_text;
                                compact_uplc = compact;
                                source_map;
                                build_fingerprint = artifacts.build_fingerprint;
                                residual_mode = artifacts.residual_mode;
                              }
                            in
                            let blueprint =
                              public_blueprint
                                ~title:(Filename.basename profile.source)
                                ~source_map ~artifact
                                (Cabol_common.Cip57.double_cbor_wrap_hex flat)
                            in
                            match
                              publish_outputs_atomically
                                [
                                  { path = profile.pretty;
                                    contents = Bytes.of_string artifact.uplc_text };
                                  { path = profile.compact;
                                    contents =
                                      Bytes.of_string artifact.compact_uplc };
                                  { path = profile.source_map;
                                    contents = Bytes.of_string artifact.source_map };
                                  { path = profile.fingerprint;
                                    contents =
                                      Bytes.of_string artifact.build_fingerprint };
                                  { path = profile.blueprint;
                                    contents = Bytes.of_string blueprint };
                                ]
                            with
                            | Ok () -> 0
                            | Error message ->
                                prerr_endline
                                  ("cardalog compile: cannot publish public artifacts atomically: "
                                 ^ message);
                                2))))

let emit_compile_artifact ~uplc_path_opt ~source_map artifact =
  let published =
    match uplc_path_opt with
    | None ->
        print_string artifact.Cardalog_tooling.uplc_text;
        if artifact.uplc_text = ""
           || artifact.uplc_text.[String.length artifact.uplc_text - 1] <> '\n'
        then print_newline ();
        Ok ()
    | Some uplc_path -> publish_compile_artifact ~uplc_path ~source_map artifact
  in
  match published with
  | Error message ->
      prerr_endline
        ("cardalog compile: cannot publish artifacts atomically: " ^ message);
      1
  | Ok () ->
      Printf.printf "stamp=%s ok\n"
        (Cabol_backend.Backend_artifacts.cli_stamp_of_option
           artifact.Cardalog_tooling.residual_mode);
      0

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
      emit_compile_artifact ~uplc_path_opt:uplc_path ~source_map artifact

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
      emit_compile_artifact ~uplc_path_opt:uplc_path ~source_map artifact

let parse_public_compile_args args =
  let duplicate flag = Error ("cardalog compile: duplicate " ^ flag) in
  let missing flag = Error ("cardalog compile: " ^ flag ^ " requires an argument") in
  let rec loop source pretty compact source_map fingerprint blueprint
      family_diagnostic = function
    | [] -> (
        match
          ( source,
            pretty,
            compact,
            source_map,
            fingerprint,
            blueprint,
            family_diagnostic )
        with
        | Some source, Some pretty, Some compact, Some source_map,
          Some fingerprint, Some blueprint, true ->
            Ok { source; pretty; compact; source_map; fingerprint; blueprint }
        | _, _, _, _, _, _, false ->
            Error
              "cardalog compile: public profile requires --family-diagnostic"
        | None, _, _, _, _, _, _ -> Error "cardalog compile: missing --source"
        | _, None, _, _, _, _, _ -> Error "cardalog compile: missing --out"
        | _, _, None, _, _, _, _ ->
            Error "cardalog compile: missing --compact-out"
        | _, _, _, None, _, _, _ -> Error "cardalog compile: missing --map"
        | _, _, _, _, None, _, _ ->
            Error "cardalog compile: missing --fingerprint"
        | _, _, _, _, _, None, _ ->
            Error "cardalog compile: missing --blueprint")
    | "--family-diagnostic" :: rest ->
        if family_diagnostic then duplicate "--family-diagnostic"
        else
          loop source pretty compact source_map fingerprint blueprint true rest
    | "--source" :: [] -> missing "--source"
    | "--source" :: value :: rest ->
        if source <> None then duplicate "--source"
        else
          loop (Some value) pretty compact source_map fingerprint blueprint
            family_diagnostic rest
    | "--out" :: [] -> missing "--out"
    | "--out" :: value :: rest ->
        if pretty <> None then duplicate "--out"
        else
          loop source (Some value) compact source_map fingerprint blueprint
            family_diagnostic rest
    | "--compact-out" :: [] -> missing "--compact-out"
    | "--compact-out" :: value :: rest ->
        if compact <> None then duplicate "--compact-out"
        else
          loop source pretty (Some value) source_map fingerprint blueprint
            family_diagnostic rest
    | "--map" :: [] -> missing "--map"
    | "--map" :: value :: rest ->
        if source_map <> None then duplicate "--map"
        else
          loop source pretty compact (Some value) fingerprint blueprint
            family_diagnostic rest
    | "--fingerprint" :: [] -> missing "--fingerprint"
    | "--fingerprint" :: value :: rest ->
        if fingerprint <> None then duplicate "--fingerprint"
        else
          loop source pretty compact source_map (Some value) blueprint
            family_diagnostic rest
    | "--blueprint" :: [] -> missing "--blueprint"
    | "--blueprint" :: value :: rest ->
        if blueprint <> None then duplicate "--blueprint"
        else
          loop source pretty compact source_map fingerprint (Some value)
            family_diagnostic rest
    | flag :: _ when String.length flag > 0 && flag.[0] = '-' ->
        Error
          (Printf.sprintf "cardalog compile: unknown public-profile flag %S"
             flag)
    | argument :: _ ->
        Error
          (Printf.sprintf
             "cardalog compile: unexpected public-profile argument %S" argument)
  in
  loop None None None None None None false args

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
  | _ :: "compile" :: rest ->
      if List.mem "--source" rest then
        (match parse_public_compile_args rest with
        | Error message ->
            prerr_endline message;
            2
        | Ok profile -> cmd_compile_public_profile profile)
      else
        let family_diagnostic = List.mem "--family-diagnostic" rest in
        let rest =
          List.filter (fun token -> token <> "--family-diagnostic") rest
        in
        (match Cardalog_tooling.parse_compile_args rest with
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
            prerr_endline
              "cardalog compile: cannot combine --flagship with --native";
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
