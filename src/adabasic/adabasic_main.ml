(** AdaBasic CLI — line-oriented surface → UPLC + residual eval (W8).

    Product-ish invoke path for the AdaBasic teaching frontend. Mirrors the
    PasCard CLI shape, but the AdaBasic surface is a teaching dialect and the
    standout feature is the {e residual-sum} mode: a top-level
    [REQUIRE SUM [a, b, ...] >= N] program lowers to a real on-chain list walk
    (headList/tailList/unIData + PAdd + PLte), not a host-folded boolean.

    {[
      adabasic compile FILE.abas [-o OUT.uplc] [--source-map] [--blueprint] \
        [--mode=host|residual]
      adabasic eval FILE.abas
      adabasic cost FILE.abas
      adabasic check FILE.abas
      adabasic parse FILE.abas
      adabasic explain FILE.abas
      adabasic format FILE.abas
      adabasic version
      adabasic help
    ]}

    Reads a [.abas]/[.txt] file or stdin. [compile] writes the UPLC text (or
    [.uplc.map] sidecar with [--source-map]) through the canonical CONTRACT
    parser and checker. [cost] measures ledger execution units via
    [pluc --costs-stdout] (requires pluc on PATH).
    [explain] emits a checked-Core structural walk. [format] pretty-prints
    the parsed CONTRACT surface. Legacy [PROGRAM] input is rejected with a
    migration diagnostic. *)

open Cabol_adabasic
open Cabol_backend

let print_diagnostics (diags : Diagnostic.t list) =
  List.iter (fun d -> prerr_endline (Diagnostic.to_string d)) diags

let emit_machine_diagnostic diags =
  if Family_diagnostic_emit.emit_failure ~empty_stdout:true diags then ()
  else print_diagnostics diags

let version_string =
  Printf.sprintf "adabasic %s (language_id=%s)" Adabasic.language_version
    Adabasic.language_id

let usage () =
  List.iter prerr_endline
    [ "Usage:";
      "  adabasic compile FILE.abas [-o OUT.uplc] [--source-map] [--blueprint] [--mode=host|residual]";
      "  adabasic compile --family-diagnostic --source FILE.abas --out PRETTY --compact-out COMPACT --map MAP --fingerprint FINGERPRINT --blueprint BLUEPRINT";
      "  adabasic contract compile FILE.abas --validator Claim --beneficiary-hex HEX --deadline INTEGER --minimum INTEGER -o OUT.uplc [--emit-flat]";
      "  adabasic contract check FILE.abas --validator VALIDATOR [policy flags]";
      "  adabasic contract eval FILE.abas --validator VALIDATOR [policy flags] [live-context flags]";
      "  adabasic contract cost FILE.abas --validator VALIDATOR [policy flags] [live-context flags]";
      "  adabasic contract format FILE.abas";
      "  adabasic contract explain FILE.abas --validator VALIDATOR [policy flags]";
      "  adabasic program compile FILE.abas …  (alias for compile)";
      "  adabasic compile-contract FILE.abas --validator Vesting --beneficiary-hex HEX --deadline INTEGER -o OUT.uplc [--emit-flat]";
      "  adabasic compile-contract FILE.abas --validator Claim --beneficiary-hex HEX --deadline INTEGER --minimum INTEGER -o OUT.uplc [--emit-flat]";
      "  adabasic compile-contract FILE.abas --validator Cancel --custodian-hex HEX -o OUT.uplc [--emit-flat]";
      "  adabasic compile-contract FILE.abas --validator Authorize --signer-a-hex HEX --signer-b-hex HEX --signer-c-hex HEX -o OUT.uplc [--emit-flat]";
      "    compile-contract writes OUT.uplc, OUT.compact.uplc, and OUT.uplc.map.";
      "    --emit-flat additionally writes OUT.flat and OUT.double-cbor.hex.";
      "  adabasic eval FILE.abas [--tx-signer NAME] ... [--tx-validity-lower N]";
      "  adabasic cost FILE.abas";
      "  adabasic check FILE.abas";
      "  adabasic parse FILE.abas";
      "  adabasic explain FILE.abas";
      "  adabasic format FILE.abas";
      "  adabasic version";
      "  adabasic help";
      "  existing generic commands use the canonical CONTRACT route (compile, compile-contract, check, format, explain, eval, cost).";
      "  compile --mode filters by residual-honesty mode: host or residual." ]

(** W5-008: the [--mode=host|residual] filter selects which residual-honesty
    mode [compile] reports/admits.

    - [Mode_host] — the compiler decides accept/reject (host fold); only a
      [Host_fold] artifact satisfies it.
    - [Mode_residual] — the on-chain CEK decides via a primop list walk; only a
      [Residual] artifact satisfies it.
    - [Mode_any] — default: no filter, any artifact reports its own mode. *)
type mode_filter = Mode_host | Mode_residual | Mode_any

let mode_filter_of_string = function
  | "host" | "host-fold" -> Ok Mode_host
  | "residual" -> Ok Mode_residual
  | _ -> Error "adabasic compile --mode: expected host|residual"

(** Map a stamped artifact [residual_mode] to the honest short label printed
    on the compile/cost summary line. Falls back to ["host-fold"] for legacy
    artifacts that predate W5-014 (the [None] case): a residual program is
    always stamped [Some Residual] by [Residual.config_for], so [None] can
    only be a host fold. *)
