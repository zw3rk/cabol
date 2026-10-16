(** PasCard CLI — v2 Pascal surface → UPLC.

    GEN-8: [pascard compile FILE -o OUT] is [Pascard.compile_file], the same
    owner as [Pascard.compile_source]. There is no [--flagship] compile
    overlay and no second lowerer.

    {[
      pascard compile FILE.pascard [-o OUT.uplc] [--params SIDECAR.json]
        [--source-map] [--cost-report] [--blueprint]
      pascard compile --family-diagnostic --source FILE.pascard
        --out PRETTY --compact-out COMPACT --map MAP
        --fingerprint FINGERPRINT --blueprint BLUEPRINT
      pascard check FILE.pascard
      pascard parse FILE.pascard
      pascard version
    ]} *)

open Cabol_pascard
open Cabol_backend

(* CLI-only access to private compilation units, without installed aliases. *)
module Product_compile = Cabol_pascard__Product_compile
module Ep_syntax = Cabol_pascard__Ep_syntax

module Eval = Eval_reference
let mode_label (arts : Backend_artifacts.t) = match arts.residual_mode with Some Backend_artifacts.Host_fold -> "host-fold" | Some Backend_artifacts.Residual -> "residual" | Some Backend_artifacts.Fixture_residual -> "fixture-residual" | None -> "host-fold"
let mode_stamp (arts : Backend_artifacts.t) = Backend_artifacts.cli_stamp_of_option arts.residual_mode
let read_file path = try Ok (In_channel.with_open_text path In_channel.input_all) with Sys_error msg -> Error msg

let print_diagnostics (diags : Diagnostic.t list) =
  List.iter (fun d -> prerr_endline (Diagnostic.to_string d)) diags

(** Lane 49 P4: fold BE-UPLC-STRUCT-W warnings into one line per kind with
    a count; the full list prints only under --verbose. Diagnostics of any
    other code — and every Error, including BE-UPLC-STRUCT errors — always
    print in full; machine (--family-diagnostic) output is untouched. *)
let struct_warning_kind (message : string) : (string * string) option =
  let prefix = "warning: [BE-UPLC-STRUCT-W] " in
  if
    String.length message < String.length prefix
    || not (String.starts_with ~prefix message)
  then None
  else
    let rest =
      String.sub message (String.length prefix)
        (String.length message - String.length prefix)
    in
    let phase, issue =
      if String.length rest > 0 && rest.[0] = '[' then
        match String.index_opt rest ']' with
        | None -> ("", rest)
        | Some i when i + 2 <= String.length rest ->
            ( String.sub rest 1 (i - 1),
              String.sub rest (i + 2) (String.length rest - i - 2) )
        | Some _ -> ("", rest)
      else ("", rest)
    in
    let kind =
      if String.starts_with ~prefix:"Unused binding:" issue then
        "UnusedBinding"
      else if String.starts_with ~prefix:"Deep nesting" issue then
        "DeepNesting"
      else if String.starts_with ~prefix:"Excessive builtin" issue then
        "ExcessiveBuiltinApplications"
      else if String.starts_with ~prefix:"Redundant force-delay" issue then
        "RedundantForceDelay"
      else if String.starts_with ~prefix:"Missing error handler" issue then
        "MissingErrorHandler"
      else if String.starts_with ~prefix:"Large constant" issue then
        "LargeConstant"
      else if String.starts_with ~prefix:"Missing delay in recursion" issue then
        "MissingDelayInRecursion"
      else if String.starts_with ~prefix:"Unreachable code" issue then
        "UnreachableCode"
      else if String.starts_with ~prefix:"Free variable" issue then
        "FreeVariable"
      else if String.starts_with ~prefix:"Binder unique" issue then
        "DuplicateBinderUnique"
      else "other"
    in
    Some (phase, kind)

let print_compile_diagnostics ~verbose (diags : Diagnostic.t list) =
  if verbose then print_diagnostics diags
  else
    let is_struct_w (d : Diagnostic.t) =
      String.equal d.Diagnostic.code "BE-UPLC-STRUCT-W"
      && d.Diagnostic.severity = Diagnostic.Warning
    in
    let struct_ws, rest = List.partition is_struct_w diags in
    print_diagnostics rest;
    let counts =
      List.fold_left
        (fun acc d ->
          let rendered = Diagnostic.to_string d in
          match struct_warning_kind rendered with
          | None -> acc
          | Some (phase, kind) ->
              let total, phases =
                match List.assoc_opt kind acc with
                | None -> (0, [])
                | Some v -> v
              in
              let phase_count =
                match List.assoc_opt phase phases with
                | None -> 0
                | Some n -> n
              in
              let phases =
                (phase, phase_count + 1)
                :: List.filter (fun (p, _) -> not (String.equal p phase)) phases
              in
              (kind, (total + 1, phases))
              :: List.filter (fun (k, _) -> not (String.equal k kind)) acc)
        [] struct_ws
    in
    (* Unparseable renderings still count: they are warnings the summary
       must not hide. *)
    let unparsed =
      List.length struct_ws
      - List.fold_left (fun acc (_, (n, _)) -> acc + n) 0 counts
    in
    let counts =
      if unparsed = 0 then counts
      else ("other", (unparsed, [ ("", unparsed) ])) :: counts
    in
    List.iter
      (fun (kind, (total, phases)) ->
        let phase_text =
          phases
          |> List.filter (fun (p, _) -> not (String.equal p ""))
          |> List.sort (fun (a, _) (b, _) -> String.compare a b)
          |> List.map (fun (p, n) -> Printf.sprintf "%s x%d" p n)
          |> String.concat ", "
        in
        let detail =
          if String.equal phase_text "" then ""
          else Printf.sprintf " (%s)" phase_text
        in
        prerr_endline
          (Printf.sprintf
             "warning: [BE-UPLC-STRUCT-W] summary: %s x%d%s; rerun with \
              --verbose for the full list"
             kind total detail))
      (List.sort (fun (a, _) (b, _) -> String.compare a b) counts)

