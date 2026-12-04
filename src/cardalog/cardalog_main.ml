(** CardaLog CLI — typed Horn/Datalog → residual UPLC.

    Public [cardalog compile FILE] owns the product: bounded-auth when that
    specialization matches, otherwise [Family_ports] / [Surface.compile].
    [--flagship fc01|fc03|fc05] remains an optional catalog overlay; it is
    not a second lowerer and is not required when the source already states
    the policy. Parse and IO failures stay final. The retired line [.clog]
    surface is not reachable from this binary. *)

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
    \  cardalog check FILE [--family-diagnostic]\n\
    \  cardalog format FILE\n\
    \  cardalog plan FILE\n\
    \  cardalog explain FILE\n\
    \  cardalog eval FILE [--tx-signer KEY ...]\n\
    \  cardalog cost FILE [--tx-signer KEY ...]\n\
    \  cardalog map FILE\n\
    \  cardalog compile FILE [-o OUT.uplc] [--source-map] [--blueprint BLUEPRINT.json] [--params SIDECAR.json] [-O LEVEL | --no-optimize]\n\
    \  cardalog compile --family-diagnostic --source FILE.clog --out PRETTY --compact-out COMPACT --map MAP --fingerprint FINGERPRINT --blueprint BLUEPRINT [-O LEVEL]\n\
    \  cardalog midnight check FILE [--target MIDNIGHT-ZKIR-V1] [--json]\n\
    \  cardalog midnight compile FILE -o BUNDLE --profile PATH [--target MIDNIGHT-ZKIR-V1]\n\
    \  cardalog version\n\
    \  cardalog help\n\
    \  -O LEVEL is 0, 1, 2 or 3 (default 3). --no-optimize is -O0.\n\
    \n\
    \  --flagship fc01|fc03|fc05 is an optional catalog overlay on compile and plan\n\
    \  (not required; ignored for lowering)\n\
    \  --params SIDECAR.json supplies the deployment values for the source's\n\
    \  declared PARAM name/1 binders (SUB-PARAM-1: values come only from the\n\
    \  sidecar, never from source text; unknown/missing/out-of-order names\n\
    \  and non-Data values are hard errors)\n\
    \  --family-diagnostic switches the failure output to the machine-readable\n\
    \  cabol.family.diagnostic/v1 JSON; it may appear before or after FILE\n\
    \  --unchecked=CLASS[,CLASS...] and --checked=CLASS|all select run-time\n\
    \  check classes (ledger-context, fault-guards, purpose, payload-shape,\n\
    \  purpose-tag, scriptinfo-payload, txinfo-arity, txoutref-walk,\n\
    \  field-kinds); --checked wins"

let midnight_usage =
  "Usage:\n\
  cardalog midnight check FILE [--target MIDNIGHT-ZKIR-V1] [--json]\n\
  cardalog midnight compile FILE -o BUNDLE --profile PATH [--target MIDNIGHT-ZKIR-V1]\n"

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
let publish_outputs_atomically ?(install_rename = Unix.rename)
    (files : pending_output list) =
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
                install_rename file.stage file.destination;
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

type path_identity = {
  label : string;
  path : string;
  canonical : string;
  inode : (int * int) option;
}

let inode_of_stat (stat : Unix.stats) = stat.st_dev, stat.st_ino

let source_identity path =
  try
    let stat = Unix.stat path in
    if stat.st_kind <> Unix.S_REG then
      Error (Printf.sprintf "source is not a regular file: %s" path)
    else
      Ok
        { label = "source";
          path;
          canonical = Unix.realpath path;
          inode = Some (inode_of_stat stat) }
  with
  | Unix.Unix_error (error, function_name, accessed_path) ->
      Error
        (Printf.sprintf "%s(%s): %s" function_name accessed_path
           (Unix.error_message error))

