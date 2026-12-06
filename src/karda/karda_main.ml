(** Karda CLI — canonical array + vector-leg sugar → residual UPLC.

    [compile] runs {!Surface.compile_auto}.  [eval] and [cost] use teaching
    [ScriptContext Data] fixtures; dummy [Unit] is never treated as a business
    decision.  See usage text for exit codes. *)

open Cabol_karda
open Cabol_backend

let print_diagnostics (diags : Diagnostic.t list) =
  List.iter (fun d -> prerr_endline (Diagnostic.to_string d)) diags

let emit_machine_diagnostic diags =
  if Family_diagnostic_emit.emit_failure ~empty_stdout:true diags then ()
  else print_diagnostics diags

(** Version line quoted verbatim by [karda version]. The [language_version] is
    the same string embedded by every compiled residual (see
    [Smoke.language_version]). *)
let version_string =
  Printf.sprintf "karda %s (language_id=%s)" Smoke.language_version
    Smoke.language_id

let usage () =
  prerr_endline
    "Usage:\n\
    \  karda version\n\
    \  karda compile --family-diagnostic --source SRC --out PRETTY\n\
    \    --compact-out COMPACT --map MAP --fingerprint FP --blueprint BP\n\
    \    [-O LEVEL]\n\
    \  karda compile FILE [-o OUT.uplc] [--map-output FILE]\n\
    \    [-O LEVEL | --no-optimize]\n\
    \  (no -O and no --no-optimize compiles at O3; -O LEVEL is 0..3; --no-optimize is -O0)\n\
    \    [--unchecked=CLASS[,CLASS...] | --checked=CLASS|all]\n\
    \    (classes: ledger-context, fault-guards, purpose, payload-shape,\n\
    \    purpose-tag, scriptinfo-payload, txinfo-arity, txoutref-walk,\n\
    \    field-kinds; --checked wins)\n\
    \  karda check FILE\n\
    \  (--map-output requires -o and a distinct output path)\n\
    \  karda eval FILE\n\
    \    (exit 0 = accept under teaching ScriptContext fixture,\n\
    \     1 = reject or error, 3 = no truthful fixture / unsupported)\n\
    \  karda cost FILE\n\
    \    (measures cost with the same teaching fixture as eval; requires pluc;\n\
    \     exit 3 when pluc is not on PATH)\n\
    \  karda plan FILE\n\
    \  karda audit-normalize FILE\n\
    \  (a missing or unreadable FILE is a clean error message + exit 1)\n\
    \  karda help"

(** Read the whole input file.  A missing or unreadable path is [Error] --
    reported as a clean one-line message and a non-zero exit -- rather than
    the raw [Sys_error] crash every command used to raise. *)
let read_file (path : string) : (string, string) result =
  try
    let ic = open_in path in
    Fun.protect
      ~finally:(fun () -> close_in_noerr ic)
      (fun () ->
        let len = in_channel_length ic in
        let buf = Bytes.create len in
        really_input ic buf 0 len;
        Ok (Bytes.sub_string buf 0 len))
  with Sys_error message -> Error message

let unreadable_file path (message : string) =
  prerr_endline (Printf.sprintf "karda: cannot read %s: %s" path message);
  1

let write_text ~path text =
  let oc = open_out path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr oc)
    (fun () ->
      output_string oc text;
      if text = "" || text.[String.length text - 1] <> '\n' then
        output_char oc '\n')

let write_exact ~path text =
  let oc = open_out_bin path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr oc)
    (fun () -> output_string oc text)

let write_uplc ~path_opt text =
  match path_opt with
  | None ->
      print_string text;
      if text = "" || text.[String.length text - 1] <> '\n' then print_newline ()
  | Some path -> write_text ~path text

let absolute_future_path path =
  let path =
    if Filename.is_relative path then Filename.concat (Sys.getcwd ()) path
    else path
  in
  let directory = Filename.dirname path in
  let basename = Filename.basename path in
  try Unix.realpath path with Unix.Unix_error _ ->
    try Filename.concat (Unix.realpath directory) basename with
    | Unix.Unix_error _ -> path

let paths_alias left right =
  String.equal (absolute_future_path left) (absolute_future_path right)

let validate_map_output_paths ~source ~uplc ~map =
  if paths_alias uplc map then
    Error "karda compile: -o and --map-output must name different files"
  else if paths_alias source uplc then
    Error "karda compile: -o must not alias FILE"
  else if paths_alias source map then
    Error "karda compile: --map-output must not alias FILE"
  else Ok ()

let validate_optional_map_output_paths ~source ~uplc_output ~map_output =
  match map_output, uplc_output with
  | None, _ -> Ok ()
  | Some _, None -> Error "karda compile: --map-output requires -o"
  | Some map, Some uplc -> validate_map_output_paths ~source ~uplc ~map

let remove_file path = try Sys.remove path with _ -> ()

let temporary_output_path ~temp_dir basename =
  Filename.temp_file ~temp_dir (basename ^ ".tmp-") ".karda"

(** Private typed publication abort; carries an already-stable diagnostic. *)
exception Publication_failure of string

let publication_error exn =
  match exn with
  | Publication_failure message -> message
  | Sys_error message -> Printf.sprintf "karda compile: %s" message
  | Unix.Unix_error (error, function_name, path) ->
      Printf.sprintf "karda compile: %s(%s): %s" function_name path
        (Unix.error_message error)
  | exn -> Printf.sprintf "karda compile: %s" (Printexc.to_string exn)

let rename_path source destination = Unix.rename source destination

(** [lstat] classification that never escapes as an uncaught Unix error.
    [Ok None] = absent; [Ok (Some kind)] = present (including broken symlinks). *)
let lstat_kind path =
  match Unix.lstat path with
  | stats -> Ok (Some stats.Unix.st_kind)
  | exception Unix.Unix_error (Unix.ENOENT, _, _) -> Ok None
  | exception exn -> Error (publication_error exn)

(** Resolve a durable directory for staging/backup of [path] while the current
    layout still exists. Prefer [realpath] of the parent only so nested
    destinations under a map symlink keep backups reachable after the map
    path is replaced. *)
let durable_parent path =
  let parent = Filename.dirname path in
  try Unix.realpath parent with Unix.Unix_error _ -> parent

(** Durable destination path: [realpath(parent) / basename]. Never
    [realpath] the final component, so a destination symlink is restored as
    that symlink rather than overwriting its target. *)
let durable_destination path =
  Filename.concat (durable_parent path) (Filename.basename path)

(** Refuse directory / non-file destinations before any rename so a failed
    sibling publish cannot clobber an existing [-o] sentinel. Symlinks to
    files or directories remain replaceable so the reviewed map-symlink
    topology can exercise post-first-rename rollback rather than preflight.
    Broken symlinks are visible via [lstat] and are likewise preserved.
    Non-ENOENT [lstat] failures become stable [karda compile:] errors. *)
let ensure_replaceable_file ~label path =
  match lstat_kind path with
  | Error message -> Error message
  | Ok None -> Ok ()
  | Ok (Some Unix.S_REG) | Ok (Some Unix.S_LNK) -> Ok ()
  | Ok (Some Unix.S_DIR) ->
      Error
        (Printf.sprintf
           "karda compile: %s path is a directory: %s" label path)
  | Ok (Some _) ->
      Error
        (Printf.sprintf
           "karda compile: %s path is not a replaceable file: %s" label path)