let mode_label (arts : Backend_artifacts.t) : string =
  (* Short filter label (legacy --mode=host|residual). *)
  match arts.residual_mode with
  | Some Backend_artifacts.Host_fold -> "host-fold"
  | Some Backend_artifacts.Residual -> "residual"
  | Some Backend_artifacts.Fixture_residual -> "fixture-residual"
  | None -> "host-fold"

(** W8-004 bracketed honesty stamp for compile summaries. *)
let mode_stamp (arts : Backend_artifacts.t) : string =
  Backend_artifacts.cli_stamp_of_option arts.residual_mode

(** Does [filter] admit [arts]'s stamped residual mode?

    - [Mode_host] admits [Host_fold] (and legacy [None], which is a host fold)
      but {e rejects} a genuine [Residual] artifact.
    - [Mode_residual] admits [Residual] only.
    - [Mode_any] admits anything (no filter). *)
let mode_admits (filter : mode_filter) (arts : Backend_artifacts.t) : bool =
  match (filter, arts.residual_mode) with
  | Mode_any, _ -> true
  | Mode_host, Some Residual -> false
  | Mode_host, _ -> true
  | Mode_residual, Some Residual -> true
  | Mode_residual, _ -> false

let write_text ~path text =
  Out_channel.with_open_text path (fun oc ->
      output_string oc text;
      if text = "" || text.[String.length text - 1] <> '\n' then
        output_char oc '\n')

let write_uplc ~path_opt text =
  match path_opt with
  | None ->
      print_string text;
      if text = "" || text.[String.length text - 1] <> '\n' then print_newline ()
  | Some path -> write_text ~path text

(** Match [write_text]/[write_uplc] final-newline normalization for install
    payloads (bytes are written verbatim by [Adabasic_contract_install]). *)
let with_final_newline text =
  if text = "" || text.[String.length text - 1] <> '\n' then text ^ "\n" else text

let pending_text ~path text =
  {
    Adabasic_contract_install.path;
    contents = Bytes.of_string (with_final_newline text);
  }

(** Follow symlinks ([Unix.stat]) so a symlink [-o] that resolves to the
    source inode is still detected as an alias. [ENOENT] means "not present,
    therefore not the same file". Any other [stat] failure (notably [ENOTDIR]
    when [-o] nests under a regular file) is a path error — never silently
    treated as non-identity. *)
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

(** Resolve a publication name as far as the filesystem permits. Existing
    paths use their real path. For a new destination, resolve its parent and
    retain the basename. This closes aliases such as [out] versus [./out]
    before compilation starts. *)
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

(** Refuse [-o] that aliases the source path (same string or same inode,
    including symlink-to-source) before any artifact write. Pathological
    output paths that cannot be [stat]'d (e.g. [SOURCE/child] when [SOURCE]
    is a regular file → [ENOTDIR]) become controlled [Error]s, not fatals. *)
let reject_source_output_alias ~source ~output =
  if String.equal source output then
    Error
      "adabasic compile: refusing to overwrite source (-o aliases the input \
       file)"
  else
    match same_file_identity source output with
    | Error message ->
        Error
          (Printf.sprintf
             "adabasic compile: cannot publish to output path (%s)" message)
    | Ok true ->
        Error
          "adabasic compile: refusing to overwrite source (-o aliases the \
           input file)"
    | Ok false -> Ok ()

let reject_source_map_alias ~source ~map_path =
  if String.equal source map_path then
    Error
      "adabasic compile: refusing to overwrite source (source-map path \
       aliases the input file)"
  else
    match same_file_identity source map_path with
    | Error message ->
        Error
          (Printf.sprintf
             "adabasic compile: cannot publish to source-map path (%s)" message)
    | Ok true ->
        Error
          "adabasic compile: refusing to overwrite source (source-map path \
           aliases the input file)"
    | Ok false -> Ok ()

let publish_file_artifacts ~source ~uplc_path ~uplc_text ~map_opt =
  match reject_source_output_alias ~source ~output:uplc_path with
  | Error _ as err -> err
  | Ok () -> (
      match map_opt with
      | None ->
          Adabasic_contract_install.install
            [ pending_text ~path:uplc_path uplc_text ]
      | Some (map_path, map_json) -> (
          match reject_source_map_alias ~source ~map_path with
          | Error _ as err -> err
          | Ok () ->
              Adabasic_contract_install.install
                [
                  pending_text ~path:uplc_path uplc_text;
                  pending_text ~path:map_path map_json;
                ]))

let read_stdin () = In_channel.input_all stdin