let output_identity (label, path) =
  let parent = Filename.dirname path in
  try
    let parent_stat = Unix.stat parent in
    if parent_stat.st_kind <> Unix.S_DIR then
      Error (Printf.sprintf "destination parent is not a directory: %s" parent)
    else
      let canonical_parent = Unix.realpath parent in
      let future_canonical =
        Filename.concat canonical_parent (Filename.basename path)
      in
      try
        let lstat = Unix.lstat path in
        if lstat.st_kind <> Unix.S_REG then
          Error (Printf.sprintf "destination is not a regular file: %s" path)
        else
          let stat = Unix.stat path in
          Ok
            { label;
              path;
              canonical = Unix.realpath path;
              inode = Some (inode_of_stat stat) }
      with
      | Unix.Unix_error (Unix.ENOENT, _, _) ->
          Ok { label; path; canonical = future_canonical; inode = None }
  with
  | Unix.Unix_error (error, function_name, accessed_path) ->
      Error
        (Printf.sprintf "%s(%s): %s" function_name accessed_path
           (Unix.error_message error))

let identities_alias left right =
  String.equal left.canonical right.canonical
  ||
  match left.inode, right.inode with
  | Some left_inode, Some right_inode -> left_inode = right_inode
  | None, _ | _, None -> false

let public_profile_preflight (profile : public_compile_profile) =
  let outputs =
    [ ("pretty", profile.pretty); ("compact", profile.compact);
      ("map", profile.source_map); ("fingerprint", profile.fingerprint);
      ("blueprint", profile.blueprint) ]
  in
  let rec collect acc = function
    | [] -> Ok (List.rev acc)
    | output :: rest -> (
        match output_identity output with
        | Error _ as error -> error
        | Ok identity -> collect (identity :: acc) rest)
  in
  match source_identity profile.source, collect [] outputs with
  | Error _ as error, _ | _, (Error _ as error) -> error
  | Ok source, Ok output_identities ->
      let source_alias =
        List.find_opt (fun output -> identities_alias source output)
          output_identities
      in
      (match source_alias with
      | Some output ->
          Error
            (Printf.sprintf "public artifact alias: %s aliases source %s"
               output.label source.path)
      | None ->
          let rec pairwise = function
            | [] -> Ok ()
            | head :: rest -> (
                match List.find_opt (identities_alias head) rest with
                | Some other ->
                    Error
                      (Printf.sprintf "public artifact alias: %s aliases %s"
                         head.label other.label)
                | None -> pairwise rest)
          in
          pairwise output_identities)

let public_profile_install_rename () =
  match
    Cabol_common.Debug_env.getenv_opt "CABOL_CARDALOG_PUBLIC_PROFILE_TESTING",
    Cabol_common.Debug_env.getenv_opt "CABOL_CARDALOG_TEST_FAIL_RENAME_AT"
  with
  | Some "1", Some raw -> (
      match int_of_string_opt raw with
      | Some position when position >= 1 ->
          let count = ref 0 in
          fun source destination ->
            incr count;
            if !count = position then
              raise
                (Sys_error
                   (Printf.sprintf "injected public install rename failure %d"
                      position));
            Unix.rename source destination
      | _ -> Unix.rename)
  | _ -> Unix.rename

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

let public_profile_validation_candidate artifact =
  match
    Cabol_common.Debug_env.getenv_opt "CABOL_CARDALOG_PUBLIC_PROFILE_TESTING",
    Cabol_common.Debug_env.getenv_opt "CABOL_CARDALOG_TEST_FAIL_VALIDATION"
  with
  | Some "1", Some "source-map" ->
      { artifact with Cardalog_tooling.source_map = "{}" }
  | Some "1", Some "artifact" ->
      { artifact with Cardalog_tooling.compact_uplc = "" }
  | _ -> artifact

let validate_public_profile_artifact artifact =
  let nonempty label text =
    if String.trim text = "" then Error (label ^ " is empty") else Ok ()
  in
  match nonempty "pretty UPLC" artifact.Cardalog_tooling.uplc_text with
  | Error _ as error -> error
  | Ok () -> (
      match nonempty "compact UPLC" artifact.compact_uplc with
      | Error _ as error -> error
      | Ok () -> (
          match nonempty "build fingerprint" artifact.build_fingerprint with
          | Error _ as error -> error
          | Ok () ->
              if
                not
                  (String.equal artifact.build_fingerprint
                     (Digest.to_hex (Digest.string artifact.uplc_text)))
              then Error "build fingerprint does not match pretty UPLC"
              else
                match
                  Cabol_backend.Source_map_v3_reader.validate_generated_text
                    ~empty_policy:
                      Cabol_backend.Source_map_v3_reader.Require_nonempty
                    ~generated_text:artifact.uplc_text artifact.source_map
                with
                | Ok _ -> Ok ()
                | Error error ->
                    Error
                      (Cabol_backend.Source_map_v3_reader.error_to_string
                         error)))