let emit_machine_diagnostic diags =
  if Family_diagnostic_emit.emit_failure ~empty_stdout:true diags then ()
  else print_diagnostics diags

let version_string =
  Printf.sprintf "pascard %s (language_id=%s)" Pascard.language_version
    Pascard.language_id

let usage () =
  prerr_endline
    "Usage:\n\
    \  pascard compile FILE.pascard [-o OUT.uplc] [--params SIDECAR.json] \
     [--source-map] \
     [--cost-report] [--blueprint] [--verbose] [-O LEVEL | --no-optimize]\n\
    \  pascard compile --family-diagnostic --source FILE.pascard \
     --out PRETTY --compact-out COMPACT --map MAP \
     --fingerprint FINGERPRINT --blueprint BLUEPRINT [-O LEVEL]\n\
    \  pascard check FILE.pascard\n\
    \  pascard parse FILE.pascard\n\
    \  pascard eval FILE.pascard [--tx-signer NAME] ... [--tx-validity-lower N]\n\
    \  pascard cost FILE.pascard\n\
    \  pascard version\n\
    \  pascard help\n\
    \  -O LEVEL is 0, 1, 2 or 3 (default 3). --no-optimize is -O0.\n\
    \  --verbose prints every warning (by default BE-UPLC-STRUCT-W warnings\n\
    \   fold into one summary line per kind with a count).\n\
    \  --unchecked=CLASS[,CLASS...] and --checked=CLASS|all select run-time\n\
    \  check classes (ledger-context, fault-guards, purpose, payload-shape,\n\
    \  purpose-tag, scriptinfo-payload, txinfo-arity, txoutref-walk,\n\
    \  field-kinds); --checked wins"

module Atomic = Pascard_cli_support.Cli_atomic_publish

let write_text = Atomic.write_text

let write_uplc ~path_opt text =
  match path_opt with
  | None ->
      print_string text;
      if text = "" || text.[String.length text - 1] <> '\n' then
        print_newline ()
  | Some path -> write_text ~path text

let publish_uplc_map_pair ~uplc_path ~uplc_text ~map_json =
  Atomic.publish_uplc_map_pair ~uplc_path ~uplc_text ~map_json ()

let publish_uplc_only ~path_opt text =
  match path_opt with
  | None ->
      write_uplc ~path_opt:None text;
      Ok ()
  | Some path -> (
      try
        write_uplc ~path_opt:(Some path) text;
        Ok ()
      with Sys_error msg -> Error msg)

(** Default .uplc path next to the input source (for file emit / maps). *)
let default_uplc_path (src : string) : string =
  let base =
    if Filename.check_suffix src ".pascard" then
      Filename.chop_suffix src ".pascard"
    else src
  in
  base ^ ".uplc"

let cmd_version () =
  print_endline version_string;
  0

let v2_body_kind = function
  | Cabol_pascard.Pascore.V2_accept _ -> "accept"
  | Cabol_pascard.Pascore.V2_require _ -> "require"
  | Cabol_pascard.Pascore.V2_case _ -> "case"

(** Flattened statement-kind labels for the script-record parse output. The
    statement type here is the [Cabol_pascard.Ast] unit — what the private
    [Product_compile.parse_source] returns — not the [Pascard.Ast] facade,
    whose copied signature keeps the two deliberately distinct. *)
let rec host_stmt_kinds acc (stmt : Cabol_pascard.Ast.stmt) : string list =
  match stmt with
  | Cabol_pascard.Ast.Seq (a, b) -> host_stmt_kinds (host_stmt_kinds acc a) b
  | Cabol_pascard.Ast.Accept -> "accept" :: acc
  | Cabol_pascard.Ast.Reject _ -> "reject" :: acc
  | Cabol_pascard.Ast.If _ -> "if" :: acc
  | Cabol_pascard.Ast.Let _ -> "let" :: acc
  | Cabol_pascard.Ast.Require _ -> "require" :: acc
  | Cabol_pascard.Ast.Require_cardano _ -> "require-cardano" :: acc
  | Cabol_pascard.Ast.RequireLovelaceLeq _ -> "require-lovelace" :: acc
  | Cabol_pascard.Ast.RequireValueLeq _ -> "require-value" :: acc
  | Cabol_pascard.Ast.Call_stmt _ -> "call" :: acc
  | Cabol_pascard.Ast.Case _ -> "case" :: acc
  | Cabol_pascard.Ast.Narrow _ -> "narrow" :: acc

