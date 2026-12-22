(** Karda CLI: pure K3/K4 source -> Plutus V3 UPLC through [Cardano_ir].

    [compile] runs {!Karda.compile_source}; [check] runs the checker only;
    Midnight sources route to the Midnight offline check frontend. *)

open Cabol_karda
open Cabol_backend

module CP = Cabol_common.Check_policy
module Test_cli = Cabol_testing.Test_cli
module Test_spec = Cabol_testing.Test_spec

(* Wave P0: diagnostics render with source excerpts when the
   primary file can be read; otherwise the plain header. *)
let diag_source_cache : (string, string option) Hashtbl.t =
  Hashtbl.create 4

let diag_source_of_file filename =
  match Hashtbl.find_opt diag_source_cache filename with
  | Some s -> s
  | None ->
      let s =
        try
          let ic = open_in_bin filename in
          Fun.protect
            ~finally:(fun () -> close_in_noerr ic)
            (fun () ->
              Some (really_input_string ic (in_channel_length ic)))
        with _ -> None
      in
      Hashtbl.replace diag_source_cache filename s;
      s

let print_diagnostics ?source diags =
  List.iter
    (fun d ->
      let source =
        match source with
        | Some _ -> source
        | None -> (
            match (d : Diagnostic.t).primary with
            | Some p -> diag_source_of_file p.Diagnostic.filename
            | None -> None)
      in
      prerr_endline (Diagnostic.render_with_source ?source d))
    diags

let emit_machine_diagnostic diags =
  if Family_diagnostic_emit.emit_failure ~empty_stdout:true diags then ()
  else print_diagnostics diags

(** [--target] config for the compile routes (see pascard). *)
let config_of_target = function
  | None -> None
  | Some target ->
      Some
        { (Backend_config.default ()) with
          target;
          entry_mode =
            (if Backend_config.is_uplcrane_target target then
               Backend_config.Main_zero
             else Backend_config.Validator_v3) }

let target_of_config = function
  | Some (c : Backend_config.t) -> c.target
  | None -> Backend_config.Cardano_uplc_v3