let run_with_check_policy ?requested_optimization ~where ~input_file
    ~family_diagnostic check_cli k =
  let status = match where with `Public -> 2 | `Product -> 1 in
  match Cardalog_tooling.read_file input_file with
  | Error message ->
      prerr_endline
        (Printf.sprintf "cardalog compile: cannot read %S: %s" input_file message);
      status
  | Ok source -> (
      match
        Cardalog_tooling.prepare_check_policy ~where ~filename:input_file
          ~source check_cli
      with
      | Error failure ->
          emit_structured_failure ~command:"compile" failure ~family_diagnostic;
          status
      | Ok (policy, refusal) ->
          (* D2 (user decision 2026-11-05) keys off the effective level:
             requested, else the O3 backend default. *)
          let policy =
            Cabol_common.Check_policy.with_d2_for_level
              (Option.value requested_optimization
                 ~default:Cabol_common.Optimization_level.default)
              policy
          in
          Cabol_common.Check_policy.report policy;
          match refusal with
          | Some failure ->
              emit_structured_failure ~command:"compile" failure ~family_diagnostic;
              status
          | None ->
              Cabol_cardalog.Family_ports.with_policy policy (fun () ->
                  Cabol_cardalog.Locked_lower.with_policy policy (fun () ->
                      k policy)))