(** Syntax-only parse through the shared current-route owner (the same
    [Product_compile.select_current_route] as check/compile); the selected
    owner's diagnostic is final. The seam stays private: this executable
    resolves the [Product_compile] CMI through its local include flag, which
    installed consumers do not get. *)
let cmd_parse path =
  match In_channel.with_open_text path In_channel.input_all with
  | src -> (
      match Product_compile.parse_source ~filename:path src with
      | Error diags ->
          print_diagnostics diags;
          1
      | Ok Product_compile.Parsed_canonical_current parsed ->
          let prog = parsed.typed in
          Printf.printf "name: %s\n" prog.name;
          Printf.printf "params: [%s]\n"
            (String.concat ", "
               (List.map (fun (b : Cabol_pascard.Pascore.binding) -> b.spelling)
                  prog.parameters));
          Printf.printf "body: [%s]\n"
            (String.concat "; "
               (List.map v2_body_kind prog.body));
          0
      | Ok (Product_compile.Parsed_locked prog) ->
          let module S = Ep_syntax in
          Printf.printf "name: %s\n" prog.name.S.text;
          Printf.printf "params: [%s]\n"
            (String.concat ", "
               ((match prog.params with
                 | Some (n, _) -> [ n.S.text ]
                 | None -> [])
                @ List.map
                    (fun (sp : S.script_param) -> sp.S.sp_name.S.text)
                    prog.script_params));
          let kind = function
            | S.Assign _ | S.ResultAssign _ -> None
            | S.Require _ -> Some "require-cardano"
            | S.If _ -> Some "if"
            | S.Reject _ -> Some "reject"
            | S.Accept _ -> Some "accept"
            | S.CallStmt _ -> Some "call"
          in
          Printf.printf "body: [%s]\n"
            (String.concat "; " (List.filter_map kind prog.body));
          0
      | Ok Product_compile.Parsed_script_record prog ->
          Printf.printf "name: %s\n" prog.name;
          Printf.printf "params: [%s]\n" (String.concat ", " prog.params);
          Printf.printf "body: [%s]\n"
            (String.concat "; "
               (List.rev (host_stmt_kinds [] prog.body)));
          0)
  | exception Sys_error msg ->
      prerr_endline msg;
      1

(** Compile [path]; write UPLC (stdout or [-o]); optional [.map] sidecar.
    When [~cost_report], emit one [cost_report_json] line on stdout after
    UPLC (PASC-5). When [~blueprint], emit [blueprint_stub_json] (or a
    one-line error marker when [None]).

    PAS-26: [~params_sidecar] is the deployment sidecar [(path, text)] —
    the caller read the [--params] file; its values ride
    [Backend_config.script_params] and the compile emits the applied
    instance (SUB-PARAM-1). A missing/unreadable sidecar file is a CLI
    usage error (exit 2) before the source is read. *)