(** Resolve the command-line check classes (no Karda source directives
    feed this merge). Reports each class left off, exactly as
    PasCard/AdaBasic do. Returns the policy to record in the source
    map / blueprint and, only when the user named a class flag, the
    policy handed to the backend — an unflagged compile keeps the
    backend's default preamble bytes. *)
let resolve_check_policy check_cli =
  let policy = CP.merge ~cli:check_cli ~source:[] in
  if CP.cli_requested check_cli then CP.report policy;
  let cabol_checks =
    if CP.cli_requested check_cli then Some policy else None
  in
  (policy, cabol_checks)

let version_string =
  Printf.sprintf "karda %s (language_id=%s)" Karda.language_version
    Karda.language_id

let usage () =
  prerr_endline
    "Usage:\n\
    \  karda version\n\
    \  karda compile --family-diagnostic --source SRC --out PRETTY\n\
    \    --compact-out COMPACT --map MAP --fingerprint FP --blueprint BP\n\
    \    [-O LEVEL]\n\
    \  karda compile FILE [-o OUT.uplc] [--map-output FILE]\n\
    \    [-O LEVEL | --no-optimize] [--params SIDECAR.json]\n\
    \    [--lenient-lengths] [--unchecked=CLASS[,CLASS...] | --checked=CLASS|all]\n\
    \  (no -O and no --no-optimize compiles at O3; -O LEVEL is 0..3;\n\
    \   --params binds the deployment sidecar, SUB-PARAM-1; --lenient-lengths\n\
    \   skips the FAM-2 byte-length assertions; --unchecked turns run-time\n\
    \   check classes off (ledger-context, fault-guards, purpose,\n\
    \   payload-shape, purpose-tag, scriptinfo-payload, txinfo-arity,\n\
    \   txoutref-walk, field-kinds) and --checked turns them back on,\n\
    \   beating --unchecked; the two are independent of --lenient-lengths)\n\
    \  karda blaster [FLAGS] FILE.karda -o OUT_DIR\n\
    \  karda check FILE\n\
    \  (--map-output requires -o and a distinct output path)\n\
    \  karda midnight ...   (Midnight offline check routes)\n\
    \  karda help"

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

let write_compile_outputs ~exact_uplc ~uplc_path ~map_path ~uplc_text
    ~source_map =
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
        (* Preserve the established [-o] newline behavior for UPLC text.
           Raw Flat bytes are exact (no trailing newline), as is the
           source-map backend artifact. *)
        (if exact_uplc then write_exact ~path:uplc_path_tmp uplc_text
         else write_text ~path:uplc_path_tmp uplc_text);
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
             (json_escape title) Karda.language_version Karda.language_id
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

(** Exact installed family profile: compile, validate five artifacts, then
    publish them as one transaction. Failures exit 2 with empty stdout. *)
let cmd_compile_public_profile ?requested_optimization ?config
    ?(check_cli = CP.empty_cli) (profile : public_compile_profile) =
  let policy, cabol_checks = resolve_check_policy check_cli in
  match reject_public_profile_aliases profile with
  | Error message ->
      prerr_endline message;
      2
  | Ok () -> (
  match read_file profile.source with
  | Error message ->
      prerr_endline (Printf.sprintf "karda: cannot read %s: %s" profile.source message);
      2
  | Ok source_raw -> (
      match Test_cli.strip_source Test_spec.Karda source_raw with
      | Error e ->
          prerr_endline ("karda: " ^ e);
          2
      | Ok source -> (
      match Karda.program_of_source ~path:profile.source source with
      | Error diags ->
          emit_machine_diagnostic diags;
          2
      | Ok prog when prog.Cardano_ir.script_params <> [] ->
          prerr_endline
            "karda: public compile cannot publish a source with declared script \
             parameters: this profile accepts no --params sidecar, and the \
             unapplied audit form is not deployable (SUB-PARAM-1)";
          2
      | Ok _ ->
      let outcome =
        without_compiler_chatter (fun () ->
            Karda.compile_source ?requested_optimization ?config ?cabol_checks
              ~path:profile.source source)
      in
      match outcome with
      | Error diags ->
          emit_machine_diagnostic diags;
          2
      | Ok outcome ->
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
                          (profile.source_map, CP.annotate_json source_map policy);
                          (profile.fingerprint, artifacts.build_fingerprint);
                          (profile.blueprint, CP.annotate_json blueprint policy)
                        ]
                    with
                    | Ok () ->
                        print_diagnostics
                          (List.filter
                             (fun (d : Diagnostic.t) ->
                               not (Diagnostic.has_error [ d ]))
                             outcome.diagnostics);
                        0
                    | Error message ->
                        prerr_endline message;
                        2))))))

)

let cmd_version () =
  print_endline version_string;
  0

type compile_args = {
  path : string;
  out : string option;
  map_output : string option;
  source_map : bool;
  params : string option;
  lenient : bool;
  family_diagnostic : bool;
  datum : string option;
  redeemer : string option;
  context : string option;
  pluc : bool;
}

let parse_compile_args (args : string list) : (compile_args, string) result =
  let rec loop acc path = function
    | [] -> (
        match path with
        | Some path -> Ok { acc with path }
        | None -> Error "Usage: karda compile FILE [-o OUT.uplc]")
    | ("-o" | "--map-output" | "--params" | "--datum" | "--redeemer"
      | "--context") :: [] as l ->
        Error ("karda compile: " ^ List.hd l ^ " requires an argument")
    | "-o" :: v :: rest ->
        if acc.out <> None then Error "karda compile: duplicate -o"
        else loop { acc with out = Some v } path rest
    | "--map-output" :: v :: rest ->
        if acc.map_output <> None then Error "karda compile: duplicate --map-output"
        else loop { acc with map_output = Some v } path rest
    | "--source-map" :: rest -> loop { acc with source_map = true } path rest
    | "--params" :: v :: rest ->
        if acc.params <> None then Error "karda compile: duplicate --params"
        else loop { acc with params = Some v } path rest
    | "--datum" :: v :: rest -> loop { acc with datum = Some v } path rest
    | "--redeemer" :: v :: rest -> loop { acc with redeemer = Some v } path rest
    | "--context" :: v :: rest -> loop { acc with context = Some v } path rest
    | "--pluc" :: rest -> loop { acc with pluc = true } path rest
    | "--lenient-lengths" :: rest -> loop { acc with lenient = true } path rest
    | "--family-diagnostic" :: rest ->
        loop { acc with family_diagnostic = true } path rest
    | f :: rest when String.starts_with ~prefix:"--datum=" f ->
        loop { acc with datum = Some (String.sub f 8 (String.length f - 8)) } path rest
    | f :: rest when String.starts_with ~prefix:"--redeemer=" f ->
        loop { acc with redeemer = Some (String.sub f 11 (String.length f - 11)) } path rest
    | f :: rest when String.starts_with ~prefix:"--context=" f ->
        loop { acc with context = Some (String.sub f 10 (String.length f - 10)) } path rest
    | "--" :: rest -> (
        match rest, path with
        | [ f ], None -> loop acc (Some f) []
        | [], _ -> loop acc path []
        | _, _ -> Error "karda compile: more than one input file")
    | flag :: _ when String.length flag > 1 && flag.[0] = '-' ->
        Error (Printf.sprintf "karda compile: unknown flag %S" flag)
    | file :: rest ->
        if path <> None then Error "karda compile: more than one input file"
        else loop acc (Some file) rest
  in
  loop
    { path = ""; out = None; map_output = None; source_map = false; params = None;
      lenient = false; family_diagnostic = false; datum = None;
      redeemer = None; context = None; pluc = false }
    None args