(** Exclusive backup placeholder via [Filename.temp_file]. The destination is
    renamed over that placeholder; on rename failure the placeholder is removed
    before re-raising, and callers record a saved backup only after success. *)
let backup_destination ~parent ~source =
  let placeholder =
    Filename.temp_file ~temp_dir:parent
      (Filename.basename source ^ ".backup-") ".karda"
  in
  try
    rename_path source placeholder;
    placeholder
  with exn ->
    remove_file placeholder;
    raise exn

let write_compile_outputs ~uplc_path ~map_path ~uplc_text ~source_map =
  match
    ensure_replaceable_file ~label:"-o" uplc_path,
    ensure_replaceable_file ~label:"--map-output" map_path
  with
  | Error message, _ | _, Error message -> Error message
  | Ok (), Ok () ->
      let uplc_parent = durable_parent uplc_path in
      let map_parent = durable_parent map_path in
      (* Durable nodes for backup/restore only. Publish renames still target the
         caller paths so a UPLC path below a map symlink still fails after the
         map destination is replaced. *)
      let uplc_node = durable_destination uplc_path in
      let map_node = durable_destination map_path in
      let uplc_tmp = ref None in
      let map_tmp = ref None in
      (* [saved] backups only: set after the destination has been renamed over
         the exclusive placeholder. Never forget a saved backup unless restore
         (or a successful publish cleanup) actually consumed it. *)
      let uplc_backup = ref None in
      let map_backup = ref None in
      let map_published = ref false in
      let uplc_published = ref false in
      let cleanup_temps () =
        List.iter
          (fun path -> match path with None -> () | Some path -> remove_file path)
          [ !uplc_tmp; !map_tmp ]
      in
      let cleanup_consumed_backups () =
        List.iter
          (fun path -> match path with None -> () | Some path -> remove_file path)
          [ !uplc_backup; !map_backup ];
        uplc_backup := None;
        map_backup := None
      in
      let restore_backup ~dest backup =
        match !backup with
        | None -> Ok ()
        | Some backup_path -> (
            try
              (* [rename] replaces a partial publish at [dest] with the saved
                 original (file or symlink). *)
              rename_path backup_path dest;
              backup := None;
              Ok ()
            with exn -> Error (publication_error exn))
      in
      let rollback () =
        if !uplc_published then (
          remove_file uplc_path;
          uplc_published := false);
        let map_restore =
          match !map_backup with
          | Some _ ->
              map_published := false;
              restore_backup ~dest:map_node map_backup
          | None ->
              if !map_published then (
                remove_file map_path;
                map_published := false);
              Ok ()
        in
        let uplc_restore = restore_backup ~dest:uplc_node uplc_backup in
        cleanup_temps ();
        match map_restore, uplc_restore with
        | Ok (), Ok () -> Ok ()
        | Error message, Ok () | Ok (), Error message -> Error message
        | Error map_message, Error uplc_message ->
            Error
              (Printf.sprintf "%s; %s" map_message uplc_message)
      in
      try
        let uplc_path_tmp =
          temporary_output_path ~temp_dir:uplc_parent
            (Filename.basename uplc_path)
        in
        uplc_tmp := Some uplc_path_tmp;
        let map_path_tmp =
          temporary_output_path ~temp_dir:map_parent
            (Filename.basename map_path)
        in
        map_tmp := Some map_path_tmp;
        (* Preserve the established [-o] newline behavior for UPLC.  Source-map
           bytes, by contrast, are an exact backend artifact. *)
        write_text ~path:uplc_path_tmp uplc_text;
        write_exact ~path:map_path_tmp source_map;
        (* Backup nested UPLC before the map destination so a map symlink
           still names the live parent. Use lstat existence so broken
           destination symlinks are preserved; non-ENOENT lstat errors become
           stable [karda compile:] failures inside this transaction. *)
        (match lstat_kind uplc_node with
         | Error message -> raise (Publication_failure message)
         | Ok None -> ()
         | Ok (Some _) ->
             uplc_backup :=
               Some (backup_destination ~parent:uplc_parent ~source:uplc_node));
        (match lstat_kind map_node with
         | Error message -> raise (Publication_failure message)
         | Ok None -> ()
         | Ok (Some _) ->
             map_backup :=
               Some (backup_destination ~parent:map_parent ~source:map_node));
        (* Rename the map first so a map-path failure leaves the [-o]
           sentinel untouched when paths are independent siblings. *)
        rename_path map_path_tmp map_path;
        map_tmp := None;
        map_published := true;
        rename_path uplc_path_tmp uplc_path;
        uplc_tmp := None;
        uplc_published := true;
        (* Both destinations replaced: backups are consumed. *)
        cleanup_consumed_backups ();
        Ok ()
      with exn -> (
        match rollback () with
        | Ok () -> Error (publication_error exn)
        | Error restore_message ->
            Error
              (Printf.sprintf "%s; rollback incomplete: %s"
                 (publication_error exn) restore_message))

type public_compile_profile = {
  source : string;
  pretty : string;
  compact : string;
  source_map : string;
  fingerprint : string;
  blueprint : string;
}