let cmd_compile ?requested_optimization
    ?(check_cli = Cabol_common.Check_policy.empty_cli) path out_opt ~source_map
    ~cost_report ~blueprint ~family_diagnostic ~params_sidecar ~verbose =
  let fail_check_diag diag =
    if family_diagnostic then (
      emit_machine_diagnostic [ diag ];
      1)
    else (
      print_diagnostics [ diag ];
      1)
  in
  let early, check_policy =
    match read_file path with
    | Error _ -> (None, Cabol_common.Check_policy.all_on)
    | Ok src -> (
        match Pascard.resolve_check_policy ~filename:path src check_cli with
        | Error diag -> (Some (fail_check_diag diag), Cabol_common.Check_policy.all_on)
        | Ok (policy, Some msg) ->
            Cabol_common.Check_policy.report policy;
            let diag =
              Cabol_pascard.Product_compile.refusal_diagnostic ~filename:path
                policy msg
            in
            (Some (fail_check_diag diag), policy)
        | Ok (policy, None) ->
            Cabol_common.Check_policy.report policy;
            (None, policy))
  in
  match early with
  | Some code -> code
  | None ->
  let output_file =
    match out_opt with
    | Some output -> Some output
    | None -> Some (default_uplc_path path)
  in
  let out =
    match params_sidecar with
    | None ->
        Pascard.compile_file_with ?requested_optimization ?output_file
          ~check_policy path
    | Some sidecar_path -> (
        match
          ( try
              Ok
                (In_channel.with_open_text sidecar_path In_channel.input_all)
            with Sys_error msg -> Error msg
          )
        with
        | Error msg ->
            {
              Compile.artifacts = None;
              Compile.diagnostics =
                [
                  Diagnostic.error
                    ~code:"BE-PARAM-SIDECAR"
                    ~message:
                      (Printf.sprintf "pascard compile: --params %s: %s"
                         sidecar_path msg)
                    ~origin:Diagnostic.Backend ~language_id:Pascard.language_id ();
                ];
            }
        | Ok text ->
            Pascard.compile_file_with ?requested_optimization ?output_file
              ~check_policy ~params_sidecar:(sidecar_path, text) path)
  in
  let emit_stubs () =
    if cost_report then print_endline (Pascard.cost_report_json out);
    if blueprint then
      match Pascard.blueprint_stub_json ~title:(Filename.basename path) out with
      | Some bp ->
          print_endline
            (Cabol_common.Check_policy.annotate_json bp check_policy)
      | None ->
          print_endline
            {|{"ok":false,"pascardStub":true,"error":"no artifacts"}|}
  in
  (* Law 6: every failure path keeps stdout empty (no cost/blueprint stubs)
     and must not publish UPLC/map artifacts. *)
  if Diagnostic.has_error out.diagnostics then (
    if family_diagnostic then (
      emit_machine_diagnostic out.diagnostics;
      1)
    else (
      print_compile_diagnostics ~verbose out.diagnostics;
      1))
  else
    match out.artifacts with
    | None ->
        prerr_endline
          "pascard: compile produced no artifacts without Error \
           diagnostics (internal)";
        print_compile_diagnostics ~verbose out.diagnostics;
        1
    | Some arts ->
        Backend_config.warn_if_not_applied ~tool:"pascard compile"
          ~requested:requested_optimization out.artifacts;
        let uplc_path =
          match out_opt with
          | Some p -> Some p
          | None when source_map -> Some (default_uplc_path path)
          | None -> None
        in
        (* Law 7: when --source-map is requested, confirm the sidecar exists
           before writing, then stage/rename the pair so a map I/O failure
           cannot leave UPLC overwritten. *)
        let map_plan =
          if not source_map then Ok None
          else
            match (uplc_path, arts.source_map_v3) with
            | None, _ ->
                Error
                  "pascard compile: --source-map requires a file output \
                   (-o or default .uplc path)"
            | Some _, None ->
                Error
                  "pascard compile: --source-map requested but backend \
                   returned no source_map_v3"
            | Some uplc, Some map_json ->
                Ok
                  (Some
                     ( uplc,
                       Cabol_common.Check_policy.annotate_json map_json
                         check_policy ))
        in
        (match map_plan with
        | Error msg ->
            prerr_endline msg;
            1
        | Ok None -> (
            match publish_uplc_only ~path_opt:uplc_path arts.uplc_text with
            | Error msg ->
                prerr_endline msg;
                1
            | Ok () ->
                Printf.printf "stamp=%s ok\n"
                  (Cabol_backend.Backend_artifacts.cli_stamp_of_option
                     arts.residual_mode);
                emit_stubs ();
                print_compile_diagnostics ~verbose out.diagnostics;
                0)
        | Ok (Some (uplc, map_json)) -> (
            match
              publish_uplc_map_pair ~uplc_path:uplc ~uplc_text:arts.uplc_text
                ~map_json
            with
            | Error msg ->
                prerr_endline msg;
                1
            | Ok () ->
                Printf.printf "stamp=%s ok\n"
                  (Cabol_backend.Backend_artifacts.cli_stamp_of_option
                     arts.residual_mode);
                emit_stubs ();
                print_compile_diagnostics ~verbose out.diagnostics;
                0))

type public_compile_profile = {
  source : string;
  pretty : string;
  compact : string;
  source_map : string;
  fingerprint : string;
  blueprint : string;
}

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

