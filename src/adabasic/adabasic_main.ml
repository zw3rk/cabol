(** AdaBasic CLI — line-oriented surface → UPLC + residual eval (W8).

    Public [adabasic compile FILE -o OUT.uplc] owns the product (GEN-8): a
    GEN-1 CONST signer CONTRACT compiles through the canonical CONTRACT
    parser and checker. [compile-contract] remains an optional overlay;
    [--validator Claim] on a Main source is a missing validator, not a
    factory-enum lecture.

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
      adabasic check [--unchecked=CLASS,...] [--checked=CLASS|all] FILE.abas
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

module Public_profile = Adabasic_public_profile_private

let print_diagnostics (diags : Diagnostic.t list) =
  List.iter (fun d -> prerr_endline (Diagnostic.to_string d)) diags

(** Lane 99 r21 (ADDENDUM 13(6)): [check] surfaces language warnings
    (ABAS-W codes) on the success path - today exactly the R1
    always-accept warning - so [check] and [compile] agree. Backend
    structural notes (BE-UPLC-STRUCT-W) stay compile-only; a Warning
    never changes the exit status. *)
let is_language_warning (d : Diagnostic.t) =
  d.Diagnostic.severity = Diagnostic.Warning
  && String.length d.Diagnostic.code >= 6
  && String.sub d.Diagnostic.code 0 6 = "ABAS-W"

let print_check_warnings (diags : Diagnostic.t list) =
  List.iter
    (fun d ->
      if is_language_warning d then prerr_endline (Diagnostic.to_string d))
    diags

let emit_machine_diagnostic diags =
  if Family_diagnostic_emit.emit_failure ~empty_stdout:true diags then ()
  else print_diagnostics diags

let version_string =
  Printf.sprintf "adabasic %s (language_id=%s)" Adabasic.language_version
    Adabasic.language_id

let usage () =
  List.iter prerr_endline
    [ "Usage:";
      "  adabasic compile FILE.abas [-o OUT.uplc] [--source-map] [--blueprint] [--mode=host|residual] [--params SIDECAR.json] [-O LEVEL | --no-optimize]";
      "  -O LEVEL is 0, 1, 2 or 3 (default 3). --no-optimize is -O0.";
      "  --unchecked=CLASS[,CLASS...] and --checked=CLASS|all (ledger-context, fault-guards, purpose, payload-shape, purpose-tag, scriptinfo-payload, txinfo-arity, txoutref-walk, field-kinds; --checked wins)";
      "  adabasic compile --family-diagnostic --source FILE.abas --out PRETTY --compact-out COMPACT --map MAP --fingerprint FINGERPRINT --blueprint BLUEPRINT [-O LEVEL]";
      "  adabasic contract compile FILE.abas --validator NAME [policy flags] -o OUT.uplc [--emit-flat]";
      "  adabasic contract check FILE.abas --validator VALIDATOR [policy flags]";
      "  adabasic contract eval FILE.abas --validator VALIDATOR [policy flags] [live-context flags]";
      "  adabasic contract cost FILE.abas --validator VALIDATOR [policy flags] [live-context flags]";
      "  adabasic contract format FILE.abas";
      "  adabasic contract explain FILE.abas --validator VALIDATOR [policy flags]";
      "  adabasic program compile FILE.abas …  (alias for compile)";
      "  adabasic compile-contract FILE.abas --validator NAME -o OUT.uplc [--emit-flat]";
      "    compile-contract writes OUT.uplc, OUT.compact.uplc, and OUT.uplc.map.";
      "    --validator NAME selects a VALIDATOR from the source (case-insensitive);";
      "    it is a source identifier, not a closed Vesting|Claim|Cancel|Authorize enum.";
      "    --emit-flat additionally writes OUT.flat and OUT.double-cbor.hex.";
      "  contract / compile-contract policy flags: --beneficiary-hex HEX --deadline INTEGER --minimum INTEGER --custodian-hex HEX --signer-a-hex HEX --signer-b-hex HEX --signer-c-hex HEX";
      "    (the flag set per factory policy; --validator NAME is a source identifier, not a closed enum)";
      "  adabasic eval FILE.abas [--tx-signer NAME] ... [--tx-validity-lower N]";
      "  adabasic cost FILE.abas";
      "  adabasic check [--unchecked=CLASS,...] [--checked=CLASS|all] FILE.abas";
      "  adabasic parse FILE.abas";
      "  adabasic explain FILE.abas";
      "  adabasic format FILE.abas";
      "  adabasic version";
      "  adabasic help";
      "  existing generic commands use the canonical CONTRACT route (compile, compile-contract, check, format, explain, eval, cost).";
      "  compile --mode filters by residual-honesty mode: host or residual.";
      "  compile/eval --params SIDECAR.json binds the canonical CONTEXT PARAMETER section from a deployment sidecar ({\"params\":[{\"name\":…,\"data\":\"<plutus-data cbor hex>\"}]}, declaration order; R4-P1 ABA-35 / SUB-PARAM-1: values live in the sidecar, never in source; the applied instance is the only deployable artifact)." ]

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

(* RT-A1: refuses both the retired legacy surface and sources that are not
   AdaBasic at all; each with its own verdict, never conflated. *)
let reject_legacy_program ~command ~filename source =
  match Adabasic_canonical_cli.route_source ~filename source with
  | Adabasic_canonical_cli.Legacy_program ->
      prerr_string (Adabasic_canonical_cli.legacy_retire_message ~command);
      true
  | Adabasic_canonical_cli.Not_adabasic ->
      prerr_string (Adabasic_canonical_cli.not_adabasic_message ~command);
      true
  | Adabasic_canonical_cli.Canonical | Adabasic_canonical_cli.Narrowing ->
      false

(* FAM-1 (lane 99 r19): older-route retirement is unconditional (no
   switch); the narrowing arm retires through [Residual_sc_surface], so
   no extra narrowing guard is installed on any CLI command. *)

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

(* B-5: a library file ([MODULE … END MODULE]) is neither a legacy PROGRAM
   nor a contract; say so plainly instead of the legacy-retire text. *)
let starts_with_module source =
  let noise line =
    let t = String.trim line in
    let upper = String.uppercase_ascii t in
    t = "" || t.[0] = '\'' || upper = "REM" || String.starts_with ~prefix:"REM " upper
  in
  match List.find_opt (fun line -> not (noise line))
          (String.split_on_char '\n' source) with
  | None -> false
  | Some line -> (
      match String.split_on_char ' ' (String.trim line) with
      | word :: _ -> String.uppercase_ascii word = "MODULE"
      | [] -> false)

let cmd_format path =
  match read_file path with
  | Error msg ->
      prerr_endline msg;
      1
  | Ok src when starts_with_module src ->
      prerr_endline
        ("[ABAS-CLI-MODULE-FILE] adabasic format: " ^ path
         ^ " is a MODULE … END MODULE library file; format takes a CONTRACT \
            file only and does not format modules");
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
    emit a one-line error marker naming the first Error diagnostic (DEF-I-06;
    mirrors PasCard [cmd_compile]).

    W5-008: prints a [mode=<host-fold|residual|fixture-residual>] label on the
    summary line, read from the artifact's stamped [residual_mode] — not from a
    source-text heuristic. So [REQUIRE MAP_SUM]/[REQUIRE TX_OUTPUT_SUM] (which
    look like plain REQUIRE lines but route to the on-chain walk) report
    [mode=residual], while a constant [REQUIRE x > 0] host-fold reports
    [mode=host-fold]. When [--mode=host|residual] is set, a program whose
    stamped mode does not match is rejected with exit 1. *)