let cmd_compile_public_profile ?requested_optimization
    ?(check_cli = Cabol_common.Check_policy.empty_cli)
    (profile : public_compile_profile) =
  run_with_check_policy ?requested_optimization ~where:`Public
    ~input_file:profile.source ~family_diagnostic:true check_cli
    (fun check_policy ->
  match public_profile_preflight profile with
  | Error message ->
      prerr_endline ("cardalog compile: " ^ message);
      2
  | Ok () -> (
      match
        Cardalog_tooling.compile_public_structured_with ~requested_optimization
          ~input_file:profile.source ~output_file:profile.pretty
      with
      | Error failure ->
          emit_structured_failure ~command:"compile" failure
            ~family_diagnostic:true;
          2
      | Ok compiled_artifact ->
          let artifact =
            public_profile_validation_candidate compiled_artifact
          in
          (match validate_public_profile_artifact artifact with
          | Error message ->
              prerr_endline
                ("cardalog compile: public artifact validation failed: "
               ^ message);
              2
          | Ok () -> (
          match pluc_flat_encode artifact.uplc_text with
          | Error message ->
              prerr_endline
                ("cardalog compile: blueprint tool phase failed: " ^ message);
              2
          | Ok flat ->
              let blueprint =
                public_blueprint ~title:(Filename.basename profile.source)
                  ~source_map:artifact.source_map ~artifact
                  (Cabol_common.Cip57.double_cbor_wrap_hex flat)
              in
              match
                publish_outputs_atomically
                  ~install_rename:(public_profile_install_rename ())
                  [ { path = profile.pretty;
                      contents = Bytes.of_string artifact.uplc_text };
                    { path = profile.compact;
                      contents = Bytes.of_string artifact.compact_uplc };
                    { path = profile.source_map;
                      contents =
                        Bytes.of_string
                          (Cabol_common.Check_policy.annotate_json
                             artifact.source_map check_policy) };
                    { path = profile.fingerprint;
                      contents = Bytes.of_string artifact.build_fingerprint };
                    { path = profile.blueprint;
                      contents =
                        Bytes.of_string
                          (Cabol_common.Check_policy.annotate_json blueprint
                             check_policy) } ]
              with
              | Ok () -> 0
              | Error message ->
                  prerr_endline
                    ("cardalog compile: cannot publish public artifacts atomically: "
                   ^ message);
                  2))))

(** Lane 48 (G3): append the fail-closed stub record after the
    ruling-20 policy annotation, when the locked compile produced the
    always-reject stub. *)
let annotate_fail_closed source_map artifact =
  match artifact.Cardalog_tooling.fail_closed_stub with
  | None -> source_map
  | Some message ->
      Cardalog_tooling.annotate_fail_closed_stub source_map message

let emit_compile_artifact ~uplc_path_opt ~source_map ~input_file
    ?(check_policy = Cabol_common.Check_policy.all_on) artifact =
  let artifact =
    { artifact with
      Cardalog_tooling.source_map =
        annotate_fail_closed
          (Cabol_common.Check_policy.annotate_json
             artifact.Cardalog_tooling.source_map check_policy)
          artifact }
  in
  (* L53/LD-D2: compile and plan share the one canonical plan builder. *)
  let stamp_source =
    Cardalog_tooling.general_plan_of_artifact ~input_file artifact
  in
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
      (* L53/LD-D2: the stamp comes from the same canonical plan builder the
         plan command renders from. *)
      Printf.printf "stamp=%s ok\n" (Cardalog_tooling.general_plan_stamp stamp_source);
      0

let print_cli_text text =
  print_string text;
  if text = "" || text.[String.length text - 1] <> '\n' then print_newline ()

let cmd_version () =
  print_endline version_string;
  0

(** CIP-57 blueprint for the product route, annotated with the effective
    check policy — the same document shape as the public profile, so an
    unchecked locked compile carries its visibility there too. *)
let emit_blueprint_file ~blueprint_path ~input_file ~check_policy artifact =
  match pluc_flat_encode artifact.Cardalog_tooling.uplc_text with
  | Error message ->
      prerr_endline
        ("cardalog compile: blueprint tool phase failed: " ^ message);
      1
  | Ok flat ->
      let blueprint =
        annotate_fail_closed
          (Cabol_common.Check_policy.annotate_json
             (public_blueprint ~title:(Filename.basename input_file)
                ~source_map:artifact.Cardalog_tooling.source_map ~artifact
                (Cabol_common.Cip57.double_cbor_wrap_hex flat))
             check_policy)
          artifact
      in
      (try
         write_bytes blueprint_path (Bytes.of_string blueprint);
         0
       with Sys_error message ->
         prerr_endline
           (Printf.sprintf "cardalog compile: cannot write %S: %s" blueprint_path
              message);
         1)

let cmd_compile_native ?requested_optimization
    ?(check_cli = Cabol_common.Check_policy.empty_cli) (path : string)
    (out_opt : string option) ~(source_map : bool) ~(params_sidecar : string option)
    ~(blueprint_opt : string option) ~family_diagnostic : int =
  run_with_check_policy ?requested_optimization ~where:`Product
    ~input_file:path ~family_diagnostic check_cli (fun check_policy ->
  match
    Cardalog_tooling.compile_bounded_auth_structured_with
      ~requested_optimization ~params_sidecar ~input_file:path
  with
  | Error failure ->
      emit_structured_failure ~command:"compile" failure ~family_diagnostic;
      1
  | Ok artifact ->
      (* R4-P1 (CLG-28): a source that declares [PARAM name/1.] binders but
          got no [--params] sidecar compiled to the declared-unvalued AUDIT
          form — the curried artifact is NOT deployable (SUB-PARAM-1). The
          compile succeeds (the audit artifact is the honest evidence of the
          declaration) and the CLI says so loudly here. *)
      if params_sidecar = None then
        let audit_names =
          match Cardalog_tooling.read_file path with
          | Ok source ->
              Cardalog_tooling.declared_param_names source
              @ Cardalog_tooling.locked_declared_param_names source
          | Error _ -> []
        in
        if audit_names <> [] then
          prerr_endline
            (Printf.sprintf
               "cardalog compile: warning: BE-PARAM-AUDIT: declared deployment \
                parameter(s) %s have no sidecar value; the compiled artifact is \
                the curried audit form and is NOT deployable (SUB-PARAM-1: \
                hash-after-apply or nothing)"
               (String.concat ", " audit_names))
        else ()
      else ();
      let uplc_path =
        match out_opt with
        | Some p -> Some p
        | None when source_map -> Some (default_uplc_path path)
        | None -> None
      in
      let published =
        emit_compile_artifact ~uplc_path_opt:uplc_path ~source_map
          ~input_file:path ~check_policy artifact
      in
      if published <> 0 then published
      else
        match blueprint_opt with
        | None -> 0
        | Some blueprint_path ->
            emit_blueprint_file ~blueprint_path ~input_file:path ~check_policy
              artifact)