let realpath_for_identity path =
  try Ok (`Present (Unix.realpath path)) with
  | Unix.Unix_error (Unix.ENOENT, _, _) -> Ok `Absent
  | Unix.Unix_error (error, _function_name, accessed_path) ->
      Error
        (Printf.sprintf "realpath(%s): %s" accessed_path
           (Unix.error_message error))

(** Resolve a publication name as far as the filesystem permits. Existing paths
    use their real path; new destinations resolve the parent and keep the
    basename so [out] versus [./out] aliases are closed before compile.
    Only absence permits a lexical fallback; other resolution failures must
    stop preflight before reading the source or publishing outputs. *)
let publication_identity path =
  match realpath_for_identity path with
  | Error message -> Error message
  | Ok (`Present resolved) -> Ok resolved
  | Ok `Absent -> (
      match realpath_for_identity (Filename.dirname path) with
      | Error message -> Error message
      | Ok (`Present parent) -> Ok (Filename.concat parent (Filename.basename path))
      | Ok `Absent ->
          Ok
            (if Filename.is_relative path then Filename.concat (Sys.getcwd ()) path
             else path))

(** Existing inodes settle identity without requiring directory writes. For
    two absent names, let the destination filesystem compare the actual leaf
    spellings in an exclusive child directory. This preserves its case and
    Unicode normalization rules without reproducing them in the compiler.
    Only the private probe is created; source/output entries remain untouched. *)
let absent_names_alias left right =
  let parent = Filename.dirname left in
  if parent <> Filename.dirname right then Ok false
  else
    match stat_for_identity parent with
    | Error message -> Error message
    | Ok `Absent -> Ok false
    | Ok (`Present _) ->
    try
      let probe_dir =
        Filename.temp_dir ~temp_dir:parent ~perms:0o700 "pascard-alias-" ""
      in
      let probe_left = Filename.concat probe_dir (Filename.basename left) in
      let probe_right = Filename.concat probe_dir (Filename.basename right) in
      let controlled action =
        try action () with
        | Sys_error message -> Error message
        | Unix.Unix_error (error, operation, path) ->
            Error (Printf.sprintf "%s(%s): %s" operation path (Unix.error_message error))
      in
      let result = controlled (fun () ->
          (* mkdir applies the inherited umask. Restore owner access only on
             our exclusive private directory, without changing global umask. *)
          Unix.chmod probe_dir 0o700;
          let fd = Unix.openfile probe_left [ Unix.O_CREAT; Unix.O_EXCL; Unix.O_WRONLY ] 0o600 in
          Unix.close fd;
          same_file_identity probe_left probe_right)
      in
      (* Attempt both cleanup steps even if either operation fails. Returning
         errors keeps finalizer exceptions out of the role-aware diagnostic. *)
      let leaf_cleanup = controlled (fun () ->
          (try Unix.unlink probe_left with
           | Unix.Unix_error (Unix.ENOENT, _, _) -> ());
          Ok ())
      in
      let directory_cleanup = controlled (fun () -> Unix.rmdir probe_dir; Ok ()) in
      (match result, leaf_cleanup, directory_cleanup with
      | Error message, _, _ | _, Error message, _ | _, _, Error message -> Error message
      | Ok aliases, Ok (), Ok () -> Ok aliases)
    with
    | Sys_error message -> Error message
    | Unix.Unix_error (error, operation, path) ->
        Error (Printf.sprintf "%s(%s): %s" operation path (Unix.error_message error))

let paths_alias left right =
  if String.equal left right then Ok true
  else
    match publication_identity left, publication_identity right with
    | Error message, _ | _, Error message -> Error message
    | Ok left_identity, Ok right_identity ->
        if String.equal left_identity right_identity then Ok true
        else
          match stat_for_identity left, stat_for_identity right with
          | Error message, _ | _, Error message -> Error message
          | Ok (`Present a), Ok (`Present b) ->
              Ok (a.Unix.st_dev = b.Unix.st_dev && a.Unix.st_ino = b.Unix.st_ino)
          | Ok `Absent, Ok `Absent -> absent_names_alias left_identity right_identity
          | Ok (`Present _), Ok `Absent | Ok `Absent, Ok (`Present _) -> Ok false

(** The installed five-output profile has six distinct filesystem roles: the
    source and five destinations. Reject every alias before the source is
    read, parsed, compiled, or staged for publication. *)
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
                       "pascard compile: cannot validate %s and %s (%s)"
                       left_label right_label message)
              | Ok true ->
                  Error
                    (Printf.sprintf
                       "pascard compile: %s aliases %s; source and all five \
                        outputs must be distinct"
                       right_label left_label)
              | Ok false -> compare tail)
        in
        compare rest
  in
  pairs paths

(** The CPS optimizer writes substitution counts to stderr. The public
    compile profile must keep stderr empty on success, so optimizer noise is
    silenced for the compile call only. Structured family diagnostics are
    emitted afterwards on the restored stderr (see
    [emit_machine_diagnostic] below). *)
let with_silenced_stderr f =
  flush stderr;
  let err_fd = Unix.descr_of_out_channel stderr in
  let saved = Unix.dup err_fd in
  let devnull = Unix.openfile Filename.null [ Unix.O_WRONLY ] 0o666 in
  Unix.dup2 devnull err_fd;
  Unix.close devnull;
  Fun.protect
    ~finally:(fun () ->
      flush stderr;
      Unix.dup2 saved err_fd;
      Unix.close saved)
    f