let merged_policy ~filename source cli =
  match Syntax_parser.parse ~filename source with
  | Ok program ->
      Cabol_common.Check_policy.merge ~cli ~source:program.Syntax_ast.checks
  | Error _ -> Cabol_common.Check_policy.merge ~cli ~source:[]

let cmd_compile ?requested_optimization ?(command = "compile")
    ?(check_cli = Cabol_common.Check_policy.empty_cli) path out_opt ~source_map
    ~blueprint ~mode ~family_diagnostic ~params_path =
  match read_file path with
  | Error msg ->
      prerr_endline msg;
      1
  | Ok src when reject_legacy_program ~command ~filename:path src -> 1
  | Ok src ->
      let check_policy =
        Cabol_common.Check_policy.with_d2_for_level
          (Option.value requested_optimization
             ~default:Cabol_common.Optimization_level.default)
          (merged_policy ~filename:path src check_cli)
      in
      Cabol_common.Check_policy.report check_policy;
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
            Adabasic_canonical_cli.compile_source_for_output_with ?requested_optimization
              ~check_policy ~output_file:output
              ~filename:path ?script_params_path:params_path src
        | None ->
            Adabasic_canonical_cli.compile_source_with ?requested_optimization
              ~check_policy ~filename:path ?script_params_path:params_path src
      in
      Backend_config.warn_if_not_applied ~tool:"adabasic compile"
        ~requested:requested_optimization out.artifacts;
      let emit_blueprint () =
        if blueprint then
          match Adabasic.blueprint_stub_json ~title:(Filename.basename path) out
          with
          | Some bp ->
              print_endline
                (Cabol_common.Check_policy.annotate_json bp check_policy)
          | None ->
              (* DEF-I-06: no artifacts means the compile failed above. The
                 human diagnostics go to stderr, so this stdout line is what
                 a --blueprint consumer sees — name the first Error
                 diagnostic instead of the misleading bare "no artifacts". *)
              let error_summary =
                match
                  List.find_opt
                    (fun (d : Diagnostic.t) -> Diagnostic.has_error [ d ])
                    out.diagnostics
                with
                | Some d ->
                    let at =
                      match d.Diagnostic.primary with
                      | Some loc ->
                          Printf.sprintf "%s:%d:%d: " loc.Diagnostic.filename
                            loc.Diagnostic.line_start loc.Diagnostic.col_start
                      | None -> ""
                    in
                    Printf.sprintf "compile failed: %s[%s] %s" at
                      d.Diagnostic.code d.Diagnostic.message
                | None -> "no artifacts"
              in
              print_endline
                (Printf.sprintf
                   {|{"ok":false,"adabasicStub":true,"error":"%s"}|}
                   (Adabasic.json_escape error_summary))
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
                      | Some map_json ->
                          Ok
                            (Some
                               ( uplc ^ ".map",
                                 Cabol_common.Check_policy.annotate_json
                                   map_json check_policy ))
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