(** Read a source file, or stdin when [path] is ["-"]. Mirrors the convention
    used by Cabol's own CLI entry points. *)
let read_file path =
  if path = "-" then Ok (read_stdin ())
  else
    try Ok (In_channel.with_open_text path In_channel.input_all)
    with Sys_error msg -> Error msg

let default_uplc_path (src : string) : string =
  let base =
    if Filename.check_suffix src ".abas" then Filename.chop_suffix src ".abas"
    else if Filename.check_suffix src ".txt" then Filename.chop_suffix src ".txt"
    else src
  in
  base ^ ".uplc"

let cmd_version () =
  print_endline version_string;
  0

let reject_legacy_program ~command ~filename source =
  match Adabasic_canonical_cli.route_source ~filename source with
  | Adabasic_canonical_cli.Legacy_program ->
      prerr_string (Adabasic_canonical_cli.legacy_retire_message ~command);
      true
  | Adabasic_canonical_cli.Canonical | Adabasic_canonical_cli.Narrowing -> false

let cmd_parse path =
  match read_file path with
  | Error msg ->
      prerr_endline msg;
      1
  | Ok src when reject_legacy_program ~command:"parse" ~filename:path src -> 1
  | Ok src -> (
      match Syntax_parser.parse ~filename:path src with
      | Error error ->
          prerr_endline (Syntax_parser.error_to_string error);
          1
      | Ok program ->
          print_string (Adabasic_canonical_cli.parse_summary program);
          0)

let cmd_explain path =
  match read_file path with
  | Error msg ->
      prerr_endline msg;
      1
  | Ok src when reject_legacy_program ~command:"explain" ~filename:path src -> 1
  | Ok src -> (
      match Adabasic_canonical_cli.explain_source ~filename:path src with
      | Error error ->
          prerr_endline (Syntax.error_to_string error);
          1
      | Ok explanation ->
          print_string explanation;
          0)

let cmd_format path =
  match read_file path with
  | Error msg ->
      prerr_endline msg;
      1
  | Ok src when reject_legacy_program ~command:"format" ~filename:path src -> 1
  | Ok src -> (
      match Adabasic_canonical_cli.format_source ~filename:path src with
      | Error error ->
          prerr_endline (Syntax_parser.error_to_string error);
          1
      | Ok formatted ->
          print_string formatted;
          0)

(** Compile [path]; write UPLC (stdout or [-o]); optional [.map] sidecar.
    When [~blueprint], emit one [Adabasic.blueprint_stub_json] line on stdout
    after the UPLC (A5). When [~blueprint] and compile produced no artifacts,
    emit a one-line error marker (mirrors PasCard [cmd_compile]).

    W5-008: prints a [mode=<host-fold|residual|fixture-residual>] label on the
    summary line, read from the artifact's stamped [residual_mode] — not from a
    source-text heuristic. So [REQUIRE MAP_SUM]/[REQUIRE TX_OUTPUT_SUM] (which
    look like plain REQUIRE lines but route to the on-chain walk) report
    [mode=residual], while a constant [REQUIRE x > 0] host-fold reports
    [mode=host-fold]. When [--mode=host|residual] is set, a program whose
    stamped mode does not match is rejected with exit 1. *)
let cmd_compile ?(command = "compile") path out_opt ~source_map ~blueprint ~mode
    ~family_diagnostic =
  match read_file path with
  | Error msg ->
      prerr_endline msg;
      1
  | Ok src when reject_legacy_program ~command ~filename:path src -> 1
  | Ok src ->
      (* Select the published UPLC path once: explicit [-o], else
         [default_uplc_path] when [--source-map], else stdout-only. Reuse for
         source-map stamping and artifact publication. *)
      let uplc_path =
        match out_opt with
        | Some p -> Some p
        | None when source_map -> Some (default_uplc_path path)
        | None -> None
      in
      let out =
        match uplc_path with
        | Some output ->
            Adabasic_canonical_cli.compile_source_for_output ~output_file:output
              ~filename:path src
        | None -> Adabasic_canonical_cli.compile_source ~filename:path src
      in
      let emit_blueprint () =
        if blueprint then
          match Adabasic.blueprint_stub_json ~title:(Filename.basename path) out
          with
          | Some bp -> print_endline bp
          | None ->
              print_endline
                {|{"ok":false,"adabasicStub":true,"error":"no artifacts"}|}
      in
      if Diagnostic.has_error out.diagnostics then (
        if family_diagnostic then (
          emit_machine_diagnostic out.diagnostics;
          1)
        else (
          print_diagnostics out.diagnostics;
          emit_blueprint ();
          1))
      else
        match out.artifacts with
        | None ->
            prerr_endline
              "adabasic: compile produced no artifacts without Error \
               diagnostics (internal)";
            print_diagnostics out.diagnostics;
            emit_blueprint ();
            1
        | Some arts ->
            let lbl = mode_label arts in
            (* W5-008 [--mode] filter: reject a program whose stamped mode does
               not match {e before} writing any UPLC, so a rejected program
               leaves no half-written artifact. The filter is checked against
               the artifact's real mode, not a source-text guess. *)
            if not (mode_admits mode arts) then begin
              Printf.eprintf
                "adabasic compile: --mode=%s rejects this program \
                 (stamped mode=%s)\n"
                (match mode with
                 | Mode_host -> "host"
                 | Mode_residual -> "residual"
                 | Mode_any -> "any")
                lbl;
              print_diagnostics out.diagnostics;
              1
            end
            else begin
              match uplc_path with
              | None ->
                  (* Stdout-only compilation: unchanged UPLC emit path. *)
                  write_uplc ~path_opt:None arts.uplc_text;
                  Printf.printf "uplc_text length: %d mode=%s stamp=%s ok\n"
                    (String.length arts.uplc_text) lbl (mode_stamp arts);
                  emit_blueprint ();
                  print_diagnostics out.diagnostics;
                  0
              | Some uplc -> (
                  let map_prep =
                    if not source_map then Ok None
                    else
                      match arts.source_map_v3 with
                      | Some map_json -> Ok (Some (uplc ^ ".map", map_json))
                      | None ->
                          Error
                            "adabasic compile: --source-map requested but \
                             backend returned no source_map_v3"
                  in
                  match map_prep with
                  | Error msg ->
                      prerr_endline msg;
                      1
                  | Ok map_opt -> (
                      match
                        publish_file_artifacts ~source:path ~uplc_path:uplc
                          ~uplc_text:arts.uplc_text ~map_opt
                      with
                      | Error msg ->
                          prerr_endline msg;
                          1
                      | Ok () ->
                          Printf.printf
                            "uplc_text length: %d mode=%s stamp=%s ok\n"
                            (String.length arts.uplc_text) lbl
                            (mode_stamp arts);
                          emit_blueprint ();
                          print_diagnostics out.diagnostics;
                          0))
            end

type public_compile_profile = {
  source : string;
  pretty : string;
  compact : string;
  source_map : string;
  fingerprint : string;
  blueprint : string;
}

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
                       "adabasic compile: cannot validate %s and %s (%s)"
                       left_label right_label message)
              | Ok true ->
                  Error
                    (Printf.sprintf
                       "adabasic compile: %s aliases %s; source and all five outputs must be distinct"
                       right_label left_label)
              | Ok false -> compare tail)
        in
        compare rest
  in
  pairs paths