let cmd_compile_public_profile ?requested_optimization
    ?(check_cli = Cabol_common.Check_policy.empty_cli)
    (profile : public_compile_profile) =
  match reject_public_profile_aliases profile with
  | Error message ->
      prerr_endline message;
      2
  | Ok () -> (
  let early, check_policy =
    match read_file profile.source with
    | Error _ -> (None, Cabol_common.Check_policy.all_on)
    | Ok src -> (
        match
          Pascard.resolve_check_policy ~filename:profile.source src check_cli
        with
        | Error diag ->
            emit_machine_diagnostic [ diag ];
            (Some 1, Cabol_common.Check_policy.all_on)
        | Ok (policy, Some msg) ->
            Cabol_common.Check_policy.report policy;
            emit_machine_diagnostic
              [ Cabol_pascard.Product_compile.refusal_diagnostic
                  ~filename:profile.source policy msg ];
            (Some 1, policy)
        | Ok (policy, None) ->
            Cabol_common.Check_policy.report policy;
            (None, policy))
  in
  match early with
  | Some code -> code
  | None -> (
  let outcome =
    with_silenced_stderr (fun () ->
        Pascard.compile_file_with ?requested_optimization
          ~output_file:profile.pretty ~check_policy profile.source)
  in
  if Diagnostic.has_error outcome.diagnostics then (
    emit_machine_diagnostic outcome.diagnostics;
    2)
  else
    match outcome.artifacts with
    | None ->
        prerr_endline
          "pascard: public compile produced no artifacts without Error diagnostics";
        2
    | Some artifacts -> (
        Backend_config.warn_if_not_applied ~tool:"pascard compile"
          ~requested:requested_optimization outcome.artifacts;
        match
          ( artifacts.uplc_compact_text,
            artifacts.source_map_v3,
            Pascard.blueprint_json ~title:(Filename.basename profile.source)
              outcome )
        with
        | None, _, _ ->
            prerr_endline "pascard: public compile produced no compact UPLC";
            2
        | _, None, _ ->
            prerr_endline "pascard: public compile produced no source map";
            2
        | _, _, None ->
            prerr_endline "pascard: public compile produced no blueprint";
            2
        | Some compact, Some source_map, Some blueprint ->
            let blueprint_is_real =
              try
                match Yojson.Safe.from_string blueprint with
                | `Assoc fields ->
                    List.assoc_opt "pascardStub" fields = Some (`Bool false)
                | _ -> false
              with Yojson.Json_error _ -> false
            in
            if not blueprint_is_real then (
              prerr_endline
                "pascard: public compile requires a non-stub CIP-57 blueprint";
              2)
            else
              match
                Atomic.publish_text_files_atomically
                  [ (profile.pretty, artifacts.uplc_text);
                    (profile.compact, compact);
                    (profile.source_map,
                     Cabol_common.Check_policy.annotate_json source_map
                       check_policy);
                    (profile.fingerprint, artifacts.build_fingerprint);
                    (profile.blueprint,
                     Cabol_common.Check_policy.annotate_json blueprint
                       check_policy) ]
              with
              | Ok () -> 0
              | Error message ->
                  prerr_endline message;
                  2)))

(** Parse + type-check only (no backend compile / no UPLC emit).

    R2 lane (review N1, 2026-11-03): the old text advertised
    [--unchecked]/[--checked], which [pascard check] does not parse
    (only [pascard compile] consumes run-time check classes) — the text
    is now true. *)
let check_usage () =
  prerr_endline
    "Usage:\n\
    \  pascard check FILE.pascard\n\
    \  parses and type-checks FILE.pascard without emitting UPLC;\n\
    \  exit 0 prints `ok: FILE`, a refusal prints `fail: FILE` plus the\n\
    \  located diagnostics."

let cmd_check path ~family_diagnostic =
  let diags = Pascard.check_file path in
  if Diagnostic.has_error diags then (
    if family_diagnostic then (
      emit_machine_diagnostic diags;
      1)
    else (
      prerr_endline (Printf.sprintf "fail: %s" path);
      print_diagnostics diags;
      1))
  else (
    print_endline (Printf.sprintf "ok: %s" path);
    print_diagnostics diags;
    0)


let cmd_eval path ctx_args =
  match read_file path with Error msg -> prerr_endline msg; 2 | Ok _ -> (
    (* DEF-H-08: the ["ben"] default applies only when no --tx-signer was
       given; the first --tx-signer replaces it (append must not leave the
       default as a permanent signatory). *)
    let signers = ref None and validity = ref 2000 in
    let rec parse = function [] -> Ok () | "--tx-signer"::k::rest when String.length k > 0 ->
        signers := Some ((Option.value !signers ~default:[]) @ [k]); parse rest
      | "--tx-validity-lower"::n::rest -> (match int_of_string_opt n with None->Error "pascard eval: --tx-validity-lower expects an integer" | Some v->validity:=v; parse rest)
      | "--tx-signer"::_ | "--tx-validity-lower"::_ -> Error "pascard eval: flag requires a value"
      | flag::_ -> Error (Printf.sprintf "pascard eval: unknown flag %S" flag) in
    match parse ctx_args with Error msg -> prerr_endline msg; 2 | Ok () -> (
      let out = Pascard.compile_file path in
      if Diagnostic.has_error out.diagnostics then (print_diagnostics out.diagnostics; 1)
      else match out.artifacts with None -> prerr_endline "pascard eval: compile failed"; 1 | Some arts -> (
        let data = Cabol_kernel.Sc_fixture.to_script_context_data
            ~signatories:(Option.value !signers ~default:["ben"])
            ~validity_lower:!validity ~output_addrs:[]
          (Cabol_kernel.Sc_fixture.Spending {tx_id="pascard-eval"; out_index=0; redeemer_int=0; deadline_posix_ms=1000; lovelace_have=100; lovelace_need=40; datum_beneficiary="ben"}) in
        let ev = Eval.evaluate_validator_with_data arts data in
        Printf.printf "eval: %s (fixture=teaching-spending)\n" (Eval.string_of_outcome ev);
        if Eval.is_unit_success ev then 0 else if Eval.is_unsupported ev then 3 else 1)))