let json_escape s =
  let buf = Buffer.create (String.length s + 8) in
  String.iter
    (function
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.contents buf

(** Follow symlinks ([Unix.stat]) so a destination that resolves to the source
    inode is still detected as an alias. [ENOENT] means absent, therefore not
    the same file. Other [stat] failures are controlled errors. *)
let stat_for_identity path =
  try Ok (`Present (Unix.stat path)) with
  | Unix.Unix_error (Unix.ENOENT, _, _) -> Ok `Absent
  | Unix.Unix_error (error, _function_name, accessed_path) ->
      Error
        (Printf.sprintf "stat(%s): %s" accessed_path
           (Unix.error_message error))

let same_file_identity a b =
  match stat_for_identity a, stat_for_identity b with
  | Error message, _ | _, Error message -> Error message
  | Ok `Absent, _ | _, Ok `Absent -> Ok false
  | Ok (`Present sa), Ok (`Present sb) ->
      Ok (sa.Unix.st_dev = sb.Unix.st_dev && sa.Unix.st_ino = sb.Unix.st_ino)

(** Resolve a publication name as far as the filesystem permits. Existing paths
    use their real path; new destinations resolve the parent and keep the
    basename so [out] versus [./out] aliases are closed before compile. *)
let publication_identity path =
  try Unix.realpath path with
  | Unix.Unix_error (Unix.ENOENT, _, _) -> (
      let basename = Filename.basename path in
      try Filename.concat (Unix.realpath (Filename.dirname path)) basename with
      | Unix.Unix_error _ ->
          if Filename.is_relative path then Filename.concat (Sys.getcwd ()) path
          else path)

let paths_alias left right =
  if
    String.equal left right
    || String.equal (publication_identity left) (publication_identity right)
  then Ok true
  else same_file_identity left right

(** The installed five-artifact profile has six distinct filesystem roles:
    the source and five destinations. Reject every alias before parsing,
    compiling, invoking [pluc], or staging a file. *)
let reject_public_profile_aliases (profile : public_compile_profile) =
  let paths =
    [ ("source", profile.source); ("--out", profile.pretty);
      ("--compact-out", profile.compact); ("--map", profile.source_map);
      ("--fingerprint", profile.fingerprint);
      ("--blueprint", profile.blueprint) ]
  in
  let rec pairs = function
    | [] -> Ok ()
    | (left_label, left_path) :: rest ->
        let rec compare = function
          | [] -> pairs rest
          | (right_label, right_path) :: tail -> (
              match paths_alias left_path right_path with
              | Error message ->
                  Error
                    (Printf.sprintf
                       "karda compile: cannot validate %s and %s (%s)"
                       left_label right_label message)
              | Ok true ->
                  Error
                    (Printf.sprintf
                       "karda compile: %s aliases %s; source and all five outputs must be distinct"
                       right_label left_label)
              | Ok false -> compare tail)
        in
        compare rest
  in
  pairs paths

let without_compiler_chatter action =
  flush stderr;
  let saved_stderr = Unix.dup Unix.stderr in
  let null_stderr = Unix.openfile Filename.null [ Unix.O_WRONLY ] 0o600 in
  Fun.protect
    ~finally:(fun () ->
      flush stderr;
      Unix.dup2 saved_stderr Unix.stderr;
      Unix.close saved_stderr;
      Unix.close null_stderr)
    (fun () ->
      Unix.dup2 null_stderr Unix.stderr;
      action ())

let pluc_flat_encode (uplc_text : string) : (bytes, string) result =
  let module Pluc = Cabol_backend.Pluc_process in
  if String.length uplc_text > Pluc.max_input_bytes then
    Error
      (Printf.sprintf "pluc flat encode input exceeds %d-byte cap"
         Pluc.max_input_bytes)
  else
    Pluc.with_temp_files ~prefix:"karda_bp_" (fun input _output ->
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
                | Pluc.Exited 0 ->
                    Error "pluc flat encode produced empty output"
                | Pluc.Exited code ->
                    Error (Printf.sprintf "pluc flat encode exited %d" code)
                | Pluc.Signaled signal ->
                    Error
                      (Printf.sprintf
                         "pluc flat encode was killed by signal %d" signal))))

let blueprint_json ~title ~source_map_present
    (arts : Backend_artifacts.t) : (string, string) result =
  let uplc_chars = String.length arts.uplc_text in
  match pluc_flat_encode arts.uplc_text with
  | Error cause -> Error ("karda: blueprint tool phase: " ^ cause)
  | Ok flat ->
      let compiled_code = Cabol_common.Cip57.double_cbor_wrap_hex flat in
      if compiled_code = "" then
        Error "karda: blueprint tool phase: pluc flat encode produced empty compiled code"
      else
        Ok
          (Printf.sprintf
             {|{"preamble":{"title":"%s","description":"Karda CIP-57 blueprint (double-CBOR hex via pluc flat encode)","version":"%s","plutusVersion":"v3","license":"Apache-2.0","language":"%s"},"validators":[{"title":"%s","compiledCode":"%s","compiledCodeNote":"double-CBOR hex via pluc flat encode","sourceMapPresent":%s,"uplcTextChars":%d}],"definitions":{},"kardaStub":false,"buildFingerprint":"%s"}|}
             (json_escape title) Smoke.language_version Smoke.language_id
             (json_escape title) (json_escape compiled_code)
             (if source_map_present then "true" else "false")
             uplc_chars
             (json_escape arts.build_fingerprint))