let validate_public_blueprint ~expected_title ~expected_fingerprint
    ~expected_compiled_code ~expected_uplc_chars blueprint =
  try
    match Yojson.Safe.from_string blueprint with
    | `Assoc fields ->
        let validator =
          match List.assoc_opt "validators" fields with
          | Some (`List [ `Assoc validator ]) -> Some validator
          | _ -> None
        in
        (match List.assoc_opt "adabasicStub" fields, validator with
        | Some (`Bool false), Some validator ->
            let field name = List.assoc_opt name fields
            and validator_field name = List.assoc_opt name validator in
            if field "buildFingerprint" <> Some (`String expected_fingerprint)
            then Error "adabasic: public blueprint fingerprint mismatch"
            else if validator_field "title" <> Some (`String expected_title) then
              Error "adabasic: public blueprint title mismatch"
            else if validator_field "sourceMapPresent" <> Some (`Bool true) then
              Error "adabasic: public blueprint source-map marker mismatch"
            else if
              validator_field "uplcTextChars" <> Some (`Int expected_uplc_chars)
            then Error "adabasic: public blueprint UPLC length mismatch"
            else (
              match validator_field "compiledCode" with
              | Some (`String "") ->
                  Error "adabasic: public blueprint has no compiled code"
              | Some (`String compiled)
                when String.equal compiled expected_compiled_code ->
                  Ok ()
              | Some (`String _) ->
                  Error "adabasic: public blueprint compiled code mismatch"
              | _ -> Error "adabasic: public blueprint has no compiled code")
        | _, Some validator -> (
            match List.assoc_opt "compiledCodeNote" validator with
            | Some (`String cause) ->
                Error ("adabasic: blueprint tool phase: " ^ cause)
            | _ -> Error "adabasic: public compile requires a non-stub CIP-57 blueprint")
        | _ -> Error "adabasic: public compile produced a malformed blueprint")
    | _ -> Error "adabasic: public compile produced a malformed blueprint"
  with Yojson.Json_error message ->
    Error
      ("adabasic: public compile produced a malformed blueprint: invalid JSON: "
      ^ message)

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

let compile_public_source (profile : public_compile_profile) source =
  without_compiler_chatter (fun () ->
      Adabasic_canonical_cli.compile_source_for_output
        ~output_file:profile.pretty ~filename:profile.source source)

let map_names_exact_paths profile map =
  try
    match Yojson.Safe.from_string map with
    | `Assoc fields ->
        List.assoc_opt "file" fields = Some (`String profile.pretty)
        && List.assoc_opt "sources" fields
           = Some (`List [ `String profile.source ])
    | _ -> false
  with Yojson.Json_error _ -> false

let map_is_coherent profile uplc_text map =
  map_names_exact_paths profile map
  &&
  match
    Source_map_v3_reader.validate_generated_text
      ~empty_policy:Source_map_v3_reader.Require_nonempty
      ~generated_text:uplc_text map
  with
  | Ok _ -> true
  | Error _ -> false