let cmd_cost path =
  match read_file path with Error msg -> prerr_endline msg; 1 | Ok _ -> (
    let out = Pascard.compile_file path in
    if Diagnostic.has_error out.diagnostics || out.artifacts = None then (print_diagnostics out.diagnostics; prerr_endline "pascard cost: compile failed"; 1)
    else match Pascard.pluc_costs (Option.get out.artifacts).uplc_text with
    | None -> prerr_endline "pascard cost: pluc not on PATH or evaluation failed"; 1
    | Some (cpu,mem) -> let arts = Option.get out.artifacts in Printf.printf "cost: cpu=%d mem=%d (mode=%s stamp=%s)\n" cpu mem (mode_label arts) (mode_stamp arts); 0)

(** DEF-H-08: true when [flag] occurs in [args] at a flag position — i.e.
    never as the value of a value-taking flag. Value-taking flags of both
    compile grammars consume the token that follows them. *)
let occurs_at_flag_position (flag : string) (args : string list) =
  let takes_value = function
    | "-o" | "--source" | "--out" | "--compact-out" | "--map" | "--fingerprint"
    | "--blueprint" | "--params" ->
        true
    | _ -> false
  in
  let rec loop expect_value = function
    | [] -> false
    | token :: rest ->
        if expect_value then loop false rest
        else if String.equal token flag then true
        else loop (takes_value token) rest
  in
  loop false args

(** Parse [compile FILE [-o OUT] [--params SIDECAR.json] [--source-map]
    [--cost-report] [--blueprint]]. *)
let parse_compile_args (args : string list) :
    (string * string option * string option * bool * bool * bool * bool * bool,
      string)
    result =
  let rec loop path out params source_map cost_report blueprint
      family_diagnostic verbose = function
    | [] -> (
        match path with
        | None -> Error "pascard compile: missing FILE.pascard"
        | Some p ->
            Ok
              ( p,
                out,
                params,
                source_map,
                cost_report,
                blueprint,
                family_diagnostic,
                verbose ))
    | "-o" :: out_path :: rest ->
        if out <> None then Error "pascard compile: duplicate -o"
        else loop path (Some out_path) params source_map cost_report blueprint
          family_diagnostic verbose rest
    | "-o" :: [] -> Error "pascard compile: -o requires an argument"
    | "--params" :: sidecar :: rest ->
        if params <> None then Error "pascard compile: duplicate --params"
        else
          loop path out (Some sidecar) source_map cost_report blueprint
            family_diagnostic verbose rest
    | "--params" :: [] ->
        Error "pascard compile: --params requires an argument"
    | "--source-map" :: rest ->
        if source_map then Error "pascard compile: duplicate --source-map"
        else loop path out params true cost_report blueprint family_diagnostic
            verbose rest
    | "--cost-report" :: rest ->
        if cost_report then Error "pascard compile: duplicate --cost-report"
        else loop path out params source_map true blueprint family_diagnostic
            verbose rest
    | "--blueprint" :: rest ->
        if blueprint then Error "pascard compile: duplicate --blueprint"
        else loop path out params source_map cost_report true family_diagnostic
            verbose rest
    | "--family-diagnostic" :: rest ->
        if family_diagnostic then
          Error "pascard compile: duplicate --family-diagnostic"
        else
          loop path out params source_map cost_report blueprint true verbose rest
    | "--verbose" :: rest ->
        if verbose then Error "pascard compile: duplicate --verbose"
        else
          loop path out params source_map cost_report blueprint
            family_diagnostic true rest
    | "--language-version" :: _ ->
        Error
          "pascard compile: --language-version is retired; v2 Pascal is the \
           only supported surface"
    | flag :: _ when String.length flag > 0 && flag.[0] = '-' ->
        Error (Printf.sprintf "pascard compile: unknown flag %S" flag)
    | file :: rest ->
        if path <> None then
          Error "pascard compile: unexpected extra argument"
        else
          loop (Some file) out params source_map cost_report blueprint
            family_diagnostic verbose rest
  in
  loop None None None false false false false false args

let parse_public_compile_args (args : string list) :
    (public_compile_profile, string) result =
  let duplicate flag = Error ("pascard compile: duplicate " ^ flag) in
  let missing flag = Error ("pascard compile: " ^ flag ^ " requires an argument") in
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
            Error "pascard compile: public profile requires --family-diagnostic"
        | None, _, _, _, _, _, _ -> Error "pascard compile: missing --source"
        | _, None, _, _, _, _, _ -> Error "pascard compile: missing --out"
        | _, _, None, _, _, _, _ ->
            Error "pascard compile: missing --compact-out"
        | _, _, _, None, _, _, _ -> Error "pascard compile: missing --map"
        | _, _, _, _, None, _, _ ->
            Error "pascard compile: missing --fingerprint"
        | _, _, _, _, _, None, _ ->
            Error "pascard compile: missing --blueprint")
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
        Error (Printf.sprintf "pascard compile: unknown public-profile flag %S" flag)
    | argument :: _ ->
        Error
          (Printf.sprintf
             "pascard compile: unexpected public-profile argument %S" argument)
  in
  loop None None None None None None false args