let flagship_name = function
  | Cardalog_tooling.Fc01 -> "fc01"
  | Cardalog_tooling.Fc03 -> "fc03"
  | Cardalog_tooling.Fc05 -> "fc05"

let cmd_compile_flagship ?requested_optimization
    ?(check_cli = Cabol_common.Check_policy.empty_cli) (path : string)
    (out_opt : string option) ~(source_map : bool)
    (flagship : Cardalog_tooling.flagship) ~(params_sidecar : string option)
    ~(blueprint_opt : string option) ~family_diagnostic : int =
  (* GEN-8: [--flagship] stays in argv as an optional overlay. It is not a
     second lowerer and must not pin compile to retained canonical bytes.
     Lowering is the same general path as [cardalog compile FILE].
     L44 (defect campaign 2026-09-13): the flag is validated, then
     deliberately ignored — say so loudly on stderr instead of swallowing
     it silently. *)
  prerr_endline
    (Printf.sprintf
       "cardalog compile: warning: --flagship %s is an optional catalog \
        overlay; it is validated but does not select a lowerer — this \
        compile lowers %s through the same general route as plain \
        'cardalog compile FILE' (GEN-8)"
       (flagship_name flagship) path);
  cmd_compile_native ?requested_optimization ~check_cli path out_opt ~source_map
    ~params_sidecar ~blueprint_opt ~family_diagnostic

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

(** GEN leftover: [cardalog plan FILE] without [--flagship] shares compile
    FILE ownership. A bounded-auth hit still prints the bounded-auth plan.
    A bounded-auth miss that is not parse/IO may plan the general
    Surface / family_ports program ([route=general]) instead of dying as
    [CLOG-LC2-E-SHAPE]. [--flagship] remains the catalog overlay. *)
let cmd_plan args ~family_diagnostic =
  match parse_tooling_cli_args ~command:"plan" ~allow_signers:false args with
  | Error message ->
      prerr_string message;
      1
  | Ok { input_file = path; signers = _ } -> (
      match Cardalog_tooling.prepare_bounded_auth_structured ~input_file:path
      with
      | Ok prepared ->
          print_cli_text (Cardalog_tooling.plan_bounded_auth prepared);
          0
      | Error failure -> (
          match failure.phase with
          | Cardalog_tooling.Phase_parse | Cardalog_tooling.Phase_io ->
              emit_structured_failure ~command:"plan" failure ~family_diagnostic;
              1
          | Cardalog_tooling.Phase_checked | Cardalog_tooling.Phase_planner
          | Cardalog_tooling.Phase_recursion
          | Cardalog_tooling.Phase_specialization | Cardalog_tooling.Phase_surface
          | Cardalog_tooling.Phase_bounded_auth -> (
              match
                Cardalog_tooling.compile_bounded_auth_structured
                  ~params_sidecar:None ~input_file:path
              with
              | Error surface_failure ->
                  emit_structured_failure ~command:"plan" surface_failure
                    ~family_diagnostic;
                  1
              | Ok artifact ->
                  (* L53/LD-D2: the general-route plan prints exactly what
                     compile will lower — the artifact identity from the one
                     canonical plan builder — not just a stamp. *)
                  let general =
                    Cardalog_tooling.general_plan_of_artifact
                      ~input_file:path artifact
                  in
                  print_cli_text (Cardalog_tooling.general_plan_render general);
                  0)))