let report_diagnostics ~family_diagnostic diags =
  if family_diagnostic then emit_machine_diagnostic diags
  else print_diagnostics diags

(** Compile [a.path] to backend artifacts (shared by [compile],
    [run]/[eval], and [cost]). *)
let compile_to_artifacts ?requested_optimization ?config ~check_cli
    (a : compile_args) :
    (Backend_artifacts.t * CP.t, int) result =
  let policy, cabol_checks = resolve_check_policy check_cli in
  match read_file a.path with
  | Error message -> Error (unreadable_file a.path message)
  | Ok src_raw -> (
      match Test_cli.strip_source Test_spec.Karda src_raw with
      | Error e ->
          prerr_endline ("karda: " ^ e);
          Error 2
      | Ok src -> (
      match
        validate_optional_map_output_paths ~source:a.path ~uplc_output:a.out
          ~map_output:a.map_output
      with
      | Error message ->
          prerr_endline message;
          Error 1
      | Ok () -> (
          let sidecar =
            match a.params with
            | None -> Ok None
            | Some p -> (
                match read_file p with
                | Error message ->
                    prerr_endline
                      (Printf.sprintf "karda compile: cannot read --params %S: %s" p
                         message);
                    Error ()
                | Ok text -> Ok (Some (p, text)))
          in
          match sidecar with
          | Error () -> Error 1
          | Ok params_sidecar -> (
              let requested =
                match requested_optimization with
                | Some l -> l
                | None -> Cabol_common.Optimization_level.O3
              in
              let check_policy =
                if a.lenient then Cardano_ir.Lenient_lengths
                else Cardano_ir.Strict_lengths
              in
              match
                Karda.compile_source ~requested_optimization:requested
                  ?config ?params_sidecar ?cabol_checks ~check_policy ~path:a.path src
              with
              | Error diags ->
                  report_diagnostics ~family_diagnostic:a.family_diagnostic diags;
                  Error 1
              | Ok out ->
                  if Diagnostic.has_error out.diagnostics then (
                    report_diagnostics ~family_diagnostic:a.family_diagnostic
                      out.diagnostics;
                    Error 1)
                  else
                    match out.artifacts with
                    | None ->
                        prerr_endline
                          "karda: compile produced no artifacts without Error diagnostics (internal)";
                        print_diagnostics out.diagnostics;
                        Error 1
                    | Some art ->
                        print_diagnostics out.diagnostics;
                        Ok (art, policy)))))