let compile_public_source ?requested_optimization ?check_policy
    (profile : public_compile_profile) source =
  without_compiler_chatter (fun () ->
      Adabasic_canonical_cli.compile_source_for_output_with ?requested_optimization
        ?check_policy ~output_file:profile.pretty ~filename:profile.source
        source)

let public_blueprint ~title artifacts compiled_code =
  Printf.sprintf
    {|{"preamble":{"title":"%s","description":"AdaBasic CIP-57 blueprint (double-CBOR hex via pluc flat encode)","version":"%s","plutusVersion":"v3","license":"Apache-2.0","language":"%s"},"validators":[{"title":"%s","compiledCode":"%s","compiledCodeNote":"double-CBOR hex via pluc flat encode","sourceMapPresent":true,"uplcTextChars":%d}],"definitions":{},"adabasicStub":false,"buildFingerprint":"%s"}|}
    (Adabasic.json_escape title) Adabasic.language_version Adabasic.language_id
    (Adabasic.json_escape title) (Adabasic.json_escape compiled_code)
    (String.length artifacts.Backend_artifacts.uplc_text)
    (Adabasic.json_escape artifacts.build_fingerprint)

(** Compile the exact installed family profile and publish its five outputs as
    one transaction.  Compilation, compact/map/blueprint validation, and
    destination preflight all finish before the first destination changes. *)