let map_is_fabricated map =
  try
    match Yojson.Safe.from_string map with
    | `Assoc fields ->
        List.assoc_opt "names" fields
        = Some (`List [ `String "adabasic-public-entry" ])
    | _ -> false
  with Yojson.Json_error _ -> false

let validate_public_source_map profile artifacts =
  match artifacts.Backend_artifacts.source_map_v3 with
  | None -> Error "adabasic: public compile produced no source map"
  | Some map when map_is_fabricated map ->
      Error "adabasic: public compile rejected a fabricated source map"
  | Some map when map_is_coherent profile artifacts.uplc_text map -> Ok map
  | Some _ ->
      Error "adabasic: public compile produced an incoherent source map"

let replace_json_field name value fields =
  (name, value) :: List.remove_assoc name fields

let fabricate_source_map_for_test map =
  try
    match Yojson.Safe.from_string map with
    | `Assoc fields ->
        `Assoc
          (replace_json_field "names"
             (`List [ `String "adabasic-public-entry" ]) fields)
        |> Yojson.Safe.to_string
    | _ -> map
  with Yojson.Json_error _ -> map

let public_profile_test_fault () =
  Sys.getenv_opt "ADABASIC_PUBLIC_PROFILE_TEST_FAULT"

let inject_map_fault artifacts =
  match public_profile_test_fault (), artifacts.Backend_artifacts.source_map_v3 with
  | Some "missing-map", _ -> { artifacts with source_map_v3 = None }
  | Some "fabricated-map", Some map ->
      { artifacts with source_map_v3 = Some (fabricate_source_map_for_test map) }
  | _ -> artifacts

let public_blueprint ~title artifacts compiled_code =
  Printf.sprintf
    {|{"preamble":{"title":"%s","description":"AdaBasic CIP-57 blueprint (double-CBOR hex via pluc flat encode)","version":"%s","plutusVersion":"v3","license":"Apache-2.0","language":"%s"},"validators":[{"title":"%s","compiledCode":"%s","compiledCodeNote":"double-CBOR hex via pluc flat encode","sourceMapPresent":true,"uplcTextChars":%d}],"definitions":{},"adabasicStub":false,"buildFingerprint":"%s"}|}
    (Adabasic.json_escape title) Adabasic.language_version Adabasic.language_id
    (Adabasic.json_escape title) (Adabasic.json_escape compiled_code)
    (String.length artifacts.Backend_artifacts.uplc_text)
    (Adabasic.json_escape artifacts.build_fingerprint)

let inject_blueprint_fault blueprint =
  match public_profile_test_fault () with
  | Some "malformed-blueprint" -> "{"
  | Some ("empty-compiled-code" | "mismatched-compiled-code" as fault) -> (
      try
        match Yojson.Safe.from_string blueprint with
        | `Assoc fields ->
            let replacement =
              if String.equal fault "empty-compiled-code" then "" else "00"
            in
            let validators =
              match List.assoc_opt "validators" fields with
              | Some (`List [ `Assoc validator ]) ->
                  `List
                    [ `Assoc
                        (replace_json_field "compiledCode"
                           (`String replacement) validator) ]
              | value -> Option.value value ~default:(`List [])
            in
            `Assoc (replace_json_field "validators" validators fields)
            |> Yojson.Safe.to_string
        | _ -> blueprint
      with Yojson.Json_error _ -> blueprint)
  | Some "mismatched-fingerprint" -> (
      try
        match Yojson.Safe.from_string blueprint with
        | `Assoc fields ->
            `Assoc
              (replace_json_field "buildFingerprint" (`String "mismatch")
                 fields)
            |> Yojson.Safe.to_string
        | _ -> blueprint
      with Yojson.Json_error _ -> blueprint)
  | _ -> blueprint

let bracketed_diagnostic_code message =
  match String.index_opt message '[' with
  | None -> None
  | Some left -> (
      match String.index_from_opt message (left + 1) ']' with
      | None -> None
      | Some right ->
          let code = String.sub message (left + 1) (right - left - 1) in
          if String.starts_with ~prefix:"ABAS-" code then Some code else None)

(** The parser compatibility outcome wraps failures in [ABAS-CHECK]. The
    family wire protocol keeps its native inner parser code. Typing outcomes
    already carry their native checker code. *)
let public_machine_diagnostics diagnostics =
  List.map
    (fun (diagnostic : Diagnostic.t) ->
      match diagnostic.origin, diagnostic.code with
      | Diagnostic.Parser, "ABAS-CHECK" -> (
          match bracketed_diagnostic_code diagnostic.message with
          | Some code -> { diagnostic with code }
          | None -> diagnostic)
      | _ -> diagnostic)
    diagnostics

(** Compile the exact installed family profile and publish its five outputs as
    one transaction.  Compilation, compact/map/blueprint validation, and
    destination preflight all finish before the first destination changes. *)
let cmd_compile_public_profile (profile : public_compile_profile) =
  match reject_public_profile_aliases profile with
  | Error message ->
      prerr_endline message;
      2
  | Ok () -> (match read_file profile.source with
  | Error message ->
      prerr_endline message;
      2
  | Ok source ->
      let outcome = compile_public_source profile source in
      if Diagnostic.has_error outcome.diagnostics then (
        emit_machine_diagnostic (public_machine_diagnostics outcome.diagnostics);
        2)
      else
        match outcome.artifacts with
        | None ->
            prerr_endline
              "adabasic: public compile produced no artifacts without Error diagnostics";
            2
        | Some raw_artifacts ->
            let artifacts = inject_map_fault raw_artifacts in
            (match validate_public_source_map profile artifacts with
            | Error message ->
                prerr_endline message;
                2
            | Ok source_map -> (
            match
              ( artifacts.uplc_compact_text,
                Adabasic.pluc_flat_encode artifacts.uplc_text )
            with
            | None, _ ->
                prerr_endline
                  "adabasic: public compile produced no compact UPLC";
                2
            | _, Error cause ->
                prerr_endline
                  ("adabasic: blueprint tool phase: compiledCode unavailable: "
                  ^ cause);
                2
            | Some compact, Ok flat ->
                let expected_compiled_code =
                  Cabol_common.Cip57.double_cbor_wrap_hex flat
                in
                let title = Filename.basename profile.source in
                let blueprint =
                  public_blueprint ~title artifacts expected_compiled_code
                  |> inject_blueprint_fault
                in
                (match
                   validate_public_blueprint ~expected_title:title
                     ~expected_fingerprint:artifacts.build_fingerprint
                     ~expected_compiled_code
                     ~expected_uplc_chars:(String.length artifacts.uplc_text)
                     blueprint
                 with
                | Error message ->
                    prerr_endline message;
                    2
                | Ok () ->
                  match
                    Adabasic_contract_install.install
                      [ pending_text ~path:profile.pretty artifacts.uplc_text;
                        pending_text ~path:profile.compact compact;
                        pending_text ~path:profile.source_map source_map;
                        pending_text ~path:profile.fingerprint
                          artifacts.build_fingerprint;
                        pending_text ~path:profile.blueprint blueprint ]
                  with
                  | Ok () -> 0
                  | Error message ->
                      prerr_endline message;
                      2))))