let cmd_bounded_auth command ~allow_signers ~family_diagnostic args =
  match parse_tooling_cli_args ~command ~allow_signers args with
  | Error message ->
      prerr_string message;
      1
  | Ok { input_file = path; signers } ->
      (* Q-R route landing (gap-closure 2026-10-04): `check` runs the base
         check route — locked-surface module programs through the locked
         checker, everything else through the bounded-auth preparation
         exactly as before. The other commands keep their bounded-auth
         preparation (locked modules get a final, located CLOG-LOCKED-ROUTE
         refusal there). *)
      if String.equal command "check" then
        (match Cardalog_tooling.check_route_structured ~input_file:path with
         | Ok manifest ->
             print_cli_text manifest;
             0
         | Error failure ->
             emit_structured_failure ~command failure ~family_diagnostic;
             1)
      else
      (* EP-F1 M2: cost and map serve locked modules from the locked
         lowering; the other commands keep the locked-route refusal. *)
      (match command with
       | ("cost" | "map") as locked_command -> (
           match Cardalog_tooling.prepare_locked_if_module ~input_file:path with
           | Error failure ->
               emit_structured_failure ~command failure ~family_diagnostic;
               1
           | Ok (Some locked) -> (
               match locked_command with
               | "cost" -> (
                   (* R4-P1 (lane 91 r9): a param-bearing module has no
                      evaluable artifact without its sidecar values. *)
                   match
                     (match Cardalog_tooling.read_file path with
                     | Ok source ->
                         Cardalog_tooling.locked_cost_refusal ~input_file:path
                           ~source
                     | Error _ -> None)
                   with
                   | Some failure ->
                       emit_structured_failure ~command failure ~family_diagnostic;
                       1
                   | None ->
                       let text, status =
                         Cardalog_tooling.cost_locked_with_status locked signers
                       in
                       print_cli_text text;
                       bounded_auth_status_code command status)
               | _ ->
                   print_cli_text (Cardalog_tooling.map_locked locked);
                   0)
           | Ok None -> (
               match Cardalog_tooling.prepare_bounded_auth_structured ~input_file:path with
               | Error failure ->
                   emit_structured_failure ~command failure ~family_diagnostic;
                   1
               | Ok prepared ->
                   let rendered, status =
                     match command with
                     | "cost" ->
                         let text, status =
                           Cardalog_tooling.cost_bounded_auth_with_status prepared signers
                         in
                         text, Some status
                     | _ -> Cardalog_tooling.map_bounded_auth prepared, None
                   in
                   print_cli_text rendered;
                   match status with
                   | None -> 0
                   | Some status -> bounded_auth_status_code command status))
       | _ -> (
           match Cardalog_tooling.prepare_bounded_auth_structured ~input_file:path with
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
             | _ ->
                 (* M59: [main] only dispatches the literal commands above;
                    any other value is an internal dispatch bug. Raise the
                    shared typed internal error (rendered as CLOG-E-INTERNAL
                    by the top-level handler) instead of [assert false]. *)
                 raise
                   (Residual_sc_narrowing.Internal_invariant
                      (Printf.sprintf
                         "cardalog bounded-auth dispatch: unknown command %S"
                         command))
             in
             print_cli_text rendered;
             (match status with
              | None -> 0
              | Some status -> bounded_auth_status_code command status)))