let cmd_compile_public_profile ?requested_optimization
    ?(check_cli = Cabol_common.Check_policy.empty_cli)
    (profile : public_compile_profile) =
  match reject_public_profile_aliases profile with
  | Error message ->
      prerr_endline message;
      2
  | Ok () -> (match read_file profile.source with
  | Error message ->
      prerr_endline message;
      2
  | Ok source ->
      let check_policy =
        Cabol_common.Check_policy.with_d2_for_level
          (Option.value requested_optimization
             ~default:Cabol_common.Optimization_level.default)
          (merged_policy ~filename:profile.source source check_cli)
      in
      Cabol_common.Check_policy.report check_policy;
      let outcome =
        compile_public_source ?requested_optimization ~check_policy profile
          source
      in
      if Diagnostic.has_error outcome.diagnostics then (
        emit_machine_diagnostic outcome.diagnostics;
        2)
      else
        match outcome.artifacts with
        | None ->
            prerr_endline
              "adabasic: public compile produced no artifacts without Error diagnostics";
            2
        | Some artifacts ->
            Backend_config.warn_if_not_applied ~tool:"adabasic compile"
              ~requested:requested_optimization outcome.artifacts;
            (match
               Public_profile.validate_public_source_map ~source:profile.source
                 ~pretty:profile.pretty artifacts
             with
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
                in
                (match
                   Public_profile.validate_public_blueprint
                     ~expected_title:title
                     ~expected_fingerprint:artifacts.build_fingerprint
                     ~expected_compiled_code
                     ~expected_uplc_chars:(String.length artifacts.uplc_text)
                     blueprint
                 with
                | Error message ->
                    prerr_endline message;
                    2
                | Ok () ->
                  let source_map =
                    Cabol_common.Check_policy.annotate_json source_map
                      check_policy
                  in
                  let blueprint =
                    Cabol_common.Check_policy.annotate_json blueprint
                      check_policy
                  in
                  match
                    Adabasic_contract_install.install
                      [ pending_text ~path:profile.pretty artifacts.uplc_text;
                        pending_text ~path:profile.compact compact;
                        pending_text ~path:profile.source_map source_map;
                        pending_text ~path:profile.fingerprint
                          artifacts.build_fingerprint;
                        pending_text ~path:profile.blueprint blueprint ]
                  with
                  | Ok () ->
                      (* Lane 99 r27 N1: the family profile surfaces
                         language warnings (ABAS-W codes, today exactly
                         the R1/R2 always-accept warning [ABAS-W2406]) on
                         success too — the machine protocol carries
                         errors only, so warnings stay human-readable on
                         stderr and never change the exit status. *)
                      print_check_warnings outcome.diagnostics;
                      0
                  | Error message ->
                      prerr_endline message;
                      2))))

(** Parse + compile; print ok/fail diagnostics only (no UPLC emit).

    2026-08-28: canonical CONTRACT sources are checked STATICALLY
    (parse + Basic_check). The retirement had rerouted [check] through the
    full compile, which conflated checking with lowering and refused every
    teaching CONTRACT whose statements have no residual artifact — the
    structured-property sample among them. PARITY GAP (lane 89 r2):
    narrowing sources take the compile-based check as on main (their
    grammar has no separate static checker).

    Lane 99 r9 (class (ii)): [check] is policy-aware exactly as [compile]
    is. The [--unchecked]/[--checked] flags use the shared
    [Check_policy.consume_compile] parser (same aliases and forms as
    [compile], not a copy); the in-source [PRAGMA SUPPRESS] directives merge
    through the shared [Check_policy.merge] (as [cmd_compile] merges them).
    Once the static check passes, [check] runs the same owning-route
    admission compile runs, so a program [compile] refuses under the same
    flags fails [check] with compile's code, text and span — and a program
    [compile] accepts under the same flags passes [check] too. *)