(** Parse + compile; print ok/fail diagnostics only (no UPLC emit).

    2026-08-28: canonical CONTRACT sources are checked STATICALLY
    (parse + Basic_check). The retirement had rerouted [check] through the
    full compile, which conflated checking with lowering and refused every
    teaching CONTRACT whose statements have no residual artifact — the
    structured-property sample among them. Narrowing sources keep the
    compile-based check: their grammar has no separate static checker. *)
let cmd_check path ~family_diagnostic =
  match read_file path with
  | Error msg ->
      prerr_endline msg;
      1
  | Ok src when reject_legacy_program ~command:"check" ~filename:path src -> 1
  | Ok src -> (
      match Adabasic_canonical_cli.route_source ~filename:path src with
      | Adabasic_canonical_cli.Canonical -> (
          let checked =
            match Syntax_parser.parse ~filename:path src with
            | Error error ->
                Error (Adabasic_canonical_cli.check_error_outcome error)
            | Ok program -> (
                match Basic_check.check program with
                | Ok contract -> Ok contract
                | Error error ->
                    Error (Adabasic_canonical_cli.typing_error_outcome error))
          in
          match checked with
          | Ok _ ->
              print_endline (Printf.sprintf "ok: %s" path);
              0
          | Error out ->
              if family_diagnostic then (
                emit_machine_diagnostic out.diagnostics;
                1)
              else (
                prerr_endline (Printf.sprintf "fail: %s" path);
                print_diagnostics out.diagnostics;
                1))
      | _ -> (
      let out = Adabasic_canonical_cli.compile_source ~filename:path src in
      if Diagnostic.has_error out.diagnostics then (
        if family_diagnostic then (
          emit_machine_diagnostic out.diagnostics;
          1)
        else (
          prerr_endline (Printf.sprintf "fail: %s" path);
          print_diagnostics out.diagnostics;
          1))
      else
        match out.artifacts with
        | None ->
            prerr_endline (Printf.sprintf "fail: %s" path);
            prerr_endline
              "adabasic check: no artifacts without Error diagnostics (internal)";
            print_diagnostics out.diagnostics;
            1
        | Some _ ->
            print_endline (Printf.sprintf "ok: %s" path);
            0))

(** Eval: parse + compile + run [Eval_reference] over the compiled artifact.

    This is the {e residual} invoke path. 2026-08-22 (adversarial review):
    eval used to run the legacy host fold, whose [Require_cardano] case
    errors — so every policy source the compiler accepts (HAS_SIGNER /
    TX_LOWER_BOUND / VALUE_PAID_TO / SIGNER_COUNT / ALWAYS_ACCEPT) printed
    "reject" / exit 2. Eval now shares [Surface.parse_and_compile] with
    [compile] (agreement by construction) and observes the artifact with the
    reference CEK evaluator over a teaching ScriptContext stand-in.

    Context flags (all optional): [--tx-signer NAME] (repeatable) supplies
    ScriptContext signatories; [--tx-validity-lower N] the validity range
    lower bound. Defaults are the {e vacuous} context — no signers, lower
    bound 0 — under which every signer/deadline/payment demand honestly
    fails. Verdict: accept (exit 0) / reject (exit 2, including runtime
    error — on Cardano an evaluation error {e is} a validation failure) /
    unsupported (exit 3). A compile failure is a compile failure: diagnostics
    on stderr, exit 1 — the same exit code [compile] uses, never a fabricated
    verdict. *)