(** [karda compile FILE]: parse, check, lower, write UPLC (stdout or [-o]). *)
let cmd_compile ?requested_optimization ?config ?(flat = false)
    ?(check_cli = CP.empty_cli) (a : compile_args) : int =
  match compile_to_artifacts ?requested_optimization ?config ~check_cli a with
  | Error status -> status
  | Ok (art, policy) -> (
      Backend_config.warn_if_not_applied ~tool:"karda compile"
        ~requested:requested_optimization (Some art);
      let map_output =
        match (a.map_output, a.source_map, a.out) with
        | Some m, _, _ -> Some m
        | None, true, Some o -> Some (o ^ ".map")
        | None, _, _ -> None
      in
      let stamp () =
        Printf.printf "stamp=%s ok\n"
          (Backend_artifacts.cli_stamp_of_option art.residual_mode)
      in
      let uplc_text_opt =
        if flat then
          Option.map Bytes.to_string
            (Cli_eval.flat_bytes_gated ~target:(target_of_config config) art)
        else Some art.uplc_text
      in
      let uplc_text = Option.value uplc_text_opt ~default:"" in
      if flat && uplc_text_opt = None then (
        prerr_endline
          "karda compile: [FFI-E4001] flat encoding refused \
           (uplcrane builtin on Cardano target, or unencodable term)";
        1)
      else if a.source_map && a.map_output = None && a.out = None then (
        prerr_endline
          "karda compile: --source-map requires -o OUT.uplc (or --map-output MAP)";
        1)
      else
      match (map_output, art.source_map_v3) with
      | Some _, None ->
          prerr_endline
            "karda compile: --map-output requested but artifact has no source map";
          1
      | Some map_path, Some source_map -> (
          match a.out with
          | None ->
              prerr_endline "karda compile: --map-output requires -o";
              1
          | Some uplc_path -> (
              match
                write_compile_outputs ~exact_uplc:flat ~uplc_path ~map_path
                  ~uplc_text
                  ~source_map:(CP.annotate_json source_map policy)
              with
              | Error message ->
                  prerr_endline message;
                  1
              | Ok () ->
                  stamp ();
                  0))
      | None, _ ->
          if flat then
            (match a.out with
             | Some path -> write_exact ~path uplc_text
             | None -> print_string uplc_text)
          else write_uplc ~path_opt:a.out uplc_text;
          stamp ();
          0)

let eval_inputs_of (a : compile_args) =
  let parse label = function
    | None -> None
    | Some s -> (
        match Cabol_backend.Cli_eval.parse_data s with
        | Ok d -> Some d
        | Error msg ->
            prerr_endline (Printf.sprintf "%s: %s" label msg);
            exit 2)
  in
  {
    Cabol_backend.Cli_eval.datum = parse "--datum" a.datum;
    redeemer = parse "--redeemer" a.redeemer;
    context = parse "--context" a.context;
  }

let has_inputs inputs =
  inputs.Cabol_backend.Cli_eval.datum <> None
  || inputs.redeemer <> None || inputs.context <> None

let cmd_run ~label ?requested_optimization ~check_cli args =
  match parse_compile_args args with
  | Error msg ->
      prerr_endline msg;
      1
  | Ok a -> (
      match compile_to_artifacts ?requested_optimization ~check_cli a with
      | Error status -> status
      | Ok (arts, _policy) ->
          let inputs = eval_inputs_of a in
          if a.pluc && has_inputs inputs then
            match Cabol_backend.Cli_eval.pluc_evaluate arts inputs with
            | Error msg ->
                prerr_endline msg;
                1
            | Ok result ->
                output_bytes stdout result.stdout;
                output_bytes stderr result.stderr;
                (match result.status with
                 | Pluc_process.Exited 0 -> 0
                 | Pluc_process.Exited _ -> 1
                 | Pluc_process.Signaled _ -> 1)
          else
            let ev = Cabol_backend.Cli_eval.evaluate arts inputs in
            Printf.printf "%s: %s\n" label
              (Cabol_backend.Eval_reference.string_of_outcome ev);
            if Cabol_backend.Eval_reference.is_unit_success ev then 0
            else if Cabol_backend.Eval_reference.is_unsupported ev then 3
            else 1)

let cmd_cost ?requested_optimization ~check_cli args =
  match parse_compile_args args with
  | Error msg ->
      prerr_endline msg;
      1
  | Ok a -> (
      match compile_to_artifacts ?requested_optimization ~check_cli a with
      | Error status -> status
      | Ok (arts, _policy) ->
          let inputs = eval_inputs_of a in
          let cpu_mem =
            if a.pluc || has_inputs inputs then
              match Cabol_backend.Cli_eval.pluc_evaluate arts inputs with
              | Ok result ->
                  Pluc_process.cost_line_of_output
                    (Bytes.to_string result.stdout
                     ^ Bytes.to_string result.stderr)
                  |> Option.map (fun c -> (c.Pluc_process.cpu, c.mem))
              | Error _ -> None
            else None
          in
          List.iter print_endline
            (match cpu_mem with
             | Some cpu_mem ->
                 Cabol_backend.Cli_eval.cost_lines ~cpu_mem arts
             | None -> Cabol_backend.Cli_eval.cost_lines arts);
          0)