let cmd_check args ~family_diagnostic =
  match
    Cabol_common.Check_policy.consume_compile ~tool:"adabasic check"
      ~legacy_values:[] args
  with
  | Error status -> status
  | Ok (check_cli, rest) -> (
      let target =
        match rest with
        | [ path ] -> Some (path, family_diagnostic)
        | [ "--family-diagnostic"; path ] -> Some (path, true)
        | _ -> None
      in
      match target with
      | None ->
          (* Lane 99 r10 (review r9 N4): the fallback names the flags and
             the PRAGMA policy exactly as `compile` documents them
             ([usage] below). *)
          prerr_endline
            "Usage: adabasic check [--unchecked=CLASS,...] \
             [--checked=CLASS|all] FILE.abas";
          prerr_endline
            "  --unchecked/--checked take the same check classes as \
             compile (--checked wins);";
          prerr_endline
            "  in-source PRAGMA SUPPRESS directives merge as in compile.";
          1
      | Some (path, family_diagnostic) -> (
          let report_outcome (out : Compile.compile_outcome) =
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
                    "adabasic check: no artifacts without Error diagnostics \
                     (internal)";
                  print_diagnostics out.diagnostics;
                  1
              | Some _ ->
                  print_endline (Printf.sprintf "ok: %s" path);
                  print_check_warnings out.diagnostics;
                  0
          in
          match read_file path with
          | Error msg ->
              prerr_endline msg;
              1
          | Ok src when reject_legacy_program ~command:"check" ~filename:path src ->
              1
          | Ok src -> (
              (* Same policy [compile] runs under: the flag CLI merged with
                 the in-source PRAGMA directives, keyed to the effective
                 level ([check] takes no [-O], so the backend default, as a
                 bare [compile]). With no flags and no PRAGMA this is
                 exactly the previous default. *)
              let check_policy =
                Cabol_common.Check_policy.with_d2_for_level
                  Cabol_common.Optimization_level.default
                  (merged_policy ~filename:path src check_cli)
              in
              Cabol_common.Check_policy.report check_policy;
              match Adabasic_canonical_cli.route_source ~filename:path src with
              | Adabasic_canonical_cli.Canonical -> (
                  let checked =
                    match Syntax_parser.parse ~filename:path src with
                    | Error error ->
                        (* Lane 99 r10 (review r9 N1): the shared
                           parse-error home — the same admission order
                           `compile` uses, so `check` reports compile's
                           code, text and span. *)
                        Error
                          (Adabasic_canonical_cli
                           .canonical_parse_error_outcome error)
                    | Ok program -> (
                        (* Lane 99 r2 item 3 (q2 multi): report check-detected
                           refusals exactly as `compile` reports them (the
                           chain-equivalent and contract-route wraps), so the
                           two subcommands agree triple-for-triple.
                           Lane 99 r10 (USES siblings): the static pass
                           takes the importing filename exactly as
                           `compile` does (`compile_source_with` runs
                           `check_with_filename_detailed ~filename`), so a
                           file-backed sibling USES resolves the same way
                           and nowhere-USES text names the same tried
                           path — the same admission, not a special case. *)
                        match
                          Basic_check.check_with_filename_detailed
                            ~filename:path program
                        with
                        | Ok contract -> Ok contract
                        | Error detailed ->
                            Error
                              (Adabasic_canonical_cli.check_subcommand_outcome
                                 ~filename:path program detailed))
                  in
                  match checked with
                  | Error out -> report_outcome out
                  | Ok _ ->
                      (* The static check passed: run the same owning-route
                         admission compile runs, and mirror the outcome, so
                         [check] never passes a program [compile] refuses
                         under the same flags. *)
                      report_outcome
                        (Adabasic_canonical_cli.compile_source_with
                           ~check_policy ~filename:path src))
              | _ ->
                  report_outcome
                    (Adabasic_canonical_cli.compile_source_with ~check_policy
                       ~filename:path src))))