let cmd_eval path ctx_args =
  let rec parse_ctx acc = function
    | [] -> Ok acc
    | "--tx-signer" :: [] -> Error "adabasic eval: --tx-signer requires a value"
    | "--tx-signer" :: name :: rest -> (
        (* Same normalization as a source HAS_SIGNER operand: a 56-hex
           literal is a real keyhash and decodes to its 28 bytes, so
           [--tx-signer <56-hex>] can satisfy a source keyhash; anything else
           is compared as raw bytes (teaching names). *)
        match
          Cabol_backend.Residual_line_dsl.normalize_source_keyhash ~line:0 name
        with
        | Ok key ->
            parse_ctx
              { acc with
                Surface.eval_signatories =
                  acc.Surface.eval_signatories @ [ key ] }
              rest
        | Error (msg, _) -> Error ("adabasic eval: --tx-signer: " ^ msg))
    | "--tx-validity-lower" :: [] ->
        Error "adabasic eval: --tx-validity-lower requires a value"
    | "--tx-validity-lower" :: value :: rest -> (
        match int_of_string_opt value with
        | None ->
            Error
              (Printf.sprintf
                 "adabasic eval: --tx-validity-lower expects an integer, got %S"
                 value)
        | Some n -> parse_ctx { acc with Surface.eval_validity_lower = n } rest)
    | flag :: _ ->
        Error (Printf.sprintf "adabasic eval: unknown flag %S" flag)
  in
  match read_file path with
  | Error msg ->
      prerr_endline msg;
      1
  | Ok src when reject_legacy_program ~command:"eval" ~filename:path src -> 2
  | Ok src -> (
      match parse_ctx Surface.default_eval_context ctx_args with
      | Error msg ->
          prerr_endline msg;
          1
      | Ok ctx -> (
          let out = Adabasic_canonical_cli.compile_source ~filename:path src in
          if Diagnostic.has_error out.diagnostics then (
            print_diagnostics out.diagnostics;
            1)
          else
            match out.artifacts with
            | None ->
                prerr_endline "adabasic eval: compile produced no artifacts";
                1
            | Some arts -> (
                let ev =
                  Eval_reference.evaluate_validator_with_data arts
                    (Surface.eval_context_data ctx)
                in
                let verdict =
                  if Eval_reference.is_unit_success ev then "accept" else "reject"
                in
                Printf.printf "eval: %s (%s) mode=%s\n" verdict
                  (Eval_reference.string_of_outcome ev)
                  (mode_label arts);
                if Eval_reference.is_unit_success ev then 0
                else if Eval_reference.is_failure ev then 2
                else 3)))

(** Cost: parse + compile + measure ledger cost via [pluc --costs-stdout].

    Reports Cardano execution units (CPU steps + memory units) — the metric
    CABOL performance is measured in. Requires [pluc] on PATH (nix develop).
    Exits 0 on a measured cost, 1 on compile error or missing [pluc]. *)
let cmd_cost path =
  match read_file path with
  | Error msg ->
      prerr_endline msg;
      1
  | Ok src when reject_legacy_program ~command:"cost" ~filename:path src -> 1
  | Ok src -> (
      match
        Adabasic_canonical_cli.cost_source ~filename:path src
          { eval_signatories = []; eval_validity_lower = 0 }
      with
      | Error msg ->
          prerr_endline ("adabasic cost: " ^ msg);
          1
      | Ok (cpu, mem) ->
          let out = Adabasic_canonical_cli.compile_source ~filename:path src in
          let arts = Option.get out.artifacts in
          let cpu_s = match cpu with Some n -> string_of_int n | None -> "?" in
          let mem_s = match mem with Some n -> string_of_int n | None -> "?" in
          Printf.printf "cost: cpu=%s mem=%s (mode=%s stamp=%s)\n" cpu_s mem_s
            (mode_label arts) (mode_stamp arts);
          0)

(** Parse [compile FILE [-o OUT] [--source-map] [--blueprint] [--mode=HOST|RESIDUAL]].

    [--mode] filters by the artifact's stamped residual-honesty mode (W5-008):
    [host] admits only host-fold programs; [residual] admits only residual
    programs. Omitted ⇒ [Mode_any] (report the program's own mode, no filter). *)
let parse_compile_args (args : string list) :
    (string * string option * bool * bool * mode_filter * bool, string) result =
  let rec loop path out source_map blueprint mode family_diagnostic = function
    | [] -> (
        match path with
        | None -> Error "adabasic compile: missing FILE.abas"
        | Some p ->
            Ok (p, out, source_map, blueprint, mode, family_diagnostic))
    | "-o" :: out_path :: rest ->
        if out <> None then Error "adabasic compile: duplicate -o"
        else loop path (Some out_path) source_map blueprint mode family_diagnostic
          rest
    | "-o" :: [] -> Error "adabasic compile: -o requires an argument"
    | "--source-map" :: rest ->
        if source_map then Error "adabasic compile: duplicate --source-map"
        else loop path out true blueprint mode family_diagnostic rest
    | "--blueprint" :: rest ->
        if blueprint then Error "adabasic compile: duplicate --blueprint"
        else loop path out source_map true mode family_diagnostic rest
    | "--family-diagnostic" :: rest ->
        if family_diagnostic then
          Error "adabasic compile: duplicate --family-diagnostic"
        else loop path out source_map blueprint mode true rest
    | "--mode" :: m :: rest -> (
        if mode <> Mode_any then Error "adabasic compile: duplicate --mode"
        else
          match mode_filter_of_string (String.lowercase_ascii m) with
          | Error _ as e -> e
          | Ok mf ->
              loop path out source_map blueprint mf family_diagnostic rest)
    | "--mode" :: [] ->
        Error "adabasic compile: --mode requires an argument"
    | flag :: rest
      when String.length flag > 7 && String.sub flag 0 7 = "--mode=" -> (
        let m = String.sub flag 7 (String.length flag - 7) in
        if mode <> Mode_any then Error "adabasic compile: duplicate --mode"
        else
          match mode_filter_of_string (String.lowercase_ascii m) with
          | Error _ as e -> e
          | Ok mf ->
              loop path out source_map blueprint mf family_diagnostic rest)
    | "--mode=" :: _ ->
        Error "adabasic compile: --mode requires an argument (host|residual)"
    | flag :: _ when String.length flag > 1 && flag.[0] = '-' ->
        Error (Printf.sprintf "adabasic compile: unknown flag %S" flag)
    | file :: rest ->
        if path <> None then Error "adabasic compile: unexpected extra argument"
        else
          loop (Some file) out source_map blueprint mode family_diagnostic rest
  in
  loop None None false false Mode_any false args

let parse_public_compile_args (args : string list) :
    (public_compile_profile, string) result =
  let duplicate flag = Error ("adabasic compile: duplicate " ^ flag) in
  let missing flag =
    Error ("adabasic compile: " ^ flag ^ " requires an argument")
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
              "adabasic compile: public profile requires --family-diagnostic"
        | None, _, _, _, _, _, _ ->
            Error "adabasic compile: missing --source"
        | _, None, _, _, _, _, _ -> Error "adabasic compile: missing --out"
        | _, _, None, _, _, _, _ ->
            Error "adabasic compile: missing --compact-out"
        | _, _, _, None, _, _, _ -> Error "adabasic compile: missing --map"
        | _, _, _, _, None, _, _ ->
            Error "adabasic compile: missing --fingerprint"
        | _, _, _, _, _, None, _ ->
            Error "adabasic compile: missing --blueprint")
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
             "adabasic compile: unknown public-profile flag %S" flag)
    | argument :: _ ->
        Error
          (Printf.sprintf
             "adabasic compile: unexpected public-profile argument %S"
             argument)
  in
  loop None None None None None None false args

