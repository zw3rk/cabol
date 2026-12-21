(* CardaLog CLI: check / compile / version / midnight.

   Compile route: Cardalog.compile_source (parse -> check -> Cardano_ir ->
   Cardano_ir_lower.compile). Midnight offline check routes are selected by
   Frontend_cli when the source claims a Midnight target. *)

module D = Cabol_backend.Diagnostic
module CP = Cabol_common.Check_policy
module Frontend = Cabol_midnight_frontend.Frontend_cli
module Test_cli = Cabol_testing.Test_cli
module Test_spec = Cabol_testing.Test_spec

let version_string =
  Printf.sprintf "cardalog %s (language_id=%s)" Cabol_cardalog.Cardalog.language_version
    Cabol_cardalog.Cardalog.language_id

let usage () =
  print_string
    "Usage:\n\
    \  cardalog check FILE.clog\n\
    \  cardalog compile FILE.clog [-o OUT.uplc] [--source-map] [-O LEVEL | --no-optimize]\n\
    \                             [--params SIDECAR.json] [--lenient-lengths] [--debug-labels]\n\
    \                             [--blueprint] [--unchecked=CLASS[,CLASS...] | --checked=CLASS|all]\n\
    \  cardalog blaster [FLAGS] FILE.clog -o OUT_DIR\n\
    \  cardalog version\n\
    \  cardalog midnight [FLAGS] FILE  (flags may precede or follow FILE)\n\
    \n\
    CardaLog is Edinburgh / ISO Prolog: Horn clauses over Plutus V3 data.\n\
    --params supplies SUB-PARAM-1 deployment values (JSON sidecar); without it a\n\
    program that declares :- param(...) compiles to the curried audit form.\n\
    --unchecked=CLASS[,CLASS...] turns run-time check classes off\n\
    (ledger-context, fault-guards, purpose, payload-shape, purpose-tag,\n\
    scriptinfo-payload, txinfo-arity, txoutref-walk, field-kinds);\n\
    --checked=CLASS|all turns them back on and beats --unchecked.\n\
    --lenient-lengths (FAM-2 lengths) is independent of both.\n"

let read_file path =
  try Ok (In_channel.with_open_bin path In_channel.input_all)
  with Sys_error m -> Error m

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

let print_diagnostics ?source ds =
  List.iter
    (fun d ->
      let source =
        match source with
        | Some _ -> source
        | None -> (
            match d.D.primary with
            | Some p -> diag_source_of_file p.D.filename
            | None -> None)
      in
      prerr_endline (D.render_with_source ?source d))
    ds

let config_of_target = function
  | None -> None
  | Some target ->
      Some
        { (Cabol_backend.Backend_config.default ()) with
          target;
          entry_mode =
            (if Cabol_backend.Backend_config.is_uplcrane_target target then
               Cabol_backend.Backend_config.Main_zero
             else Cabol_backend.Backend_config.Validator_v3) }

let target_of_config = function
  | Some (c : Cabol_backend.Backend_config.t) -> c.target
  | None -> Cabol_backend.Backend_config.Cardano_uplc_v3

let write_file path contents =
  try
    Out_channel.with_open_bin path (fun oc -> output_string oc contents);
    Ok ()
  with Sys_error m -> Error m

let newline_terminated s =
  if s = "" || s.[String.length s - 1] <> '\n' then s ^ "\n" else s

type opts = {
  file : string option;
  out : string option;
  source_map : bool;
  params : string option;
  lenient : bool;
  labels : bool;
  blueprint : bool;
  datum : string option;
  redeemer : string option;
  context : string option;
  pluc : bool;
  compile_target : Cabol_backend.Backend_config.target option;
  flat : bool;
}