(** Eval: parse + compile + run [Eval_reference] over the compiled artifact.

    This is the {e residual} invoke path. 2026-08-22 (adversarial review):
    eval used to run the legacy host fold, whose [Require_cardano] case
    errors — so every policy source the compiler accepts (HAS_SIGNER /
    TX_LOWER_BOUND / VALUE_PAID_TO / SIGNER_COUNT / ALWAYS_ACCEPT) printed
    "reject" / exit 2. Eval now shares the canonical compile route
    ([Adabasic_canonical_cli.compile_source]) with [compile] (agreement by
    construction; L36: this comment previously named the retired
    [Surface.parse_and_compile]) and observes the artifact with the
    reference CEK evaluator over a teaching ScriptContext stand-in.

    Context flags (all optional): [--tx-signer NAME] (repeatable) supplies
    ScriptContext signatories; [--tx-validity-lower N] the validity range
    lower bound. Defaults are the {e vacuous} context — no signers, lower
    bound 0 — under which every signer/deadline/payment demand honestly
    fails. Verdict: accept (exit 0) / reject (exit 2, including runtime
    error — on Cardano an evaluation error {e is} a validation failure) /
    unsupported (exit 3). A compile failure is a compile failure: diagnostics
    on stderr, exit 1 — the same exit code [compile] uses, never a fabricated
    verdict. M30: a legacy-[PROGRAM] refusal is likewise a refusal, not a
    verdict — it prints the legacy-retire diagnostic and exits 1 like every
    other command, leaving exit 2 reserved for the documented reject
    verdict. *)
let cmd_eval path ctx_args =
  (* R4-P1 lane A: [--params SIDECAR] evaluates the APPLIED instance — the
     sidecar's values bind at compile time and the reference evaluator runs
     the deployable artifact. *)
  let rec parse_ctx acc params_path = function
    | [] -> Ok (acc, params_path)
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
              params_path rest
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
        | Some n ->
            parse_ctx { acc with Surface.eval_validity_lower = n } params_path
              rest)
    | "--params" :: [] -> Error "adabasic eval: --params requires a value"
    | "--params" :: sidecar :: rest ->
        if params_path <> None then Error "adabasic eval: duplicate --params"
        else parse_ctx acc (Some sidecar) rest
    | flag :: _ ->
        Error (Printf.sprintf "adabasic eval: unknown flag %S" flag)
  in
  match read_file path with
  | Error msg ->
      prerr_endline msg;
      1
  | Ok src when reject_legacy_program ~command:"eval" ~filename:path src ->
      1 (* M30: was 2, which is the documented reject verdict. *)
  | Ok src -> (
      match parse_ctx Surface.default_eval_context None ctx_args with
      | Error msg ->
          prerr_endline msg;
          1
      | Ok (ctx, params_path) -> (
          let out =
            Adabasic_canonical_cli.compile_source ~filename:path
              ?script_params_path:params_path src
          in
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
    M29: the source is compiled exactly once and the failing compile's
    diagnostics are surfaced (never discarded), with one
    ["adabasic cost: "] prefix. Exits 0 on a measured cost, 1 on compile
    error or missing [pluc]. *)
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
      | Error (message, outcome) ->
          (match outcome with
           | Some out -> print_diagnostics out.diagnostics
           | None -> ());
          prerr_endline ("adabasic cost: " ^ message);
          1
      | Ok cost -> (
          let cpu_s =
            match cost.Adabasic_canonical_cli.cost_cpu with
            | Some n -> string_of_int n
            | None -> "?"
          in
          let mem_s =
            match cost.Adabasic_canonical_cli.cost_mem with
            | Some n -> string_of_int n
            | None -> "?"
          in
          (* [cost_source] only returns [Ok] for an outcome with artifacts. *)
          match cost.Adabasic_canonical_cli.cost_outcome.artifacts with
          | None ->
              prerr_endline
                "adabasic cost: no artifacts without error diagnostics \
                 (internal)";
              1
          | Some arts ->
              Printf.printf "cost: cpu=%s mem=%s (mode=%s stamp=%s)\n" cpu_s
                mem_s (mode_label arts) (mode_stamp arts);
              0))