let main () =
  match Array.to_list Sys.argv with
  | _ :: args when Cabol_midnight_frontend.Frontend_cli.selected
      ~claims_source:(fun ~filename ~source ->
        Cabol_pascard.Midnight_map_check.claims_composition_source ~filename ~source
        || Cabol_pascard.Midnight_map_check.claims_source ~filename ~source
        || Cabol_pascard.Midnight_bounded_vector.claims_source ~filename ~source
        || Cabol_pascard.Midnight_privacy_check.claims_source ~filename ~source
        || Cabol_pascard.Midnight_syntax.claims_source ~filename ~source) args ->
      Cabol_midnight_frontend.Frontend_cli.run
        ~bounded_source:{ claims_source = Cabol_pascard.Midnight_bounded_vector.claims_source;
                          check_source = Cabol_pascard.Midnight_bounded_vector.check_source }
        ~composition_source:{ claims_source = Cabol_pascard.Midnight_map_check.claims_composition_source;
                              check_source = Cabol_pascard.Midnight_map_check.check_composition_source }
        ~map_source:{ claims_source = Cabol_pascard.Midnight_map_check.claims_source;
                      check_source = Cabol_pascard.Midnight_map_check.check_source }
        ~privacy_source:{ claims_source = Cabol_pascard.Midnight_privacy_check.claims_source;
                          check_source = Cabol_pascard.Midnight_privacy_check.check_source }
        ~check_source:(fun ~filename ~source ->
        match Cabol_pascard.Midnight_syntax.parse ~filename source with
        | Ok program -> Cabol_pascard.Midnight_check.check program
        | Error diagnostics -> Error (List.map (fun (d : Cabol_pascard.Midnight_syntax.diagnostic) ->
            let span = d.span in
            { Cabol_midnight.Checked_input.code = d.code; message = d.message;
              span = { Cabol_midnight.Checked_input.filename = span.file;
                line_start = span.start_p.line; col_start = span.start_p.col;
                line_end = span.end_p.line; col_end = span.end_p.col } }) diagnostics)) args
  | [] | [ _ ] ->
      usage ();
      1
  | _ :: "help" :: _ | _ :: "-h" :: _ | _ :: "--help" :: _ ->
      usage ();
      0
  | _ :: "version" :: _ | _ :: "--version" :: _ | _ :: "-v" :: _ ->
      cmd_version ()
  | _ :: "parse" :: path :: [] -> cmd_parse path
  | _ :: "parse" :: _ ->
      prerr_endline "Usage: pascard parse FILE.pascard";
      1
  | _ :: "check" :: "--family-diagnostic" :: path :: [] ->
      cmd_check path ~family_diagnostic:true
  | _ :: "check" :: ("--help" | "-h" | "help") :: _ ->
      check_usage ();
      0
  | _ :: "check" :: path :: [] -> cmd_check path ~family_diagnostic:false
  | _ :: "check" :: _ ->
      prerr_endline "Usage: pascard check FILE.pascard";
      1
  | _ :: "eval" :: path :: rest -> cmd_eval path rest
  | _ :: "eval" :: _ -> prerr_endline "Usage: pascard eval FILE.pascard [--tx-signer NAME] ... [--tx-validity-lower N]"; 1
  | _ :: "cost" :: path :: [] -> cmd_cost path
  | _ :: "cost" :: _ -> prerr_endline "Usage: pascard cost FILE.pascard"; 1
  | _ :: "compile" :: rest -> (
      match
        Cabol_common.Check_policy.consume_compile ~tool:"pascard compile"
          ~legacy_values:[ "-o"; "--params" ] rest
      with
      | Error status -> status
      | Ok (check_cli, rest) ->
      match
        Backend_config.parse_optimization_flags ~tool:"pascard compile"
          ~legacy_values:[ "-o"; "--params" ] rest
      with
      | Error status -> status
      | Ok (requested_optimization, rest) ->
      (* DEF-H-08: route the public profile by flag position — ["--source"]
         must appear as a flag, never as another flag's value. Both compile
         grammars' value-taking flags consume the following token. *)
      if occurs_at_flag_position "--source" rest then
        (match parse_public_compile_args rest with
        | Error msg ->
            prerr_endline msg;
            2
        | Ok profile ->
            cmd_compile_public_profile ?requested_optimization ~check_cli
              profile)
      else
        (match parse_compile_args rest with
        | Error msg ->
            prerr_endline msg;
            1
        | Ok
            ( path,
              out_opt,
              params_sidecar,
              source_map,
              cost_report,
              blueprint,
              family_diagnostic,
              verbose ) ->
            cmd_compile ?requested_optimization ~check_cli path out_opt
              ~source_map ~cost_report ~blueprint ~family_diagnostic
              ~params_sidecar ~verbose))
  | _ :: other :: _ ->
      prerr_endline
        (Printf.sprintf "pascard: unknown command %S" other);
      usage ();
      1

let () = exit (main ())