let run_legacy_compile ~command args =
  match parse_compile_args args with
  | Error msg ->
      prerr_endline msg;
      1
  | Ok (path, out_opt, source_map, blueprint, mode, family_diagnostic) ->
      cmd_compile ~command path out_opt ~source_map ~blueprint ~mode
        ~family_diagnostic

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
  | _ :: "parse" :: path :: [] -> cmd_parse path
  | _ :: "parse" :: _ ->
      prerr_endline "Usage: adabasic parse FILE.abas";
      1
  | _ :: "explain" :: path :: [] -> cmd_explain path
  | _ :: "explain" :: _ ->
      prerr_endline "Usage: adabasic explain FILE.abas";
      1
  | _ :: "format" :: path :: [] -> cmd_format path
  | _ :: "format" :: _ ->
      prerr_endline "Usage: adabasic format FILE.abas";
      1
  | _ :: "check" :: "--family-diagnostic" :: path :: [] ->
      cmd_check path ~family_diagnostic:true
  | _ :: "check" :: path :: [] -> cmd_check path ~family_diagnostic:false
  | _ :: "check" :: _ ->
      prerr_endline "Usage: adabasic check FILE.abas";
      1
  | _ :: "eval" :: path :: rest -> cmd_eval path rest
  | _ :: "eval" :: _ ->
      prerr_endline "Usage: adabasic eval FILE.abas [--tx-signer NAME] ... [--tx-validity-lower N]";
      1
  | _ :: "cost" :: path :: [] -> cmd_cost path
  | _ :: "cost" :: _ ->
      prerr_endline "Usage: adabasic cost FILE.abas";
      1
  | _ :: "contract" :: "compile" :: rest -> Adabasic_contract_cli.run rest
  | _ :: "contract" :: "check" :: rest ->
      Adabasic_contract_cli.run ~operation:Adabasic_contract_cli.Check rest
  | _ :: "contract" :: "eval" :: rest ->
      Adabasic_contract_cli.run ~operation:Adabasic_contract_cli.Eval rest
  | _ :: "contract" :: "cost" :: rest ->
      Adabasic_contract_cli.run ~operation:Adabasic_contract_cli.Cost rest
  | _ :: "contract" :: "format" :: rest ->
      Adabasic_contract_cli.run ~operation:Adabasic_contract_cli.Format rest
  | _ :: "contract" :: "explain" :: rest ->
      Adabasic_contract_cli.run ~operation:Adabasic_contract_cli.Explain rest
  | _ :: "program" :: "parse" :: path :: [] -> cmd_parse path
  | _ :: "program" :: "explain" :: path :: [] -> cmd_explain path
  | _ :: "program" :: "format" :: path :: [] -> cmd_format path
  | _ :: "program" :: "check" :: "--family-diagnostic" :: path :: [] ->
      cmd_check path ~family_diagnostic:true
  | _ :: "program" :: "check" :: path :: [] ->
      cmd_check path ~family_diagnostic:false
  | _ :: "program" :: "eval" :: path :: rest -> cmd_eval path rest
  | _ :: "program" :: "cost" :: path :: [] -> cmd_cost path
  | _ :: "program" :: "compile" :: rest ->
      run_legacy_compile ~command:"program compile" rest
  | _ :: "compile" :: rest ->
      if List.mem "--source" rest then
        (match parse_public_compile_args rest with
        | Error message ->
            prerr_endline message;
            2
        | Ok profile -> cmd_compile_public_profile profile)
      else run_legacy_compile ~command:"compile" rest
  | _ :: "compile-contract" :: rest -> Adabasic_contract_cli.run rest
  | _ :: other :: _ ->
      prerr_endline (Printf.sprintf "adabasic: unknown command %S" other);
      usage ();
      1

let () = exit (main ())