(** Parse [compile FILE [-o OUT] [--source-map] [--blueprint] [--mode=HOST|RESIDUAL] [--params SIDECAR]].

    [--mode] filters by the artifact's stamped residual-honesty mode (W5-008):
    [host] admits only host-fold programs; [residual] admits only residual
    programs. Omitted ⇒ [Mode_any] (report the program's own mode, no filter).
    R4-P1 lane A: [--params] names the deployment sidecar for the canonical
    CONTEXT PARAMETER section (ABA-35 / SUB-PARAM-1); it binds at compile
    time and is never inlined into source. *)
let parse_compile_args (args : string list) :
    (string * string option * bool * bool * mode_filter * bool * string option,
      string) result =
  let rec loop path out source_map blueprint mode family_diagnostic params_path
      = function
    | [] -> (
        match path with
        | None -> Error "adabasic compile: missing FILE.abas"
        | Some p ->
            Ok (p, out, source_map, blueprint, mode, family_diagnostic, params_path))
    | "-o" :: out_path :: rest ->
        if out <> None then Error "adabasic compile: duplicate -o"
        else loop path (Some out_path) source_map blueprint mode family_diagnostic params_path
          rest
    | "-o" :: [] -> Error "adabasic compile: -o requires an argument"
    | "--source-map" :: rest ->
        if source_map then Error "adabasic compile: duplicate --source-map"
        else loop path out true blueprint mode family_diagnostic params_path rest
    | "--blueprint" :: rest ->
        if blueprint then Error "adabasic compile: duplicate --blueprint"
        else loop path out source_map true mode family_diagnostic params_path rest
    | "--family-diagnostic" :: rest ->
        if family_diagnostic then
          Error "adabasic compile: duplicate --family-diagnostic"
        else loop path out source_map blueprint mode true params_path rest
    | "--params" :: [] ->
        Error "adabasic compile: --params requires an argument"
    | "--params" :: sidecar :: rest ->
        if params_path <> None then Error "adabasic compile: duplicate --params"
        else
          loop path out source_map blueprint mode family_diagnostic
            (Some sidecar) rest
    | "--mode" :: m :: rest -> (
        if mode <> Mode_any then Error "adabasic compile: duplicate --mode"
        else
          match mode_filter_of_string (String.lowercase_ascii m) with
          | Error _ as e -> e
          | Ok mf ->
              loop path out source_map blueprint mf family_diagnostic params_path rest)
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
              loop path out source_map blueprint mf family_diagnostic params_path rest)
    | "--mode=" :: _ ->
        Error "adabasic compile: --mode requires an argument (host|residual)"
    | flag :: _ when String.length flag > 1 && flag.[0] = '-' ->
        Error (Printf.sprintf "adabasic compile: unknown flag %S" flag)
    | file :: rest ->
        if path <> None then Error "adabasic compile: unexpected extra argument"
        else
          loop (Some file) out source_map blueprint mode family_diagnostic
            params_path rest
  in
  loop None None false false Mode_any false None args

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

let run_legacy_compile ?requested_optimization
    ?(check_cli = Cabol_common.Check_policy.empty_cli) ~command args =
  match parse_compile_args args with
  | Error msg ->
      prerr_endline msg;
      1
  | Ok (path, out_opt, source_map, blueprint, mode, family_diagnostic, params_path) ->
      cmd_compile ?requested_optimization ~check_cli ~command path out_opt
        ~source_map ~blueprint ~mode ~family_diagnostic ~params_path

(* Value-taking options of the legacy [compile FILE] grammar and of the
   contract compile grammar; the optimization flags are recognised only
   outside their values. *)
let legacy_compile_values = [ "-o"; "--params"; "--mode" ]

let contract_compile_values =
  [ "--validator"; "-o"; "--beneficiary-hex"; "--deadline"; "--minimum";
    "--custodian-hex"; "--signer-a-hex"; "--signer-b-hex"; "--signer-c-hex";
    "--tx-signer-hex"; "--tx-validity-lower"; "--tx-output" ]