let parse_opts args =
  let rec go o = function
    | [] -> Ok o
    | "-o" :: v :: rest -> go { o with out = Some v } rest
    | "--params" :: v :: rest -> go { o with params = Some v } rest
    | "--source-map" :: rest -> go { o with source_map = true } rest
    | "--lenient-lengths" :: rest -> go { o with lenient = true } rest
    | "--debug-labels" :: rest -> go { o with labels = true } rest
    | "--blueprint" :: rest -> go { o with blueprint = true } rest
    | "--pluc" :: rest -> go { o with pluc = true } rest
    | "--datum" :: v :: rest -> go { o with datum = Some v } rest
    | "--redeemer" :: v :: rest -> go { o with redeemer = Some v } rest
    | "--context" :: v :: rest -> go { o with context = Some v } rest
    | f :: rest when String.starts_with ~prefix:"--datum=" f ->
        go { o with datum = Some (String.sub f 8 (String.length f - 8)) } rest
    | f :: rest when String.starts_with ~prefix:"--redeemer=" f ->
        go { o with redeemer = Some (String.sub f 11 (String.length f - 11)) } rest
    | f :: rest when String.starts_with ~prefix:"--context=" f ->
        go { o with context = Some (String.sub f 10 (String.length f - 10)) } rest
    | "--" :: rest ->
        List.fold_left
          (fun acc f ->
            match acc with
            | Ok o when o.file = None -> Ok { o with file = Some f }
            | Ok _ -> Error "more than one input file"
            | Error _ as e -> e)
          (Ok o) rest
    | ("-o" | "--params") :: [] -> Error "missing argument for the last flag"
    | f :: _ when String.length f > 0 && f.[0] = '-' ->
        Error (Printf.sprintf "unknown flag %S" f)
    | f :: rest ->
        if o.file <> None then Error "more than one input file"
        else go { o with file = Some f } rest
  in
  go { file = None; out = None; source_map = false; params = None; lenient = false; labels = false; blueprint = false; datum = None; redeemer = None; context = None; pluc = false; compile_target = None; flat = false } args

(** FAM-2 length policy ([--lenient-lengths]); independent of the
    run-time check classes below. *)
let lengths_policy o =
  if o.lenient then Cabol_backend.Cardano_ir.Lenient_lengths
  else Cabol_backend.Cardano_ir.Strict_lengths