let main () =
  match Array.to_list Sys.argv with
  | [] | [ _ ] ->
      usage ();
      1
  | _ :: "midnight" :: ("help" | "-h" | "--help") :: _ ->
      print_string midnight_usage;
      0
  | _ :: "midnight" :: [] ->
      print_string midnight_usage;
      0
  | _ :: "midnight" :: rest ->
      Cabol_midnight_frontend.Frontend_cli.run
        ~bounded_source:{ claims_source = Cabol_cardalog.Midnight_vector_check.claims_source;
                          check_source = Cabol_cardalog.Midnight_vector_check.check_source }
        ~composition_source:{ claims_source = Cabol_cardalog.Midnight_map_check.claims_composition_source;
                              check_source = Cabol_cardalog.Midnight_map_check.check_composition_source }
        ~map_source:{ claims_source = Cabol_cardalog.Midnight_map_check.claims_source;
                      check_source = Cabol_cardalog.Midnight_map_check.check_source }
        ~privacy_source:{ claims_source = Cabol_cardalog.Midnight_privacy_check.claims_source;
                          check_source = Cabol_cardalog.Midnight_privacy_check.check_source }
        ~check_source:Cabol_cardalog.Midnight_check.check_source rest
  | _ :: "help" :: _ | _ :: "-h" :: _ | _ :: "--help" :: _ ->
      usage ();
      0
  | _ :: "version" :: _ | _ :: "--version" :: _ | _ :: "-v" :: _ ->
      cmd_version ()
  | _ :: "explain" :: rest ->
      cmd_bounded_auth "explain" ~allow_signers:false ~family_diagnostic:false rest
  | _ :: "check" :: rest
    when Cabol_midnight_frontend.Frontend_cli.selected
           ~claims_source:(fun ~filename ~source ->
             Cabol_cardalog.Midnight_map_check.claims_source ~filename ~source
             || Cabol_cardalog.Midnight_vector_check.claims_source ~filename ~source
             || Cabol_cardalog.Midnight_privacy_check.claims_source ~filename ~source
             || Cabol_cardalog.Midnight_syntax.claims_source ~filename ~source)
           ("check" :: rest) ->
      Cabol_midnight_frontend.Frontend_cli.run
        ~bounded_source:{ claims_source = Cabol_cardalog.Midnight_vector_check.claims_source;
                          check_source = Cabol_cardalog.Midnight_vector_check.check_source }
        ~composition_source:{ claims_source = Cabol_cardalog.Midnight_map_check.claims_composition_source;
                              check_source = Cabol_cardalog.Midnight_map_check.check_composition_source }
        ~map_source:{ claims_source = Cabol_cardalog.Midnight_map_check.claims_source;
                      check_source = Cabol_cardalog.Midnight_map_check.check_source }
        ~privacy_source:{ claims_source = Cabol_cardalog.Midnight_privacy_check.claims_source;
                          check_source = Cabol_cardalog.Midnight_privacy_check.check_source }
        ~check_source:Cabol_cardalog.Midnight_check.check_source
        ("check" :: rest)
  (* L49 (defect campaign 2026-09-13): `check --family-diagnostic FILE` was
     special-cased to an exact argument order — `check FILE
     --family-diagnostic` died with "unknown option". The flag is now
     recognized anywhere among check's arguments, like compile and plan. *)
  | _ :: "check" :: rest ->
      let family_diagnostic = List.mem "--family-diagnostic" rest in
      let rest = List.filter (fun token -> token <> "--family-diagnostic") rest in
      cmd_bounded_auth "check" ~allow_signers:false ~family_diagnostic rest
  | _ :: "format" :: rest ->
      cmd_bounded_auth "format" ~allow_signers:false ~family_diagnostic:false rest
  | _ :: "eval" :: rest ->
      cmd_bounded_auth "eval" ~allow_signers:true ~family_diagnostic:false rest
  | _ :: "cost" :: rest ->
      cmd_bounded_auth "cost" ~allow_signers:true ~family_diagnostic:false rest
  | _ :: "map" :: rest ->
      cmd_bounded_auth "map" ~allow_signers:false ~family_diagnostic:false rest
  | _ :: "compile" :: rest
    when Cabol_midnight_frontend.Frontend_cli.selected
           ~claims_source:(fun ~filename ~source ->
             Cabol_cardalog.Midnight_map_check.claims_source ~filename ~source
             || Cabol_cardalog.Midnight_vector_check.claims_source ~filename ~source
             || Cabol_cardalog.Midnight_privacy_check.claims_source ~filename ~source
             || Cabol_cardalog.Midnight_syntax.claims_source ~filename ~source)
           ("compile" :: rest) ->
      Cabol_midnight_frontend.Frontend_cli.run
        ~bounded_source:{ claims_source = Cabol_cardalog.Midnight_vector_check.claims_source;
                          check_source = Cabol_cardalog.Midnight_vector_check.check_source }
        ~composition_source:{ claims_source = Cabol_cardalog.Midnight_map_check.claims_composition_source;
                              check_source = Cabol_cardalog.Midnight_map_check.check_composition_source }
        ~map_source:{ claims_source = Cabol_cardalog.Midnight_map_check.claims_source;
                      check_source = Cabol_cardalog.Midnight_map_check.check_source }
        ~privacy_source:{ claims_source = Cabol_cardalog.Midnight_privacy_check.claims_source;
                          check_source = Cabol_cardalog.Midnight_privacy_check.check_source }
        ~check_source:Cabol_cardalog.Midnight_check.check_source
        ("compile" :: rest)
  | _ :: "compile" :: rest -> (
      match
        Cabol_common.Check_policy.consume_compile ~tool:"cardalog compile"
          ~legacy_values:[ "-o"; "--params"; "--flagship"; "--blueprint" ]
          rest
      with
      | Error status -> status
      | Ok (check_cli, rest) ->
      match
        Cabol_backend.Backend_config.parse_optimization_flags
          ~tool:"cardalog compile"
          ~legacy_values:[ "-o"; "--params"; "--flagship"; "--blueprint" ]
          rest
      with
      | Error status -> status
      | Ok (requested_optimization, rest) ->
      if List.mem "--source" rest then
        (match parse_public_compile_args rest with
        | Error message ->
            prerr_endline message;
            2
        | Ok profile ->
            cmd_compile_public_profile ?requested_optimization ~check_cli
              profile)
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
              params_sidecar;
              blueprint = blueprint_opt;
            } ->
            cmd_compile_native ?requested_optimization ~check_cli path out_opt
              ~source_map ~params_sidecar ~blueprint_opt ~family_diagnostic
        | Ok
            {
              input_file = path;
              output_file = out_opt;
              source_map;
              flagship = Some flagship;
              native = None;
              params_sidecar;
              blueprint = blueprint_opt;
            } ->
            cmd_compile_flagship ?requested_optimization ~check_cli path out_opt
              ~source_map flagship ~params_sidecar ~blueprint_opt
              ~family_diagnostic
        | Ok
            {
              input_file = path;
              output_file = out_opt;
              source_map;
              flagship = None;
              native = Some Cardalog_tooling.Bounded_auth;
              params_sidecar;
              blueprint = blueprint_opt;
            } ->
            cmd_compile_native ?requested_optimization ~check_cli path out_opt
              ~source_map ~params_sidecar ~blueprint_opt ~family_diagnostic
        | Ok { flagship = Some _; native = Some _; _ } ->
            prerr_endline
              "cardalog compile: cannot combine --flagship with --native";
            1))
  | _ :: "plan" :: rest
    when List.exists (fun token -> token = "--flagship") rest ->
      Cabol_cardalog.Cardalog_tooling.run_plan rest
  | _ :: "plan" :: rest ->
      let family_diagnostic = List.mem "--family-diagnostic" rest in
      let rest =
        List.filter (fun token -> token <> "--family-diagnostic") rest
      in
      cmd_plan rest ~family_diagnostic
  | _ :: other :: _ ->
      prerr_endline (Printf.sprintf "cardalog: unknown command %S" other);
      usage ();
      1

(* L47 (defect campaign 2026-09-13): [let () = exit (main ())] had no
   top-level handler, so a manifest build failure escaped as an unhandled
   OCaml exception. The typed [Cardalog_tooling.Manifest_internal_error] is
   now converted into a diagnostic with its own code and a non-zero exit.
   L48 adds the same treatment for
   [Cabol_cardalog.Residual_sc_narrowing.Internal_invariant] below; any
   other exception still escapes unchanged. *)
let () =
  try exit (main ()) with
  | Cardalog_tooling.Manifest_internal_error message ->
      prerr_endline
        (Printf.sprintf
           "cardalog: CLOG-E-INTERNAL: bounded-auth manifest build failed: %s"
           message);
      exit 1
  | Cabol_cardalog.Residual_sc_narrowing.Internal_invariant message ->
      (* L48: the residual SC surfaces' internal invariant refutations carry
         the refused payload here and render as a diagnostic instead of
         crashing with [assert false]. *)
      prerr_endline
        (Printf.sprintf
           "cardalog: CLOG-E-INTERNAL: internal invariant violated: %s"
           message);
      exit 1
