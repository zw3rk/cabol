(* CardaLog CLI: check / compile / version / midnight.

   Compile route: Cardalog.compile_source (parse -> check -> Cardano_ir ->
   Cardano_ir_lower.compile). Midnight offline check routes are selected by
   Frontend_cli when the source claims a Midnight target. *)

module D = Cabol_backend.Diagnostic
module Frontend = Cabol_midnight_frontend.Frontend_cli

let version_string =
  Printf.sprintf "cardalog %s (language_id=%s)" Cabol_cardalog.Cardalog.language_version
    Cabol_cardalog.Cardalog.language_id

let usage () =
  print_string
    "Usage:\n\
    \  cardalog check FILE.clog\n\
    \  cardalog compile FILE.clog [-o OUT.uplc] [--source-map] [-O LEVEL | --no-optimize]\n\
    \                             [--params SIDECAR.json] [--lenient-lengths] [--debug-labels]\n\
    \  cardalog version\n\
    \  cardalog midnight check FILE [--target MIDNIGHT-ZKIR-V1] [--json]\n\
    \  cardalog midnight compile FILE -o BUNDLE --profile PATH [--target MIDNIGHT-ZKIR-V1]\n\
    \n\
    CardaLog is Edinburgh / ISO Prolog: Horn clauses over Plutus V3 data.\n\
    --params supplies SUB-PARAM-1 deployment values (JSON sidecar); without it a\n\
    program that declares :- param(...) compiles to the curried audit form.\n"

let read_file path =
  try Ok (In_channel.with_open_bin path In_channel.input_all)
  with Sys_error m -> Error m

let print_diagnostics ds =
  List.iter (fun d -> prerr_endline (D.to_string d)) ds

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
}

let parse_opts args =
  let rec go o = function
    | [] -> Ok o
    | "-o" :: v :: rest -> go { o with out = Some v } rest
    | "--params" :: v :: rest -> go { o with params = Some v } rest
    | "--source-map" :: rest -> go { o with source_map = true } rest
    | "--lenient-lengths" :: rest -> go { o with lenient = true } rest
    | "--debug-labels" :: rest -> go { o with labels = true } rest
    | ("-o" | "--params") :: [] -> Error "missing argument for the last flag"
    | f :: _ when String.length f > 0 && f.[0] = '-' ->
        Error (Printf.sprintf "unknown flag %S" f)
    | f :: rest ->
        if o.file <> None then Error "more than one input file"
        else go { o with file = Some f } rest
  in
  go { file = None; out = None; source_map = false; params = None; lenient = false; labels = false } args

let check_policy o =
  if o.lenient then Cabol_backend.Cardano_ir.Lenient_lengths
  else Cabol_backend.Cardano_ir.Strict_lengths

let cmd_check args =
  match parse_opts args with
  | Error m -> prerr_endline ("cardalog check: " ^ m); 1
  | Ok { file = None; _ } -> prerr_endline "cardalog check: missing FILE"; 1
  | Ok ({ file = Some path; _ } as o) -> (
      match read_file path with
      | Error m -> prerr_endline (Printf.sprintf "cardalog check: cannot read %S: %s" path m); 1
      | Ok source -> (
          match Cabol_cardalog.Cardalog.ir_of_source ~check_policy:(check_policy o) ~filename:path source with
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
                  0)))

let cmd_compile ?requested_optimization args =
  match parse_opts args with
  | Error m -> prerr_endline ("cardalog compile: " ^ m); 1
  | Ok { file = None; _ } -> prerr_endline "cardalog compile: missing FILE"; 1
  | Ok ({ file = Some path; _ } as o) -> (
      match read_file path with
      | Error m -> prerr_endline (Printf.sprintf "cardalog compile: cannot read %S: %s" path m); 1
      | Ok source -> (
          match Cabol_cardalog.Cardalog.ir_of_source ~check_policy:(check_policy o) ~filename:path source with
          | Error ds -> print_diagnostics ds; 1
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
                          Cabol_backend.Apply_params.parse_and_bind ~declared ~path:sidecar ~text
                        with
                        | Error ds -> Error ds
                        | Ok bound ->
                            Ok
                              (Some
                                 (List.filter_map
                                    (fun (p : Cabol_backend.Backend_config.script_param) ->
                                      Option.map (fun d -> (p.sp_name, d)) p.sp_data)
                                    bound))))
              in
              match params with
              | Error ds -> print_diagnostics ds; 1
              | Ok params -> (
                  match
                    Cabol_cardalog.Cardalog.compile_source ?requested_optimization ?params
                      ~check_policy:(check_policy o) ~debug_labels:o.labels ~filename:path source
                  with
                  | Error ds -> print_diagnostics ds; 1
                  | Ok out -> (
                      print_diagnostics out.Cabol_backend.Compile.diagnostics;
                      match out.Cabol_backend.Compile.artifacts with
                      | None -> 1
                      | Some a ->
                          if declared <> [] && o.params = None then
                            prerr_endline
                              (Printf.sprintf
                                 "cardalog compile: warning: BE-PARAM-AUDIT: parameter(s) %s have no \
                                  sidecar value; the artifact is the curried audit form and is NOT \
                                  deployable (SUB-PARAM-1)"
                                 (String.concat ", " declared));
                          let uplc = newline_terminated a.Cabol_backend.Backend_artifacts.uplc_text in
                          let result =
                            match o.out with
                            | None -> print_string uplc; Ok ()
                            | Some p -> (
                                match write_file p uplc with
                                | Error m -> Error m
                                | Ok () ->
                                    if o.source_map then
                                      match a.Cabol_backend.Backend_artifacts.source_map_v3 with
                                      | Some sm -> write_file (p ^ ".map") (newline_terminated sm)
                                      | None -> Error "no source map was produced"
                                    else Ok ())
                          in
                          match result with
                          | Ok () -> 0
                          | Error m ->
                              prerr_endline ("cardalog compile: cannot write output: " ^ m);
                              1)))))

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

let main () =
  match Array.to_list Sys.argv with
  | [] | [ _ ] -> usage (); 1
  | _ :: "midnight" :: ("help" | "-h" | "--help") :: _ | _ :: "midnight" :: [] ->
      print_string
        "  cardalog midnight check FILE [--target MIDNIGHT-ZKIR-V1] [--json]\n\
        \  cardalog midnight compile FILE -o BUNDLE --profile PATH [--target MIDNIGHT-ZKIR-V1]\n";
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
        Cabol_backend.Backend_config.parse_optimization_flags ~tool:"cardalog compile"
          ~legacy_values:[ "-o"; "--params" ] rest
      with
      | Error status -> status
      | Ok (requested_optimization, rest) -> cmd_compile ?requested_optimization rest)
  | _ :: other :: _ ->
      prerr_endline (Printf.sprintf "cardalog: unknown command %S" other);
      usage ();
      1

let () = exit (main ())