let blueprint_is_real blueprint =
  try
    match Yojson.Safe.from_string blueprint with
    | `Assoc fields ->
        List.assoc_opt "kardaStub" fields = Some (`Bool false)
        && (match List.assoc_opt "validators" fields with
           | Some (`List [ `Assoc validator ]) -> (
               match List.assoc_opt "compiledCode" validator with
               | Some (`String compiled) -> compiled <> ""
               | _ -> false)
           | _ -> false)
    | _ -> false
  with Yojson.Json_error _ -> false

(** Five-destination atomic publish for the installed public compile profile.
    Delegates to {!Public_compile_publish} so the executable never
    carries a test injection control. *)
let publish_public_artifacts (files : (string * string) list) :
    (unit, string) result =
  Public_compile_publish.publish files

let parse_public_compile_args (args : string list) :
    (public_compile_profile, string) result =
  let duplicate flag = Error ("karda compile: duplicate " ^ flag) in
  let missing flag =
    Error ("karda compile: " ^ flag ^ " requires an argument")
  in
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
              "karda compile: public profile requires --family-diagnostic"
        | None, _, _, _, _, _, _ ->
            Error "karda compile: missing --source"
        | _, None, _, _, _, _, _ -> Error "karda compile: missing --out"
        | _, _, None, _, _, _, _ ->
            Error "karda compile: missing --compact-out"
        | _, _, _, None, _, _, _ -> Error "karda compile: missing --map"
        | _, _, _, _, None, _, _ ->
            Error "karda compile: missing --fingerprint"
        | _, _, _, _, _, None, _ ->
            Error "karda compile: missing --blueprint")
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
          (Printf.sprintf
             "karda compile: unknown public-profile flag %S" flag)
    | argument :: _ ->
        Error
          (Printf.sprintf
             "karda compile: unexpected public-profile argument %S"
             argument)
  in
  loop None None None None None None false args

(** Warn once from the merged policy, then run [f]. A scan error or a route
    refusal is status 1 and does not compile. *)
let finish_with_check_policy ~filename src check_cli f =
  match Surface.resolve_check_policy ~filename src check_cli with
  | Error text ->
      prerr_endline text;
      1
  | Ok (check_policy, Some message) ->
      Cabol_common.Check_policy.report check_policy;
      prerr_endline (Surface.refusal_text ~filename check_policy message);
      1
  | Ok (check_policy, None) ->
      Cabol_common.Check_policy.report check_policy;
      Surface.with_check_policy check_policy (fun () -> f check_policy)

(** Exact installed family profile: compile, validate five artifacts, then
    publish them as one transaction. Failures exit 2 with empty stdout. *)
let cmd_compile_public_profile ?requested_optimization
    ?(check_cli = Cabol_common.Check_policy.empty_cli)
    (profile : public_compile_profile) =
  match reject_public_profile_aliases profile with
  | Error message ->
      prerr_endline message;
      2
  | Ok () -> (
  match read_file profile.source with
  | Error message ->
      prerr_endline (Printf.sprintf "karda: cannot read %s: %s" profile.source message);
      2
  | Ok source ->
      if Surface.source_declares_params source then (
        prerr_endline
          "karda: public compile cannot publish a source with declared script \
           parameters: this profile accepts no --params sidecar, and the \
           unapplied audit form is not deployable (SUB-PARAM-1)";
        2)
      else
      finish_with_check_policy ~filename:profile.source source check_cli
        (fun check_policy ->
      let outcome =
        without_compiler_chatter (fun () ->
            Surface.compile_located_for_output_with ?requested_optimization ~path:profile.source
              ~output_file:profile.pretty source)
      in
      if Diagnostic.has_error outcome.diagnostics then (
        emit_machine_diagnostic outcome.diagnostics;
        2)
      else
        match outcome.artifacts with
        | None ->
            prerr_endline
              "karda: public compile produced no artifacts without Error diagnostics";
            2
        | Some artifacts -> (
            Backend_config.warn_if_not_applied ~tool:"karda compile"
              ~requested:requested_optimization outcome.artifacts;
            match
              ( artifacts.uplc_compact_text,
                artifacts.source_map_v3 )
            with
            | None, _ ->
                prerr_endline "karda: public compile produced no compact UPLC";
                2
            | _, None ->
                prerr_endline "karda: public compile produced no source map";
                2
            | Some compact, Some source_map -> (
                match
                  Source_map_v3_reader.validate_generated_text
                    ~empty_policy:Source_map_v3_reader.Require_nonempty
                    ~generated_text:artifacts.uplc_text source_map
                with
                | Error error ->
                    prerr_endline
                      (Printf.sprintf
                         "karda: public compile source map is not owning: %s"
                         (Source_map_v3_reader.error_to_string error));
                    2
                | Ok decoded when decoded.stats.located_segment_count = 0 ->
                    prerr_endline
                      "karda: public compile source map has no located segments";
                    2
                | Ok _ -> (
                match
                  blueprint_json
                    ~title:(Filename.basename profile.source)
                    ~source_map_present:true artifacts
                with
                | Error message ->
                    prerr_endline message;
                    2
                | Ok blueprint when not (blueprint_is_real blueprint) ->
                    prerr_endline
                      "karda: public compile requires a non-stub CIP-57 blueprint";
                    2
                | Ok blueprint -> (
                    match
                      publish_public_artifacts
                        [ (profile.pretty, artifacts.uplc_text);
                          (profile.compact, compact);
                          (profile.source_map,
                           Cabol_common.Check_policy.annotate_json source_map
                             check_policy);
                          (profile.fingerprint, artifacts.build_fingerprint);
                          (profile.blueprint,
                           Cabol_common.Check_policy.annotate_json blueprint
                             check_policy)
                        ]
                    with
                    | Ok () ->
                        (* Lane 90 r33 (review r30 B4.5): the public
                           profile carries the Karda compile warnings
                           too (e.g. KARD-W001), exactly as the default
                           route prints them on success. Backend
                           chatter stays suppressed here, as before:
                           only KARD- diagnostics print. *)
                        print_diagnostics
                          (List.filter
                             (fun (d : Diagnostic.t) ->
                               String.starts_with ~prefix:"KARD-"
                                 d.Diagnostic.code)
                             outcome.diagnostics);
                        0
                    | Error message ->
                        prerr_endline message;
                        2))))))

let cmd_version () =
  print_endline version_string;
  0

(** Parse + compile a source file to a [compile_outcome]. A parse error prints
    the located message and returns [None]. *)
let parse_and_compile ~(path : string)
    ?fc01_specialization ?fc05_specialization (src : string) :
    Compile.compile_outcome option =
  (* Canonical Syntax dispatch is owned by [Surface.compile_auto]. *)
  try
    Some
      (Surface.compile_auto ~path ?fc01_specialization ?fc05_specialization
         src)
  with
  | Invalid_argument msg ->
      prerr_endline msg;
      None

(** Lane 90 r39 (review r38 N1): retired compile flags refuse. The
    older-route specializations and deployment sidecars are retired
    (ADDENDUM 12): [Surface.compile_auto] ignores them, so accepting them
    would silently drop user input — even a malformed sidecar. Any presence
    refuses with the located KARD-E2420 and no artifact; the same source
    compiles cleanly without the flags (no artifact ever depended on them:
    lane 90 r21 byte-identity probes). Runs after the migration gate, so a
    retired source keeps its KARD-SURFACE-RETIRED refusal. *)
let retired_compile_flag_refusal ~path
    (requested_flagship : string option)
    (params_sidecar : (string * string) option)
    (fc01_specialization : Fc01_live.specialization option)
    (fc05_specialization : Fc05_live.specialization option) :
    Diagnostic.t option =
  (* Only locked-owned sources reach this refusal: a retired source keeps
     its KARD-SURFACE-RETIRED refusal (some retired sources pass
     [Migration.detect] and are caught by route ownership instead). *)
  let at : Diagnostic.loc =
    { filename = path; line_start = 1; line_end = 1; col_start = 1;
      col_end = 1 }
  in
  let refuse flag_note =
    Diagnostic.error ~code:"KARD-E2420" ~language_id:"karda"
      ~origin:Diagnostic.Parser ~primary:at
      ~message:
        (Printf.sprintf
           "karda compile: %s is retired on the locked surface: the flag has \
            no effect on any route, so it is refused rather than ignored; \
            compile the same source without it" flag_note)
      ()
  in
  match requested_flagship with
  | Some flagship -> Some (refuse (Printf.sprintf "--flagship %s" flagship))
  | None -> (
      match fc05_specialization with
      | Some _ ->
          Some
            (refuse
               "--flagship fc05 --beneficiary/--custodian/--minimum/--deadline")
      | None -> (
          match fc01_specialization with
          | Some _ ->
              Some (refuse "--beneficiary/--minimum/--deadline")
          | None -> (
              match params_sidecar with
              | Some _ -> Some (refuse "--params <sidecar>")
              | None -> None)))

(** [karda compile FILE] — parse → residual compile → write UPLC (stdout or
    [-o]). The residual's accept/reject outcome is decided on-chain by the
    fold; the host only reads row lovelace amounts. A parse error prints a
    located message and exits non-zero. *)
let cmd_compile ?requested_optimization ?(requested_flagship : string option)
    ?(params_sidecar : (string * string) option)
    ?(check_cli = Cabol_common.Check_policy.empty_cli)
    (path : string) (out_opt : string option)
    (map_output : string option)
    (fc01_specialization : Fc01_live.specialization option)
    (fc05_specialization : Fc05_live.specialization option)
    ~family_diagnostic : int =
  match read_file path with
  | Error message -> unreadable_file path message
  | Ok src -> (
  (* Migration must run before Surface so tabular dialect keeps KARD-E1008
     rather than a later canonical-parse diagnostic. FC05 near-miss ownership
     is structural inside Surface (classifier → Fc05_live once); no separate
     Fc05_live preflight here. *)
  match Migration.detect src with
  | Some hit ->
      (* [Migration.located ~path] is the same formatting the unflagged route
         gets from Surface.compile_auto, so the diagnostic names the source
         file rather than dropping it. *)
      prerr_endline (Migration.located ~path hit);
      1
  | None -> (
  match
    (if Locked_surface.owns src then
       retired_compile_flag_refusal ~path requested_flagship params_sidecar
         fc01_specialization fc05_specialization
     else None)
  with
  | Some diag ->
      if family_diagnostic then emit_machine_diagnostic [diag]
      else print_diagnostics [diag];
      1
  | None ->
  finish_with_check_policy ~filename:path src check_cli (fun check_policy ->
  (* GEN-8: --flagship always dispatches compile_auto. The retired
     factory PKH/int flags never reach the lowerer (N1 refuses them
     above). Library [compile_auto ~fc05_specialization] stays probe-only
     on FC01/FC03. *)
  let compile_for_cli () =
    Surface.compile_auto_with ?requested_optimization ~path ?fc01_specialization
      ?fc05_specialization ?params_sidecar src
  in
  (* Lane 90 r39 (review r38 N1): the retired flags never reach this
     point — [retired_compile_flag_refusal] above refuses them with
     KARD-E2420 before the lowerer runs. *)
  match
    (try Some (compile_for_cli ()) with
     | Invalid_argument msg ->
         prerr_endline msg;
         None)
  with
  | None -> 1
  | Some out ->
    if Diagnostic.has_error out.diagnostics then begin
      if family_diagnostic then (
        emit_machine_diagnostic out.diagnostics;
        1)
      else (
        print_diagnostics out.diagnostics;
        1)
    end
    else
      match out.artifacts with
      | None ->
          prerr_endline
            "karda: compile produced no artifacts without Error diagnostics \
             (internal)";
          print_diagnostics out.diagnostics;
          1
      | Some a ->
          Backend_config.warn_if_not_applied ~tool:"karda compile"
            ~requested:requested_optimization out.artifacts;
          let uplc_path =
            match out_opt with Some p -> Some p | None -> None
          in
          (match map_output, a.source_map_v3 with
           | Some _, None ->
               prerr_endline
                 "karda compile: --map-output requested but artifact has no source map";
               1
           | Some map_path, Some source_map ->
               (match uplc_path with
                | None ->
                    prerr_endline "karda compile: --map-output requires -o";
                    1
                | Some uplc_path ->
                    (match
                       write_compile_outputs ~uplc_path ~map_path
                         ~uplc_text:a.uplc_text
                         ~source_map:
                           (Cabol_common.Check_policy.annotate_json source_map
                              check_policy)
                     with
                     | Error message ->
                         prerr_endline message;
                         1
                     | Ok () ->
                         Printf.printf "stamp=%s ok\n"
                           (Cabol_backend.Backend_artifacts.cli_stamp_of_option
                              a.residual_mode);
                         print_diagnostics out.diagnostics;
                         0))
           | None, _ ->
               write_uplc ~path_opt:uplc_path a.uplc_text;
               Printf.printf "stamp=%s ok\n"
                 (Cabol_backend.Backend_artifacts.cli_stamp_of_option
                    a.residual_mode);
               print_diagnostics out.diagnostics;
               0))))

(** [karda check FILE] — parse + compile; diagnostics only (no UPLC emit). *)
let cmd_check (path : string) ~family_diagnostic : int =
  match read_file path with
  | Error message -> unreadable_file path message
  | Ok src -> (
      match Migration.detect src with
      | Some hit ->
          (* Same located rendering as [cmd_compile]: never silent. The
             family-diagnostic primary uses the hit's own line/column. *)
          if family_diagnostic then
            emit_machine_diagnostic
              [ Diagnostic.error ~code:"KARD-E1008"
                  ~message:(Migration.located ~path hit)
                  ~language_id:"karda" ~origin:Diagnostic.Parser
                  ~primary:
                    { filename = path;
                      line_start = hit.line; line_end = hit.line;
                      col_start = hit.column; col_end = hit.column }
                  () ]
          else prerr_endline (Migration.located ~path hit);
          1
      | None ->
          match parse_and_compile ~path src with
          | None -> 1
          | Some out ->
              if Diagnostic.has_error out.diagnostics then (
                if family_diagnostic then (
                  emit_machine_diagnostic out.diagnostics;
                  1)
                else (
                  print_diagnostics out.diagnostics;
                  1))
              else
                match out.artifacts with
                | None ->
                    prerr_endline
                      "karda check: compile produced no artifacts without Error \
                       diagnostics (internal)";
                    1
                | Some _ ->
                    print_endline (Printf.sprintf "ok: %s" path);
                    (* Warnings (e.g. the KRD-29 BE-PARAM-AUDIT
                       not-deployable warning on a declared parameter block)
                       are honest output, not silence material. Errors never
                       reach here. *)
                    print_diagnostics out.diagnostics;
                    0)

(** [karda eval FILE] — compile, then evaluate with a teaching ScriptContext
    fixture selected for the route.  Dummy [Unit] is never treated as a
    business decision.  When no fixture applies, prints
    [[RESIDUAL-SC:NO-BUSINESS-DECISION]] and exits [3].

    Exit codes: [0] accept under the teaching fixture, [1] reject or compile
    error, [3] unsupported / no truthful fixture. *)
let cmd_eval (path : string) : int =
  match read_file path with
  | Error message -> unreadable_file path message
  | Ok src ->
  (* KRD-29 honesty: the teaching-fixture evaluator cannot value declared
     script parameters (there is no sidecar input), and the unapplied audit
     form establishes no business decision. *)
  if Surface.source_declares_params src then begin
    prerr_endline
      "karda eval: the source declares script parameters (params:`...); \
       parameters are valued only by a deployment sidecar at compile time \
       (karda compile --params <sidecar.json>), so eval refuses (exit 3)";
    3
  end
  else
  match parse_and_compile ~path src with
  | None -> 1
  | Some out ->
    (* Lane 90 r35 (nonblocking N1): eval and cost print the compile
       warnings too (e.g. KARD-W001) — running a program never clears
       an unconditional-accept warning. Backend chatter stays
       suppressed, as on the public route: only KARD- warnings print. *)
    print_diagnostics
      (List.filter
         (fun (d : Diagnostic.t) ->
           d.Diagnostic.severity = Diagnostic.Warning
           && String.starts_with ~prefix:"KARD-" d.Diagnostic.code)
         out.diagnostics);
    if Diagnostic.has_error out.diagnostics then begin
      1
    end
    else
      match out.artifacts with
      | None ->
          prerr_endline
            "karda eval: compile produced no artifacts without Error \
             diagnostics (internal)";
          1
      | Some a ->
          let route = Karda_cli_honesty.classify_route ~dir:(Filename.dirname path) src in
          (match route with
           | Karda_cli_honesty.Unsupported reason ->
               prerr_endline
                 (Printf.sprintf "karda eval: %s"
                    (Karda_cli_honesty.honesty_stamp route));
               prerr_endline reason;
               3
           | route ->
               let ev = Karda_cli_honesty.evaluate_artifact route a in
               (match ev with
                | Eval_reference.Failure "error term" ->
                    (* RT-K1: never a bare Failure("error term"). A residual
                       that hit `error` under the teaching fixture means the
                       fixture does not fit the program's business decision;
                       refuse with the exit-3 machinery instead of printing
                       the opaque constructor. *)
                    prerr_endline
                      "karda eval: the residual hit `error` under the \
                       teaching fixture; the fixture does not establish this \
                       program's business decision, so eval refuses (exit 3) \
                       instead of reporting an opaque failure";
                    3
                | _ ->
                    Printf.printf "eval: fixture=%s (%s)\n"
                      (Karda_cli_honesty.honesty_stamp route)
                      (Eval_reference.string_of_outcome ev);
                    if Eval_reference.is_unit_success ev then 0
                    else if Eval_reference.is_unsupported ev then begin
                      prerr_endline
                        "karda eval: the reference evaluator does not cover this \
                         residual (unsupported); exit 3";
                      3
                    end
                    else 1))

(** [karda cost FILE] — compile, then measure ledger cost via
    [pluc --costs-stdout] using the same teaching fixture as [eval]. *)
let cmd_cost (path : string) : int =
  match read_file path with
  | Error message -> unreadable_file path message
  | Ok src ->
  (* KRD-29 honesty, as [cmd_eval]: no sidecar input, no valued parameters,
     no truthful cost. *)
  if Surface.source_declares_params src then begin
    prerr_endline
      "karda cost: the source declares script parameters (params:`...); \
       parameters are valued only by a deployment sidecar at compile time \
       (karda compile --params <sidecar.json>), so cost refuses (exit 3)";
    3
  end
  else
  match parse_and_compile ~path src with
  | None -> 1
  | Some out ->
    (* Lane 90 r35 (nonblocking N1): cost and eval print the compile
       warnings too (e.g. KARD-W001) — running a program never clears
       an unconditional-accept warning. Backend chatter stays
       suppressed, as on the public route: only KARD- warnings print. *)
    print_diagnostics
      (List.filter
         (fun (d : Diagnostic.t) ->
           d.Diagnostic.severity = Diagnostic.Warning
           && String.starts_with ~prefix:"KARD-" d.Diagnostic.code)
         out.diagnostics);
    if Diagnostic.has_error out.diagnostics then begin
      1
    end
    else
      match out.artifacts with
      | None ->
          prerr_endline
            "karda cost: compile produced no artifacts without Error \
             diagnostics (internal)";
          1
      | Some a ->
          let route = Karda_cli_honesty.classify_route ~dir:(Filename.dirname path) src in
          (match route with
           | Karda_cli_honesty.Unsupported reason ->
               prerr_endline
                 (Printf.sprintf "karda cost: %s"
                    (Karda_cli_honesty.honesty_stamp route));
               prerr_endline reason;
               3
           | route ->
          if not (Array_core.pluc_on_path ()) then begin
            prerr_endline "karda cost: pluc not on PATH";
            3
          end
          else
            (match Karda_cli_honesty.pluc_apply route with
             | None ->
                 prerr_endline "karda cost: no teaching fixture apply argument";
                 3
             | Some apply ->
                 (match Array_core.pluc_cost_of_uplc ~apply a.uplc_text with
                  | Error msg -> prerr_endline msg; 1
                  | Ok cost ->
                      Printf.printf "cost: fixture=%s %s\n"
                        (Karda_cli_honesty.honesty_stamp route)
                        (Array_core.string_of_pluc_cost cost);
                      0)))

(** GEN-9: [plan] / [audit-normalize] without [--flagship] compile through
    [compile_auto] and print a short general plan. [--flagship] remains the
    catalog overlay and still uses {!Karda_tooling}.

    Pre-campaign drift repair: GEN-9 replaced the tooling runner's named
    refusals with a bare usage line, breaking the pinned parser-error
    contract (test_tooling_cli test_parser_errors). Both plan modes
    diagnose identically again. *)
let parse_general_tooling_file command args =
  match args with
  | [] -> Error (Printf.sprintf "karda %s: missing FILE" command)
  | [ file ] when String.length file > 0 && file.[0] <> '-' -> Ok file
  | _ ->
      Error
        (Printf.sprintf
           "karda %s: multiple FILE arguments are not allowed" command)

let cmd_general_plan command path =
  match read_file path with
  | Error message -> unreadable_file path message
  | Ok src -> (
      match Migration.detect src with
      | Some hit ->
          prerr_endline (Migration.located ~path hit);
          1
      | None -> (
          match parse_and_compile ~path src with
          | None -> 1
          | Some out ->
              if Diagnostic.has_error out.diagnostics then (
                print_diagnostics out.diagnostics;
                1)
              else
                match out.artifacts with
                | None ->
                    prerr_endline
                      (Printf.sprintf
                         "karda %s: compile produced no artifacts without Error \
                          diagnostics (internal)"
                         command);
                    print_diagnostics out.diagnostics;
                    1
                | Some a ->
                    let stamp =
                      Cabol_backend.Backend_artifacts.cli_stamp_of_option
                        a.residual_mode
                    in
                    Printf.printf "file=%s\nroute=general\nstamp=%s\n" path stamp;
                    print_diagnostics out.diagnostics;
                    0))

(** Parse the original no-flag [compile] grammar byte-for-byte, adapting only
    the successful result with no FC05 specialization.
    artifact honesty stamp ([residual], the default, or [fixture-residual])
    for the vector route; it is the CLI counterpart of the source-level
    [MODE ...] directive and refuses on disagreement with it. *)
let parse_legacy_compile_args (args : string list) :
    (string * string option * string option * Fc01_live.specialization option *
     Fc05_live.specialization option * string option,
     string) result =
  let parse_z flag value =
    try Ok (Z.of_string value) with
    | _ -> Error (Printf.sprintf "karda compile: %s expects an integer, got %S"
                    flag value)
  in
  let missing_value flag =
    Error (Printf.sprintf "karda compile: %s requires an argument" flag)
  in
  (* Same guard the newer parsers apply: a flag-looking token is a missing
     value, not a path (DEF-J-04: the legacy [-o] used to swallow it). *)
  let is_flag value = String.length value > 0 && value.[0] = '-' in
  let rec loop path out map_output beneficiary minimum deadline sidecar = function
    | [] ->
        (match path with
         | None -> Error "karda compile: missing FILE"
         | Some p ->
             (match
                validate_optional_map_output_paths ~source:p ~uplc_output:out
                  ~map_output
              with
              | Error _ as error -> error
              | Ok () ->
                  (match beneficiary, minimum, deadline with
                   | None, None, None -> Ok (p, out, map_output, None, None, sidecar)
                   | Some beneficiary, Some minimum, Some deadline ->
                       if beneficiary = "" then
                         Error "karda compile: --beneficiary requires a nonempty PKH"
                       else
                         Ok (p, out, map_output,
                             Some { Fc01_live.beneficiary =
                                       Cabol_kernel.Types.Pub_key_hash.of_string beneficiary;
                                   minimum; deadline }, None, sidecar)
                   | _ ->
                       Error
                         "karda compile: --beneficiary, --minimum, and --deadline \
                          must be supplied together")))
    | "-o" :: out_path :: rest ->
        if is_flag out_path then missing_value "-o"
        else if out <> None then Error "karda compile: duplicate -o"
        else
          loop path (Some out_path) map_output beneficiary minimum deadline
            sidecar rest
    | "-o" :: [] -> Error "karda compile: -o requires an argument"
    | "--map-output" :: [] -> missing_value "--map-output"
    | "--map-output" :: value :: rest ->
        if String.length value > 0 && value.[0] = '-' then
          missing_value "--map-output"
        else if map_output <> None then
          Error "karda compile: duplicate --map-output"
        else
          loop path out (Some value) beneficiary minimum deadline sidecar
            rest
    | "--params" :: [] -> missing_value "--params"
    | "--params" :: value :: rest ->
        if String.length value > 0 && value.[0] = '-' then
          missing_value "--params"
        else if sidecar <> None then Error "karda compile: duplicate --params"
        else if value = "" then
          Error "karda compile: --params requires a nonempty path"
        else loop path out map_output beneficiary minimum deadline (Some value) rest
    | "--beneficiary" :: [] -> missing_value "--beneficiary"
    | "--beneficiary" :: value :: rest ->
        if String.length value >= 2 && String.sub value 0 2 = "--" then
          missing_value "--beneficiary"
        else if beneficiary <> None then
          Error "karda compile: duplicate --beneficiary"
        else
          loop path out map_output (Some value) minimum deadline sidecar
            rest
    | "--minimum" :: [] -> missing_value "--minimum"
    | "--minimum" :: value :: rest ->
        if String.length value >= 2 && String.sub value 0 2 = "--" then
          missing_value "--minimum"
        else if minimum <> None then Error "karda compile: duplicate --minimum"
        else
          (match parse_z "--minimum" value with
           | Error _ as error -> error
           | Ok value ->
               loop path out map_output beneficiary (Some value) deadline
                 sidecar rest)
    | "--deadline" :: [] -> missing_value "--deadline"
    | "--deadline" :: value :: rest ->
        if String.length value >= 2 && String.sub value 0 2 = "--" then
          missing_value "--deadline"
        else if deadline <> None then Error "karda compile: duplicate --deadline"
        else
          (match parse_z "--deadline" value with
           | Error _ as error -> error
           | Ok value ->
               loop path out map_output beneficiary minimum (Some value)
                 sidecar rest)
    | flag :: _ when String.length flag > 0 && flag.[0] = '-' ->
        Error (Printf.sprintf "karda compile: unknown flag %S" flag)
    | file :: rest ->
        if path <> None then Error "karda compile: unexpected extra argument"
        else
          loop (Some file) out map_output beneficiary minimum deadline
            sidecar rest
  in
  loop None None None None None None None args

(** Parse the [--flagship] compile grammar. Called only when the exact
    [--flagship] token is present. Compile always uses public
    [compile_auto] (GEN-8): [--flagship] is not a second lowerer.
    Factory PKH/int flags are an optional overlay passed into
    [compile_auto]; they do not force Fc05_live ownership. All four
    absent or all four present both compile via [compile_auto]. A
    partial overlay still fail-closes. Integer values stay
    arbitrary-precision until [Fc05_live] validates their semantic
    domain. *)
let parse_fc05_compile_args (args : string list) :
    (string * string option * string option * Fc01_live.specialization option *
     Fc05_live.specialization option * string option, string) result =
  let parse_z flag value =
    try Ok (Z.of_string value) with
    | _ -> Error (Printf.sprintf "karda compile: %s expects an integer, got %S"
                    flag value)
  in
  let is_flag value = String.length value > 0 && value.[0] = '-' in
  let is_integer value =
    try ignore (Z.of_string value); true with _ -> false
  in
  let missing_value flag =
    Error (Printf.sprintf "karda compile: %s requires an argument" flag)
  in
  let rec loop path out map_output flagship beneficiary custodian minimum deadline = function
    | [] ->
        (match path with
         | None -> Error "karda compile: missing FILE"
         | Some p ->
             (match
                validate_optional_map_output_paths ~source:p ~uplc_output:out
                  ~map_output
              with
              | Error _ as error -> error
              | Ok () ->
                  if not flagship then
                    Error "karda compile: --flagship fc05 is required"
                  else
                    match beneficiary, custodian, minimum, deadline with
                    | None, None, None, None ->
                        (* Optional overlay: --flagship fc05 without factory
                           flags compiles via Surface.compile_auto. The source
                           owns the policy. *)
                        Ok (p, out, map_output, None, None, None)
                    | Some beneficiary, Some custodian, Some minimum, Some deadline ->
                        (* GEN-8: still compile_auto. The specialization is an
                           overlay used only when the source itself classifies
                           as FC05; it must not steal a GEN-1 signer+paid
                           source. *)
                        if beneficiary = "" then
                          Error "karda compile: --beneficiary requires a nonempty PKH"
                        else if custodian = "" then
                          Error "karda compile: --custodian requires a nonempty PKH"
                        else
                          Ok (p, out, map_output, None,
                              Some { Fc05_live.beneficiary =
                                        Cabol_kernel.Types.Pub_key_hash.of_string beneficiary;
                                    custodian =
                                      Cabol_kernel.Types.Pub_key_hash.of_string custodian;
                                    minimum; deadline }, None)
                    | _ ->
                        Error
                          "karda compile: --flagship fc05 requires --beneficiary, \
                           --custodian, --minimum, and --deadline"))
    | "-o" :: out_path :: rest ->
        if is_flag out_path then missing_value "-o"
        else if out <> None then Error "karda compile: duplicate -o"
        else loop path (Some out_path) map_output flagship beneficiary custodian minimum deadline rest
    | "-o" :: [] -> Error "karda compile: -o requires an argument"
    | "--map-output" :: [] -> missing_value "--map-output"
    | "--map-output" :: value :: rest ->
        if is_flag value then missing_value "--map-output"
        else if map_output <> None then Error "karda compile: duplicate --map-output"
        else loop path out (Some value) flagship beneficiary custodian minimum deadline rest
    | "--params" :: _ ->
        Error
          "karda compile: --params is not accepted with --flagship fc05; the \
           flagship overlay route cannot carry a deployment sidecar"
    | "--flagship" :: [] -> missing_value "--flagship"
    | "--flagship" :: value :: rest ->
        if is_flag value then missing_value "--flagship"
        else if flagship then Error "karda compile: duplicate --flagship"
        else if value = "fc01" then
          Error
            "karda compile: --flagship fc01 is not accepted; omit --flagship for the compatible FC01 form"
        else if value <> "fc05" then
          Error
            (Printf.sprintf "karda compile: unknown flagship %S (expected fc05)" value)
        else loop path out map_output true beneficiary custodian minimum deadline rest
    | "--beneficiary" :: [] -> missing_value "--beneficiary"
    | "--beneficiary" :: value :: rest ->
        if is_flag value then
          missing_value "--beneficiary"
        else if beneficiary <> None then
          Error "karda compile: duplicate --beneficiary"
        else loop path out map_output flagship (Some value) custodian minimum deadline rest
    | "--custodian" :: [] -> missing_value "--custodian"
    | "--custodian" :: value :: rest ->
        if is_flag value then
          missing_value "--custodian"
        else if custodian <> None then
          Error "karda compile: duplicate --custodian"
        else loop path out map_output flagship beneficiary (Some value) minimum deadline rest
    | "--minimum" :: [] -> missing_value "--minimum"
    | "--minimum" :: value :: rest ->
        if is_flag value && not (is_integer value) then
          missing_value "--minimum"
        else if minimum <> None then Error "karda compile: duplicate --minimum"
        else
          (match parse_z "--minimum" value with
           | Error _ as error -> error
           | Ok value -> loop path out map_output flagship beneficiary custodian (Some value) deadline rest)
    | "--deadline" :: [] -> missing_value "--deadline"
    | "--deadline" :: value :: rest ->
        if is_flag value && not (is_integer value) then
          missing_value "--deadline"
        else if deadline <> None then Error "karda compile: duplicate --deadline"
        else
          (match parse_z "--deadline" value with
           | Error _ as error -> error
           | Ok value -> loop path out map_output flagship beneficiary custodian minimum (Some value) rest)
    | flag :: _ when String.length flag > 0 && flag.[0] = '-' ->
        Error (Printf.sprintf "karda compile: unknown flag %S" flag)
    | file :: rest ->
        if path <> None then Error "karda compile: unexpected extra argument"
        else loop (Some file) out map_output flagship beneficiary custodian minimum deadline rest
  in
  loop None None None false None None None None args

let has_effective_flagship_option (args : string list) : bool =
  let rec scan = function
    | [] -> false
    | "--flagship" :: _ -> true
    | ( "-o" | "--map-output" | "--beneficiary" | "--minimum" | "--deadline"
      | "--custodian" | "--params" ) :: [] -> false
    | ( "-o" | "--map-output" | "--beneficiary" | "--minimum" | "--deadline"
      | "--custodian" | "--params" ) :: _ :: rest ->
        scan rest
    | _ :: rest -> scan rest
  in
  scan args

let parse_compile_args (args : string list) :
    (string * string option * string option * Fc01_live.specialization option *
     Fc05_live.specialization option * string option,
     string) result =
  if has_effective_flagship_option args then
    parse_fc05_compile_args args
  else
    parse_legacy_compile_args args

let run_midnight_cli args =
  Cabol_midnight_frontend.Frontend_cli.run
    ~bounded_source:{ claims_source = Midnight_vector_check.claims_source;
                      check_source = Midnight_vector_check.check_source }
    ~composition_source:{ claims_source = Midnight_map_check.claims_composition_source;
                          check_source = Midnight_map_check.check_composition_source }
    ~map_source:{ claims_source = Midnight_map_check.claims_source;
                  check_source = Midnight_map_check.check_source }
    ~privacy_source:{ claims_source = Midnight_privacy_check.claims_source;
                      check_source = Midnight_privacy_check.check_source }
    ~check_source:Midnight_frontend.check_source args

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
  | _ :: (("compile" | "check") as command) :: rest
    when Cabol_midnight_frontend.Frontend_cli.selected
           ~claims_source:(fun ~filename ~source ->
             Midnight_map_check.claims_source ~filename ~source
             || Midnight_vector_check.claims_source ~filename ~source
             || Midnight_privacy_check.claims_source ~filename ~source
             || Midnight_frontend.claims_source ~filename ~source) (command :: rest) ->
      run_midnight_cli (command :: rest)
  | _ :: "compile" :: rest -> (
      match
        Cabol_common.Check_policy.consume_compile ~tool:"karda compile"
          ~legacy_values:
            [ "-o"; "--map-output"; "--params"; "--beneficiary";
              "--custodian"; "--minimum"; "--deadline"; "--flagship" ]
          rest
      with
      | Error status -> status
      | Ok (check_cli, rest) ->
      match
        Backend_config.parse_optimization_flags ~tool:"karda compile"
          ~legacy_values:
            [ "-o"; "--map-output"; "--params"; "--beneficiary";
              "--custodian"; "--minimum"; "--deadline"; "--flagship" ]
          rest
      with
      | Error status -> status
      | Ok (requested_optimization, rest) ->
      if List.mem "--source" rest then (
        match parse_public_compile_args rest with
        | Error message ->
            prerr_endline message;
            2
        | Ok profile ->
            cmd_compile_public_profile ?requested_optimization ~check_cli
              profile)
      else (
        let family_diagnostic = List.mem "--family-diagnostic" rest in
        let rest =
          List.filter (fun token -> token <> "--family-diagnostic") rest
        in
        match parse_compile_args rest with
        | Error msg ->
            prerr_endline msg;
            1
        | Ok
            ( path,
              out_opt,
              map_output,
              fc01_specialization,
              fc05_specialization,
              params_sidecar ) ->
            let rec find_flagship = function
              | "--flagship" :: value :: _ -> Some value
              | _ :: rest -> find_flagship rest
              | [] -> None
            in
            let requested_flagship =
              find_flagship (List.filter (fun t -> t <> "--family-diagnostic") rest)
            in
            (match params_sidecar with
             | None ->
                 cmd_compile ?requested_optimization ?requested_flagship ~check_cli
                   path out_opt map_output fc01_specialization fc05_specialization
                     ~family_diagnostic
             | Some sidecar_path ->
                 (* Lane 90 r39 (review r38 N1): the retired flag's
                    presence refuses before the sidecar is touched. A
                    locked-owned source refuses KARD-E2420 without reading
                    (let alone parsing) the sidecar, so even an unreadable
                    path refuses located; any other source keeps the
                    existing flow. *)
                 (match read_file path with
                  | Error message -> unreadable_file path message
                  | Ok src when Locked_surface.owns src -> (
                      match
                        retired_compile_flag_refusal ~path None
                          (Some ("--params", ""))
                          None None
                      with
                      | Some diag ->
                          if family_diagnostic then
                            emit_machine_diagnostic [diag]
                          else print_diagnostics [diag];
                          1
                      | None -> assert false)
                  | Ok _ -> (
                      match read_file sidecar_path with
                      | Error message ->
                          prerr_endline
                            (Printf.sprintf
                               "karda compile: cannot read --params %S: %s"
                               sidecar_path message);
                          1
                      | Ok sidecar_text ->
                          cmd_compile ?requested_optimization
                            ?requested_flagship ~check_cli path out_opt
                            map_output fc01_specialization
                            fc05_specialization
                            ~params_sidecar:(sidecar_path, sidecar_text)
                            ~family_diagnostic)))))
  | _ :: "check" :: "--family-diagnostic" :: path :: [] ->
      cmd_check path ~family_diagnostic:true
  | _ :: "check" :: path :: [] -> cmd_check path ~family_diagnostic:false
  | _ :: "check" :: _ ->
      prerr_endline "Usage: karda check FILE";
      1
  | _ :: "eval" :: path :: [] -> cmd_eval path
  | _ :: "eval" :: _ ->
      prerr_endline "Usage: karda eval FILE";
      1
  | _ :: "cost" :: path :: [] -> cmd_cost path
  | _ :: "cost" :: _ ->
      prerr_endline "Usage: karda cost FILE";
      1
  | _ :: "plan" :: rest ->
      if List.mem "--flagship" rest then
        Karda_tooling.run Karda_tooling.Plan rest
      else (
        match parse_general_tooling_file "plan" rest with
        | Error msg ->
            prerr_endline msg;
            1
        | Ok path -> cmd_general_plan "plan" path)
  | _ :: "audit-normalize" :: rest ->
      if List.mem "--flagship" rest then
        Karda_tooling.run Karda_tooling.Audit_normalize rest
      else (
        match parse_general_tooling_file "audit-normalize" rest with
        | Error msg ->
            prerr_endline msg;
            1
        | Ok path -> cmd_general_plan "audit-normalize" path)
  | _ :: other :: _ ->
      prerr_endline (Printf.sprintf "karda: unknown command %S" other);
      usage ();
      1

let () = exit (main ())