(** Resolve the command-line check classes (no CardaLog source
    directives feed this merge). Reports each class left off, exactly
    as PasCard/AdaBasic do. Returns the policy to record in the
    source map / blueprint and, only when the user named a class
    flag, the policy handed to the backend — an unflagged compile
    keeps the backend's default preamble bytes. *)
let resolve_check_policy check_cli =
  let policy = CP.merge ~cli:check_cli ~source:[] in
  if CP.cli_requested check_cli then CP.report policy;
  let cabol_checks = if CP.cli_requested check_cli then Some policy else None in
  (policy, cabol_checks)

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

(** CIP-57 blueprint with real double-CBOR [compiledCode] via
    [pluc --echo --output-format flat] when available; an honest stub
    (empty code, [cardalogStub:true]) otherwise. Mirrors the PasCard
    and Karda blueprint emitters. *)
let blueprint_json ~title (arts : Cabol_backend.Backend_artifacts.t) policy =
  let module Pluc = Cabol_backend.Pluc_process in
  let flat =
    if String.length arts.uplc_text > Pluc.max_input_bytes then
      Error "pluc flat encode input exceeds cap"
    else
      Pluc.with_temp_files ~prefix:"cardalog_bp_" (fun input _output ->
          match Pluc.try_write_text input arts.uplc_text with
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
  in
  let compiled_code, is_stub, note =
    match flat with
    | Ok flat_bytes ->
        let hex = Cabol_common.Cip57.double_cbor_wrap_hex flat_bytes in
        if hex = "" then ("", true, "compiledCode unavailable: empty flat output")
        else (hex, false, "double-CBOR hex via pluc flat encode")
    | Error msg -> ("", true, "compiledCode unavailable: " ^ msg)
  in
  let body =
    Printf.sprintf
      {|{"preamble":{"title":"%s","description":"CardaLog CIP-57 blueprint (%s)","version":"%s","plutusVersion":"v3","license":"Apache-2.0","language":"%s"},"validators":[{"title":"%s","compiledCode":"%s","compiledCodeNote":"%s","sourceMapPresent":%s,"uplcTextChars":%d}],"definitions":{},"cardalogStub":%s,"buildFingerprint":"%s"}|}
      (json_escape title) (json_escape note)
      Cabol_cardalog.Cardalog.language_version Cabol_cardalog.Cardalog.language_id
      (json_escape title) (json_escape compiled_code) (json_escape note)
      (match arts.source_map_v3 with Some _ -> "true" | None -> "false")
      (String.length arts.uplc_text)
      (if is_stub then "true" else "false")
      (json_escape arts.build_fingerprint)
  in
  CP.annotate_json body policy

let cmd_check args =
  match CP.consume ~tool:"cardalog check" ~value_options:[ "-o"; "--params" ] args with
  | Error status -> status
  | Ok (check_cli, args) -> (
  let _policy, _cabol_checks = resolve_check_policy check_cli in
  match
    Cabol_backend.Backend_config.parse_optimization_flags ~tool:"cardalog check"
      ~legacy_values:[ "-o"; "--params"; "--datum"; "--redeemer"; "--context" ] args
  with
  | Error status -> status
  | Ok (_requested_optimization, args) -> (
  match parse_opts args with
  | Error m -> prerr_endline ("cardalog check: " ^ m); 1
  | Ok { file = None; _ } -> prerr_endline "cardalog check: missing FILE"; 1
  | Ok ({ file = Some path; _ } as o) -> (
      match read_file path with
      | Error m -> prerr_endline (Printf.sprintf "cardalog check: cannot read %S: %s" path m); 1
      | Ok source -> (
          match (match Test_cli.strip_source Test_spec.Cardalog source with Error e -> Error [ D.error ~code:"TEST-PARSE" ~message:e () ] | Ok stripped -> Cabol_cardalog.Cardalog.ir_of_source ~check_policy:(lengths_policy o) ~filename:path stripped) with
          | Error ds -> print_diagnostics ds; 1
          | Ok (an, prog) -> (
              match Cabol_backend.Cardano_ir.validate prog with
              | Error ds -> print_diagnostics ds; 1
              | Ok () ->
                  print_diagnostics an.Cabol_cardalog.Cardalog_check.warnings;
                  Option.iter
                    (fun w -> prerr_endline (D.to_string w))
                    (Cabol_backend.Cardano_ir.unconditional_accept_warning prog);
                  let purpose_s =
                    match an.Cabol_cardalog.Cardalog_check.entries with
                    | [ e ] ->
                        Cabol_kernel.Script_context.purpose_to_string
                          e.Cabol_cardalog.Cardalog_check.e_purpose
                    | es ->
                        "multi:"
                        ^ String.concat "+"
                            (List.map
                               (fun (e : Cabol_cardalog.Cardalog_check.entry) ->
                                 Cabol_kernel.Script_context.purpose_to_string
                                   e.Cabol_cardalog.Cardalog_check.e_purpose)
                               es)
                  in
                  Printf.printf "%s: ok (%s, %d predicate(s))\n" path purpose_s
                    (List.length an.Cabol_cardalog.Cardalog_check.preds);
                  0)))))

(** Compile [path]/[source] to backend artifacts (shared by [compile],
    [run]/[eval], and [cost]). *)
let rec compile_to_artifacts ?requested_optimization ?(check_cli = CP.empty_cli)
    o path source :
    ((Cabol_backend.Backend_artifacts.t * CP.t * string list), int) result =
  match Test_cli.strip_source Test_spec.Cardalog source with
  | Error e ->
      prerr_endline ("cardalog: " ^ e);
      Error 2
  | Ok source -> compile_to_artifacts_stripped ?requested_optimization ~check_cli o path source

and compile_to_artifacts_stripped ?requested_optimization ?(check_cli = CP.empty_cli)
    o path source :
    ((Cabol_backend.Backend_artifacts.t * CP.t * string list), int) result =
  let policy, cabol_checks = resolve_check_policy check_cli in
  match
    Cabol_cardalog.Cardalog.ffi_outcome
      ?config:(config_of_target o.compile_target) ~filename:path source
  with
  | Some (Error ds) ->
      print_diagnostics ds;
      Error 1
  | Some (Ok out) -> (
      print_diagnostics out.Cabol_backend.Compile.diagnostics;
      match out.Cabol_backend.Compile.artifacts with
      | None -> Error 1
      | Some a -> Ok (a, policy, []))
  | None -> (
  match
    Cabol_cardalog.Cardalog.ir_of_source ~check_policy:(lengths_policy o)
      ~filename:path source
  with
  | Error ds ->
      print_diagnostics ds;
      Error 1
  | Ok (an, _) -> (
      let declared = Cabol_cardalog.Cardalog.declared_params an in
      let params =
        match o.params with
        | None -> Ok None
        | Some sidecar -> (
            match read_file sidecar with
            | Error m -> Error [ D.error ~code:"BE-PARAM-SIDECAR" ~message:m () ]
            | Ok text -> (
                match
                  Cabol_backend.Apply_params.parse_and_bind ~declared
                    ~path:sidecar ~text
                with
                | Error ds -> Error ds
                | Ok bound ->
                    Ok
                      (Some
                         (List.filter_map
                            (fun
                               (p : Cabol_backend.Backend_config.script_param) ->
                              Option.map (fun d -> (p.sp_name, d)) p.sp_data)
                            bound))))
      in
      match params with
      | Error ds ->
          print_diagnostics ds;
          Error 1
      | Ok params -> (
          match
            Cabol_cardalog.Cardalog.compile_source ?requested_optimization
              ?config:(config_of_target o.compile_target)
              ?params ?cabol_checks
              ~check_policy:(lengths_policy o) ~debug_labels:o.labels
              ~filename:path source
          with
          | Error ds ->
              print_diagnostics ds;
              Error 1
          | Ok out -> (
              print_diagnostics out.Cabol_backend.Compile.diagnostics;
              match out.Cabol_backend.Compile.artifacts with
              | None -> Error 1
              | Some a -> Ok (a, policy, declared)))))

let cmd_compile ?requested_optimization ?compile_target ?(flat = false)
    ?(check_cli = CP.empty_cli) args =
  match parse_opts args with
  | Error m -> prerr_endline ("cardalog compile: " ^ m); 1
  | Ok { file = None; _ } -> prerr_endline "cardalog compile: missing FILE"; 1
  | Ok ({ file = Some path; _ } as o) ->
      let o = { o with compile_target; flat } in (
      match read_file path with
      | Error m -> prerr_endline (Printf.sprintf "cardalog compile: cannot read %S: %s" path m); 1
      | Ok source -> (
          match
            compile_to_artifacts ?requested_optimization ~check_cli o path source
          with
          | Error status -> status
          | Ok (a, policy, declared) ->
              if declared <> [] && o.params = None then
                prerr_endline
                  (Printf.sprintf
                     "cardalog compile: warning: BE-PARAM-AUDIT: parameter(s) %s have no sidecar value; the artifact is the curried audit form and is NOT deployable (SUB-PARAM-1)"
                     (String.concat ", " declared));
              let uplc_opt =
                if flat then
                  Option.map Bytes.to_string
                    (Cabol_backend.Cli_eval.flat_bytes_gated
                       ~target:(target_of_config (config_of_target compile_target)) a)
                else Some (newline_terminated a.Cabol_backend.Backend_artifacts.uplc_text)
              in
              let uplc = Option.value uplc_opt ~default:"" in
              let result =
                if flat && uplc_opt = None then
                  Error "[FFI-E4001] flat encoding refused (uplcrane builtin \
                         on Cardano target, or unencodable term)"
                else match o.out with
                | None -> print_string uplc; Ok ()
                | Some p -> (
                    match write_file p uplc with
                    | Error m -> Error m
                    | Ok () ->
                        if o.source_map then
                          match a.Cabol_backend.Backend_artifacts.source_map_v3 with
                          | Some sm ->
                              write_file (p ^ ".map")
                                (newline_terminated
                                   (CP.annotate_json sm policy))
                          | None -> Error "no source map was produced"
                        else Ok ())
              in
              match result with
              | Ok () ->
                  if o.blueprint then
                    print_endline (blueprint_json ~title:(Filename.basename path) a policy);
                  0
              | Error m ->
                  prerr_endline ("cardalog compile: cannot write output: " ^ m);
                  1))

let eval_inputs_of o =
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
    Cabol_backend.Cli_eval.datum = parse "--datum" o.datum;
    redeemer = parse "--redeemer" o.redeemer;
    context = parse "--context" o.context;
  }

let has_inputs inputs =
  inputs.Cabol_backend.Cli_eval.datum <> None
  || inputs.redeemer <> None || inputs.context <> None

let cmd_run ~label ?requested_optimization ~check_cli args =
  match parse_opts args with
  | Error m -> prerr_endline ("cardalog " ^ label ^ ": " ^ m); 1
  | Ok { file = None; _ } -> prerr_endline ("cardalog " ^ label ^ ": missing FILE"); 1
  | Ok ({ file = Some path; _ } as o) -> (
      match read_file path with
      | Error m -> prerr_endline (Printf.sprintf "cardalog %s: cannot read %S: %s" label path m); 1
      | Ok source -> (
          match compile_to_artifacts ?requested_optimization ~check_cli o path source with
          | Error status -> status
          | Ok (arts, _policy, _declared) ->
              let inputs = eval_inputs_of o in
              if o.pluc && has_inputs inputs then
                match Cabol_backend.Cli_eval.pluc_evaluate arts inputs with
                | Error msg -> prerr_endline msg; 1
                | Ok result ->
                    output_bytes stdout result.stdout;
                    output_bytes stderr result.stderr;
                    (match result.status with
                     | Cabol_backend.Pluc_process.Exited 0 -> 0
                     | Cabol_backend.Pluc_process.Exited _ -> 1
                     | Cabol_backend.Pluc_process.Signaled _ -> 1)
              else
                let ev = Cabol_backend.Cli_eval.evaluate arts inputs in
                Printf.printf "%s: %s\n" label
                  (Cabol_backend.Eval_reference.string_of_outcome ev);
                if Cabol_backend.Eval_reference.is_unit_success ev then 0
                else if Cabol_backend.Eval_reference.is_unsupported ev then 3
                else 1))

let cmd_cost ?requested_optimization ~check_cli args =
  match parse_opts args with
  | Error m -> prerr_endline ("cardalog cost: " ^ m); 1
  | Ok { file = None; _ } -> prerr_endline "cardalog cost: missing FILE"; 1
  | Ok ({ file = Some path; _ } as o) -> (
      match read_file path with
      | Error m -> prerr_endline (Printf.sprintf "cardalog cost: cannot read %S: %s" path m); 1
      | Ok source -> (
          match compile_to_artifacts ?requested_optimization ~check_cli o path source with
          | Error status -> status
          | Ok (arts, _policy, _declared) ->
              let inputs = eval_inputs_of o in
              let cpu_mem =
                if o.pluc || has_inputs inputs then
                  match Cabol_backend.Cli_eval.pluc_evaluate arts inputs with
                  | Ok result ->
                      Cabol_backend.Pluc_process.cost_line_of_output
                        (Bytes.to_string result.stdout
                         ^ Bytes.to_string result.stderr)
                      |> Option.map (fun c ->
                           (c.Cabol_backend.Pluc_process.cpu, c.mem))
                  | Error _ -> None
                else None
              in
              List.iter print_endline
                (match cpu_mem with
                 | Some cpu_mem ->
                     Cabol_backend.Cli_eval.cost_lines ~cpu_mem arts
                 | None -> Cabol_backend.Cli_eval.cost_lines arts);
              0))

let midnight_claims ~filename ~source =
  Cabol_cardalog.Midnight_map_check.claims_source ~filename ~source
  || Cabol_cardalog.Midnight_vector_check.claims_source ~filename ~source
  || Cabol_cardalog.Midnight_privacy_check.claims_source ~filename ~source
  || Cabol_cardalog.Midnight_syntax.claims_source ~filename ~source

let run_midnight rest =
  Frontend.run
    ~bounded_source:
      { claims_source = Cabol_cardalog.Midnight_vector_check.claims_source;
        check_source = Cabol_cardalog.Midnight_vector_check.check_source }
    ~composition_source:
      { claims_source = Cabol_cardalog.Midnight_map_check.claims_composition_source;
        check_source = Cabol_cardalog.Midnight_map_check.check_composition_source }
    ~map_source:
      { claims_source = Cabol_cardalog.Midnight_map_check.claims_source;
        check_source = Cabol_cardalog.Midnight_map_check.check_source }
    ~privacy_source:
      { claims_source = Cabol_cardalog.Midnight_privacy_check.claims_source;
        check_source = Cabol_cardalog.Midnight_privacy_check.check_source }
    ~check_source:Cabol_cardalog.Midnight_check.check_source rest

let diag_text ds = String.concat "\n" (List.map D.to_string ds)

let uplc_text_of ~what (out : Cabol_backend.Compile.compile_outcome) =
  if D.has_error out.diagnostics then Error (diag_text out.diagnostics)
  else
    match out.artifacts with
    | Some art -> Ok art.Cabol_backend.Backend_artifacts.uplc_text
    | None ->
        Error (what ^ ": compile produced no UPLC\n" ^ diag_text out.diagnostics)

(** Same -O / --unchecked resolution as [cardalog compile]. *)
let blaster_compile opt cli _dirs filename source =
  let _policy, cabol_checks = resolve_check_policy cli in
  match
    Cabol_cardalog.Cardalog.compile_source ?requested_optimization:opt
      ?cabol_checks ~filename source
  with
  | Error ds -> Error (diag_text ds)
  | Ok out -> uplc_text_of ~what:"cardalog blaster" out
let cmd_test args =
  match Test_cli.parse_args ~tool:"cardalog" args with
  | Error status -> status
  | Ok opts ->
      Test_cli.run_with_compile ~tool:"cardalog" Test_spec.Cardalog opts
        ~compile:(fun level check_cli stripped ->
          let o =
            { file = Some opts.file; out = None; source_map = false;
              params = None; lenient = false; labels = false;
              blueprint = false; datum = None; redeemer = None;
              context = None; pluc = false; compile_target = None; flat = false }
          in
          match
            compile_to_artifacts ?requested_optimization:level ~check_cli o
              opts.file stripped
          with
          | Ok (arts, _policy, _declared) -> Some arts
          | Error _ -> None)

let main () =
  match Array.to_list Sys.argv with
  | _ :: "blaster" :: rest -> (
      match
        Cabol_blaster.Blaster_family.parse_blaster_argv ~language:Cardalog rest
      with
      | Error status -> status
      | Ok args ->
          Cabol_blaster.Blaster_family.run_family_blaster ~language:Cardalog
            args blaster_compile)
  | [] | [ _ ] -> usage (); 1
  | _ :: "midnight" :: ("help" | "-h" | "--help") :: _ | _ :: "midnight" :: [] ->
      print_string
        "  cardalog midnight [FLAGS] FILE  (flags may precede or follow FILE)\n";
      0
  | _ :: "midnight" :: rest -> run_midnight rest
  | _ :: ("help" | "-h" | "--help") :: _ -> usage (); 0
  | _ :: ("version" | "--version" | "-v") :: _ -> print_endline version_string; 0
  | _ :: ("check" as c) :: rest when Frontend.selected ~claims_source:midnight_claims (c :: rest) ->
      run_midnight (c :: rest)
  | _ :: "check" :: rest -> cmd_check rest
  | _ :: ("compile" as c) :: rest when Frontend.selected ~claims_source:midnight_claims (c :: rest) ->
      run_midnight (c :: rest)
  | _ :: "compile" :: rest -> (
      match
        CP.consume_compile ~tool:"cardalog compile"
          ~legacy_values:[ "-o"; "--params" ] rest
      with
      | Error status -> status
      | Ok (check_cli, rest) -> (
      match
        Cabol_backend.Backend_config.parse_optimization_flags ~tool:"cardalog compile"
          ~legacy_values:[ "-o"; "--params" ] rest
      with
      | Error status -> status
      | Ok (requested_optimization, rest) ->
      match
        Cabol_backend.Backend_config.extract_target_flags
          ~value_options:["-o"; "--params"; "--datum"; "--redeemer"; "--context"]
          rest
      with
      | Error (code, message) ->
          prerr_endline (Printf.sprintf "cardalog compile: %s" message);
          code
      | Ok (compile_target, flat, rest) ->
          cmd_compile ?requested_optimization ?compile_target ~flat ~check_cli rest))
  | _ :: ("run" | "eval" as label) :: rest -> (
      match
        CP.consume ~tool:("cardalog " ^ label)
          ~value_options:[ "-o"; "--params"; "--datum"; "--redeemer"; "--context" ]
          rest
      with
      | Error status -> status
      | Ok (check_cli, rest) -> (
      match
        Cabol_backend.Backend_config.parse_optimization_flags
          ~tool:("cardalog " ^ label)
          ~legacy_values:[ "-o"; "--params"; "--datum"; "--redeemer"; "--context" ]
          rest
      with
      | Error status -> status
      | Ok (requested_optimization, rest) ->
          cmd_run ~label ?requested_optimization ~check_cli rest))
  | _ :: "cost" :: rest -> (
      match
        CP.consume ~tool:"cardalog cost"
          ~value_options:[ "-o"; "--params"; "--datum"; "--redeemer"; "--context" ]
          rest
      with
      | Error status -> status
      | Ok (check_cli, rest) -> (
      match
        Cabol_backend.Backend_config.parse_optimization_flags
          ~tool:"cardalog cost"
          ~legacy_values:[ "-o"; "--params"; "--datum"; "--redeemer"; "--context" ]
          rest
      with
      | Error status -> status
      | Ok (requested_optimization, rest) ->
          cmd_cost ?requested_optimization ~check_cli rest))
  | _ :: "test" :: rest -> cmd_test rest
  | _ :: other :: _ ->
      prerr_endline (Printf.sprintf "cardalog: unknown command %S" other);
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