(** [karda check FILE]: parse + check; diagnostics only (no UPLC emit).
    Accepts the same [--unchecked]/[--checked] flags as [compile]
    (reported here; the check itself is policy-independent). Flags may
    precede or follow FILE. *)
let cmd_check args : int =
  match CP.consume ~tool:"karda check" ~value_options:[] args with
  | Error status -> status
  | Ok (check_cli, args) ->
      let _policy, _cabol_checks = resolve_check_policy check_cli in
      match Cabol_common.Cli_common.partition ~value_options:[ "-O" ] args with
      | Error msg ->
          prerr_endline msg;
          1
      | Ok p -> (
          let family_diagnostic =
            Cabol_common.Cli_common.opt_present "--family-diagnostic" p
          in
          match Cabol_common.Cli_common.single_file p with
          | Error _ ->
              prerr_endline "Usage: karda check FILE";
              1
          | Ok path -> (
              match read_file path with
              | Error message -> unreadable_file path message
              | Ok src ->
                  let diags = Karda.check_source ~path src in
                  if Diagnostic.has_error diags then (
                    report_diagnostics ~family_diagnostic diags;
                    1)
                  else (
                    print_diagnostics diags;
                    print_endline "ok";
                    0)))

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

let retired command =
  prerr_endline
    (Printf.sprintf
       "karda: `%s` was retired with the closed-world teaching routes (Wave \
        2d); compile with `karda compile` and run the artifact under pluc"
       command);
  1

let diag_text ds =
  String.concat "\n" (List.map Diagnostic.to_string ds)

let uplc_text_of ~what (out : Compile.compile_outcome) =
  if Diagnostic.has_error out.diagnostics then Error (diag_text out.diagnostics)
  else
    match out.artifacts with
    | Some art -> Ok art.Backend_artifacts.uplc_text
    | None ->
        Error (what ^ ": compile produced no UPLC\n" ^ diag_text out.diagnostics)

(** Same -O / --unchecked resolution as [karda compile]. *)
let blaster_compile opt cli _dirs path source =
  let _policy, cabol_checks = resolve_check_policy cli in
  match
    Karda.compile_source ?requested_optimization:opt ?cabol_checks ~path source
  with
  | Error ds -> Error (diag_text ds)
  | Ok out -> uplc_text_of ~what:"karda blaster" out
let cmd_test args =
  match Test_cli.parse_args ~tool:"karda" args with
  | Error status -> status
  | Ok opts ->
      Test_cli.run_with_compile ~tool:"karda" Test_spec.Karda opts
        ~compile:(fun level check_cli _stripped ->
          let a =
            { path = opts.file; out = None; map_output = None;
              source_map = false; params = None; lenient = false;
              family_diagnostic = false; datum = None; redeemer = None;
              context = None; pluc = false }
          in
          match compile_to_artifacts ?requested_optimization:level ~check_cli a with
          | Ok (arts, _policy) -> Some arts
          | Error _ -> None)