let contract_compile_with_flags ~tool rest =
  match
    Cabol_common.Check_policy.consume_compile ~tool
      ~legacy_values:contract_compile_values rest
  with
  | Error status -> status
  | Ok (check_cli, rest) ->
  let check_policy =
    Cabol_common.Check_policy.merge ~cli:check_cli ~source:[]
  in
  match
    Backend_config.parse_optimization_flags ~tool
      ~legacy_values:contract_compile_values rest
  with
  | Error status -> status
  | Ok (requested_optimization, rest) ->
      (* D2 keys off the effective level: requested, else the O3
         backend default. *)
      let check_policy =
        Cabol_common.Check_policy.with_d2_for_level
          (Option.value requested_optimization
             ~default:Cabol_common.Optimization_level.default)
          check_policy
      in
      Adabasic_contract_cli.run_with ~check_policy ~check_cli
        ?requested_optimization rest

let main () =
  match Array.to_list Sys.argv with
  | _ :: args when Cabol_midnight_frontend.Frontend_cli.selected
      ~claims_source:(fun ~filename ~source ->
        Midnight_map_check.claims_composition_source ~filename ~source
        || Midnight_map_check.claims_source ~filename ~source
        || Midnight_bounded_vector.claims_source ~filename ~source
        || Midnight_privacy_check.claims_source ~filename ~source
        || Midnight_syntax.claims_source ~filename ~source) args ->
      Cabol_midnight_frontend.Frontend_cli.run
        ~bounded_source:{ claims_source = Midnight_bounded_vector.claims_source;
                          check_source = Midnight_bounded_vector.check_source }
        ~composition_source:{ claims_source = Midnight_map_check.claims_composition_source;
                              check_source = Midnight_map_check.check_composition_source }
        ~map_source:{ claims_source = Midnight_map_check.claims_source;
                      check_source = Midnight_map_check.check_source }
        ~privacy_source:{ claims_source = Midnight_privacy_check.claims_source;
                          check_source = Midnight_privacy_check.check_source }
        ~check_source:Midnight_check.check_source args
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
  | _ :: "check" :: rest -> cmd_check rest ~family_diagnostic:false
  | _ :: "eval" :: path :: rest -> cmd_eval path rest
  | _ :: "eval" :: _ ->
      prerr_endline "Usage: adabasic eval FILE.abas [--tx-signer NAME] ... [--tx-validity-lower N] [--params SIDECAR.json]";
      1
  | _ :: "cost" :: path :: [] -> cmd_cost path
  | _ :: "cost" :: _ ->
      prerr_endline "Usage: adabasic cost FILE.abas";
      1
  | _ :: "contract" :: "compile" :: rest ->
      contract_compile_with_flags ~tool:"adabasic contract compile" rest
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
  | _ :: "program" :: "check" :: rest -> cmd_check rest ~family_diagnostic:false
  | _ :: "program" :: "eval" :: path :: rest -> cmd_eval path rest
  | _ :: "program" :: "cost" :: path :: [] -> cmd_cost path
  | _ :: "program" :: "compile" :: rest -> (
      match
        Cabol_common.Check_policy.consume_compile
          ~tool:"adabasic program compile" ~legacy_values:legacy_compile_values
          rest
      with
      | Error status -> status
      | Ok (check_cli, rest) ->
      match
        Backend_config.parse_optimization_flags
          ~tool:"adabasic program compile" ~legacy_values:legacy_compile_values
          rest
      with
      | Error status -> status
      | Ok (requested_optimization, rest) ->
          run_legacy_compile ?requested_optimization ~check_cli
            ~command:"program compile" rest)
  | _ :: "compile" :: rest -> (
      match
        Cabol_common.Check_policy.consume_compile ~tool:"adabasic compile"
          ~legacy_values:legacy_compile_values rest
      with
      | Error status -> status
      | Ok (check_cli, rest) ->
      match
        Backend_config.parse_optimization_flags ~tool:"adabasic compile"
          ~legacy_values:legacy_compile_values rest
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
            run_legacy_compile ?requested_optimization ~check_cli
              ~command:"compile" rest)
  | _ :: "compile-contract" :: rest ->
      contract_compile_with_flags ~tool:"adabasic compile-contract" rest
  | _ :: other :: _ ->
      prerr_endline (Printf.sprintf "adabasic: unknown command %S" other);
      usage ();
      1

let () = exit (main ())