let main () =
  match Array.to_list Sys.argv with
  | _ :: "blaster" :: rest -> (
      match
        Cabol_blaster.Blaster_family.parse_blaster_argv ~language:Karda rest
      with
      | Error status -> status
      | Ok args ->
          Cabol_blaster.Blaster_family.run_family_blaster ~language:Karda args
            blaster_compile)
  | [] | [ _ ] ->
      usage ();
      1
  | _ :: "help" :: _ | _ :: "-h" :: _ | _ :: "--help" :: _ ->
      usage ();
      0
  | _ :: "version" :: _ | _ :: "--version" :: _ | _ :: "-v" :: _ ->
      cmd_version ()
  | _ :: ("midnight" :: _ as args) -> run_midnight_cli args
  | _ :: (("compile" | "check") as command) :: rest
    when Cabol_midnight_frontend.Frontend_cli.selected
           ~claims_source:(fun ~filename ~source ->
             Midnight_map_check.claims_composition_source ~filename ~source
             || Midnight_map_check.claims_source ~filename ~source
             || Midnight_vector_check.claims_source ~filename ~source
             || Midnight_privacy_check.claims_source ~filename ~source
             || Midnight_frontend.claims_source ~filename ~source) (command :: rest) ->
      run_midnight_cli (command :: rest)
  | _ :: "compile" :: rest -> (
      match
        CP.consume_compile ~tool:"karda compile"
          ~legacy_values:[ "-o"; "--map-output"; "--params" ] rest
      with
      | Error status -> status
      | Ok (check_cli, rest) -> (
      match
        Backend_config.parse_optimization_flags ~tool:"karda compile"
          ~legacy_values:[ "-o"; "--map-output"; "--params" ] rest
      with
      | Error status -> status
      | Ok (requested_optimization, rest) ->
      match
        Backend_config.extract_target_flags
          ~value_options:
            (["-o"; "--map-output"; "--params"]
             @ Backend_config.public_profile_value_options)
          rest
      with
      | Error (code, message) ->
          prerr_endline (Printf.sprintf "karda compile: %s" message);
          code
      | Ok (compile_target, flat, rest) ->
      let config = config_of_target compile_target in
          if List.mem "--source" rest then (
            match parse_public_compile_args rest with
            | Error message ->
                prerr_endline message;
                2
            | Ok profile ->
                if flat then begin
                  prerr_endline
                    "karda compile: --flat is not supported with the public \
                     (--source) profile; use the legacy compile route with -o";
                  2
                end
                else
                  cmd_compile_public_profile ?requested_optimization ?config
                    ~check_cli profile)
          else (
            match parse_compile_args rest with
            | Error msg ->
                prerr_endline msg;
                1
            | Ok args ->
                cmd_compile ?requested_optimization ?config ~flat ~check_cli args)))
  | _ :: "check" :: rest -> cmd_check rest
  | _ :: "test" :: rest -> cmd_test rest
  | _ :: (("run" | "eval") as label) :: rest -> (
      match
        CP.consume ~tool:("karda " ^ label)
          ~value_options:["-o"; "--map-output"; "--params"; "--datum"; "--redeemer"; "--context"] rest
      with
      | Error status -> status
      | Ok (check_cli, rest) -> (
      match
        Backend_config.parse_optimization_flags ~tool:("karda " ^ label)
          ~legacy_values:["-o"; "--map-output"; "--params"; "--datum"; "--redeemer"; "--context"] rest
      with
      | Error status -> status
      | Ok (requested_optimization, rest) ->
          cmd_run ~label ?requested_optimization ~check_cli rest))
  | _ :: "cost" :: rest -> (
      match
        CP.consume ~tool:"karda cost"
          ~value_options:["-o"; "--map-output"; "--params"; "--datum"; "--redeemer"; "--context"] rest
      with
      | Error status -> status
      | Ok (check_cli, rest) -> (
      match
        Backend_config.parse_optimization_flags ~tool:"karda cost"
          ~legacy_values:["-o"; "--map-output"; "--params"; "--datum"; "--redeemer"; "--context"] rest
      with
      | Error status -> status
      | Ok (requested_optimization, rest) ->
          cmd_cost ?requested_optimization ~check_cli rest))
  | _ :: (("plan" | "audit-normalize") as c) :: _ -> retired c
  | _ :: other :: _ ->
      prerr_endline (Printf.sprintf "karda: unknown command %S" other);
      usage ();
      1

let () =
  let code =
    try main () with
    | Failure msg ->
        prerr_endline (
          Cabol_backend.Diagnostic.to_string
          (Cabol_backend.Diagnostic.error ~code:"BE-INTERNAL"
             ~message:("internal compiler error: " ^ msg)
             ~help:"internal compiler error — please report" ()));
        1
    | Invalid_argument msg ->
        prerr_endline (
          Cabol_backend.Diagnostic.to_string
          (Cabol_backend.Diagnostic.error ~code:"BE-INTERNAL"
             ~message:("internal compiler error: " ^ msg)
             ~help:"internal compiler error — please report" ()));
        1
    | Assert_failure _ ->
        prerr_endline (
          Cabol_backend.Diagnostic.to_string
          (Cabol_backend.Diagnostic.error ~code:"BE-INTERNAL"
             ~message:"internal compiler error: assertion failure"
             ~help:"internal compiler error — please report" ()));
        1
  in
  exit code
