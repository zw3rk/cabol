(** Standalone [spada] CLI: [parse|check|compile|eval|run|cost].
    Executable-only deps ([unix]/[yojson]) live here so [cabol.spada]
    stays browser-clean. Proof modes are never overloaded onto
    [--checked=]: [Check_policy.consume] handles check classes and
    [--checked=all] implies [--proof=audit]. *)
module D = Cabol_backend.Diagnostic
module CP = Cabol_common.Check_policy
module Vc = Cabol_spada.Spada.Vc
module Lower = Cabol_spada.Spada.Lower
module CE = Cabol_backend.Cli_eval
module TC = Cabol_testing.Test_cli
module TS = Cabol_testing.Test_spec

exception Stop of int * string

let stop code message = raise (Stop (code, message))

let read_file path =
  try In_channel.with_open_bin path In_channel.input_all
  with Sys_error msg -> stop 1 ("cannot read " ^ path ^ ": " ^ msg)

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

let print_diags ?source ds =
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

let value_options =
  [ "-O"; "-o"; "--output"; "--proof"; "--proof-report"; "--datum";
    "--redeemer"; "--context"; "--target" ]

let rec normalize_checks = function
  | "--unchecked" :: rest ->
      let is_classes s =
        match CP.add_unchecked CP.empty_cli s with Ok _ -> true | Error _ -> false
      in
      (match rest with
       | s :: tail when is_classes s ->
           "--unchecked" :: s :: normalize_checks tail
       | _ ->
           ("--unchecked=" ^ String.concat "," (List.map CP.name CP.all))
           :: normalize_checks rest)
  | "--" :: rest -> "--" :: rest
  | flag :: value :: rest when List.mem flag value_options ->
      flag :: value :: normalize_checks rest
  | x :: rest -> x :: normalize_checks rest
  | [] -> []

type opts = {
  file : string;
  level : Cabol_common.Optimization_level.t;
  proof : Vc.mode;
  proof_report : bool;
  proof_json : bool;
  output : string option;
  debug_labels : bool;
  emit_flat : bool;
  pluc : bool;
  datum : string option;
  redeemer : string option;
  context : string option;
  json : bool;
  cli : CP.cli;
}

let parse_level = function
  | "0" -> Cabol_common.Optimization_level.O0
  | "1" -> Cabol_common.Optimization_level.O1
  | "2" -> Cabol_common.Optimization_level.O2
  | "3" -> Cabol_common.Optimization_level.O3
  | other -> stop 2 ("invalid optimization level " ^ other)

let parse_args subcommand args =
  let (cli, args) =
    match CP.consume ~tool:("spada " ^ subcommand) ~value_options (normalize_checks args) with
    | Ok x -> x
    | Error code -> exit code
  in
  let level = ref Cabol_common.Optimization_level.O3 in
  let proof = ref Vc.Erase_proven in
  let proof_report = ref false in
  let proof_json = ref false in
  let output = ref None in
  let debug_labels = ref false in
  let emit_flat = ref false in
  let pluc = ref false in
  let datum = ref None in
  let redeemer = ref None in
  let context = ref None in
  let json = ref false in
  let file = ref None in
  let rec go = function
    | [] -> ()
    | "--" :: rest ->
        List.iter (fun t ->
          (match !file with
           | None -> file := Some t
           | Some _ -> stop 2 ("unexpected argument " ^ t))) rest
    | ("-O0" | "-O1" | "-O2" | "-O3") as t :: rest ->
        level := parse_level (String.sub t 2 1);
        go rest
    | "-O" :: v :: rest -> level := parse_level v; go rest
    | "-O" :: [] -> stop 2 "-O needs a level"
    | "--no-optimize" :: rest -> level := Cabol_common.Optimization_level.O0; go rest
    | "--spark-gold" :: rest -> proof := Vc.Strict; go rest
    | ("--proof" :: v :: rest) ->
        (match Vc.mode_of_string v with
         | Ok m -> proof := m
         | Error msg -> stop 2 msg);
        go rest
    | ("--proof-report" :: v :: rest) ->
        proof_report := true;
        proof_json := v = "json";
        if v <> "json" && v <> "text" then stop 2 ("invalid --proof-report " ^ v);
        go rest
    | ("-o" :: v :: rest) -> output := Some v; go rest
    | ("--output" :: v :: rest) -> output := Some v; go rest
    | ("--datum" :: v :: rest) -> datum := Some v; go rest
    | ("--redeemer" :: v :: rest) -> redeemer := Some v; go rest
    | ("--context" :: v :: rest) -> context := Some v; go rest
    | "--debug-labels" :: rest -> debug_labels := true; go rest
    | "--emit-uplc" :: rest -> go rest
    | "--emit-flat" :: rest -> emit_flat := true; go rest
    | "--pluc" :: rest -> pluc := true; go rest
    | "--json" :: rest -> json := true; go rest
    | "--source-map" :: rest -> go rest
    | t :: rest when String.length t > 2 && String.sub t 0 2 = "-O" ->
        level := parse_level (String.sub t 2 (String.length t - 2));
        go rest
    | t :: rest when String.length t > 8 && String.sub t 0 8 = "--proof=" ->
        let v = String.sub t 8 (String.length t - 8) in
        (match Vc.mode_of_string v with
         | Ok m -> proof := m
         | Error msg -> stop 2 msg);
        go rest
    | t :: rest when String.length t > 15 && String.sub t 0 15 = "--proof-report=" ->
        let v = String.sub t 15 (String.length t - 15) in
        proof_report := true;
        proof_json := v = "json";
        if v <> "json" && v <> "text" then stop 2 ("invalid --proof-report " ^ v);
        go rest
    | t :: rest when String.length t > 3 && String.sub t 0 3 = "-o=" ->
        output := Some (String.sub t 3 (String.length t - 3));
        go rest
    | t :: rest when String.length t > 7 && String.sub t 0 7 = "--datum=" ->
        datum := Some (String.sub t 7 (String.length t - 7));
        go rest
    | t :: rest when String.length t > 9 && String.sub t 0 9 = "--redeemer=" ->
        redeemer := Some (String.sub t 9 (String.length t - 9));
        go rest
    | t :: rest when String.length t > 8 && String.sub t 0 8 = "--context=" ->
        context := Some (String.sub t 8 (String.length t - 8));
        go rest
    | t :: rest when String.length t > 4 && String.sub t 0 4 = "--O=" ->
        level := parse_level (String.sub t 4 (String.length t - 4));
        go rest
    | t :: _rest when t <> "" && t.[0] = '-' ->
        stop 2 ("unknown option " ^ t)
    | t :: rest ->
        (match !file with
         | None -> file := Some t
         | Some _ -> stop 2 ("unexpected argument " ^ t));
        go rest
  in
  go args;
  let file =
    match !file with
    | Some f -> f
    | None -> stop 2 "usage: spada <command> <file>"
  in
  { file; level = !level; proof = !proof; proof_report = !proof_report;
    proof_json = !proof_json; output = !output; debug_labels = !debug_labels;
    emit_flat = !emit_flat; pluc = !pluc; datum = !datum; redeemer = !redeemer;
    context = !context; json = !json; cli }

let policy_of opts =
  let p =
    CP.merge ~cli:opts.cli ~source:[] |> CP.with_d2_for_level opts.level
  in
  CP.report p;
  p

let effective_proof opts =
  Vc.effective_mode ~checked_all:opts.cli.CP.checked_all opts.proof

let inputs_of opts =
  let data = function
    | None -> None
    | Some s ->
        (match CE.parse_data s with
         | Ok d -> Some d
         | Error msg -> stop 1 msg)
  in
  { CE.datum = data opts.datum; redeemer = data opts.redeemer;
    context = data opts.context }

let compile_opts opts =
  let source = read_file opts.file in
  let policy = policy_of opts in
  let mode = effective_proof opts in
  match
    Lower.compile_source ~mode ~requested_optimization:opts.level
      ~debug_labels:opts.debug_labels ~cabol_checks:policy ~path:opts.file source
  with
  | Error ds -> print_diags ds; stop 1 "compilation failed"
  | Ok outcome ->
      print_diags outcome.Cabol_backend.Compile.diagnostics;
      if opts.proof_report then begin
        let report =
          match Cabol_spada.Spada.parse_source ~path:opts.file source with
          | Ok _ ->
              (match Cabol_spada.Spada.check_source ~path:opts.file source with
               | _, Some ck -> Some (Vc.generate_and_prove ck)
               | _, None -> None)
          | Error _ -> None
        in
        (match report with
         | Some r ->
             prerr_endline (if opts.proof_json then Vc.report_json r else Vc.report_text r)
         | None -> ())
      end;
      (match outcome.Cabol_backend.Compile.artifacts with
       | Some a when not (D.has_error outcome.Cabol_backend.Compile.diagnostics) -> a
       | _ -> stop 1 "compilation produced no artifact")

let diag_json (d : D.t) =
  let loc_json =
    match d.D.primary with
    | None -> `Null
    | Some l ->
        `Assoc
          [ ("filename", `String l.D.filename);
            ("line_start", `Int l.D.line_start);
            ("line_end", `Int l.D.line_end);
            ("col_start", `Int l.D.col_start);
            ("col_end", `Int l.D.col_end) ]
  in
  `Assoc
    [ ("code", `String d.D.code);
      ("severity", `String (D.string_of_severity d.D.severity));
      ("message", `String d.D.message);
      ("primary", loc_json) ]

let print_diags_json json ds =
  if json then
    print_endline (Yojson.Safe.to_string (`List (List.map diag_json ds)))
  else print_diags ds

let usage () =
  prerr_endline
    "Usage:\n\
    \  spada parse|check FILE [--json]\n\
    \  spada compile FILE [-o OUT] [-O0|-O1|-O2|-O3] [--proof=erase-proven|audit|strict]\n\
    \    [--spark-gold] [--proof-report=text|json] [--debug-labels] [--emit-flat]\n\
    \    [--checked=...|--unchecked=...]\n\
    \  spada eval|run|cost FILE [--datum DATA] [--redeemer DATA] [--context DATA] [--pluc] [-O LEVEL]\n\
    \  spada test FILE [--cases N] [--seed N] [--max-shrinks N]\n\
    \  spada batch [-o DIR] FILE...\n\
    \  spada blaster FILE [-o OUT_DIR]"

let test_command args =
  match TC.parse_args ~tool:"spada" (normalize_checks args) with
  | Error code -> code
  | Ok opts ->
      TC.run_with_compile ~tool:"spada" TS.Spada opts ~compile:(fun level cli source ->
        let level =
          Option.value level ~default:Cabol_common.Optimization_level.O3
        in
        let policy =
          CP.merge ~cli ~source:[] |> CP.with_d2_for_level level
        in
        let mode = Vc.effective_mode ~checked_all:cli.CP.checked_all Vc.Erase_proven in
        (match
           Lower.compile_source ~mode ~requested_optimization:level
             ~cabol_checks:policy ~path:opts.TC.file source
         with
         | Ok outcome ->
             print_diags outcome.Cabol_backend.Compile.diagnostics;
             (match outcome.Cabol_backend.Compile.artifacts with
              | Some a when not (D.has_error outcome.Cabol_backend.Compile.diagnostics) -> Some a
              | _ -> None)
         | Error ds -> print_diags ds; None))

let batch_command args =
  let value_flags =
    [ "-O"; "--proof"; "--proof-report"; "--datum"; "--redeemer";
      "--context"; "--target" ]
  in
  let rec split flags files outdir = function
    | [] -> (List.rev flags, List.rev files, outdir)
    | "--" :: rest ->
        split flags (List.rev_append rest files) outdir []
    | (("-o" | "--output") :: v :: rest) -> split flags files (Some v) rest
    | t :: v :: rest when List.mem t value_flags ->
        split (v :: t :: flags) files outdir rest
    | (t :: rest) when String.length t > 0 && t.[0] = '-' ->
        split (t :: flags) files outdir rest
    | t :: rest -> split flags (t :: files) outdir rest
  in
  let (flags, files, outdir) = split [] [] None args in
  if files = [] then stop 2 "usage: spada batch [-o DIR] FILE...";
  let failed = ref false in
  List.iter
    (fun file ->
      try
        let opts = parse_args "batch" (flags @ [ file ]) in
        let opts =
          match outdir with
          | None -> opts
          | Some dir ->
              { opts with
                output =
                  Some
                    (Filename.concat dir
                       (Filename.chop_extension (Filename.basename file)
                        ^ ".uplc")) }
        in
        let art = compile_opts opts in
        (match opts.output with
         | None -> ()
         | Some path ->
             (try
                Out_channel.with_open_bin path (fun oc ->
                  output_string oc art.Cabol_backend.Backend_artifacts.uplc_text)
              with Sys_error msg ->
                stop 1 ("cannot write " ^ path ^ ": " ^ msg)));
        Printf.printf "%s ok\n" file
      with Stop (_, message) ->
        failed := true;
        prerr_endline ("spada batch: " ^ file ^ ": " ^ message))
    files;
  if !failed then 1 else 0

let run_midnight_frontend args =
  Cabol_midnight_frontend.Frontend_cli.run
    ~bounded_source:
      { Cabol_midnight_frontend.Frontend_cli.claims_source =
           (fun ~filename ~source ->
             Cabol_spada_midnight.Midnight_bounded_vector.claims_source ~filename ~source);
         check_source =
           (fun ~filename ~source ->
             Cabol_spada_midnight.Midnight_bounded_vector.check_source ~filename ~source) }
    ~map_source:
      { Cabol_midnight_frontend.Frontend_cli.claims_source =
           (fun ~filename ~source ->
             Cabol_spada_midnight.Midnight_map_check.claims_source ~filename ~source);
         check_source =
           (fun ~filename ~source ->
             Cabol_spada_midnight.Midnight_map_check.check_source ~filename ~source) }
    ~privacy_source:
      { Cabol_midnight_frontend.Frontend_cli.claims_source =
           (fun ~filename ~source ->
             Cabol_spada_midnight.Midnight_privacy_check.claims_source ~filename ~source);
         check_source =
           (fun ~filename ~source ->
             Cabol_spada_midnight.Midnight_privacy_check.check_source ~filename ~source) }
    ~check_source:(fun ~filename ~source ->
      Cabol_spada_midnight.Midnight_check.check_source ~filename ~source) args

let midnight_selected args =
  Cabol_midnight_frontend.Frontend_cli.selected
    ~claims_source:(fun ~filename ~source ->
      Cabol_spada_midnight.Midnight_syntax.claims_source ~filename ~source
      || Cabol_spada_midnight.Midnight_bounded_vector.claims_source ~filename ~source
      || Cabol_spada_midnight.Midnight_map_check.claims_source ~filename ~source
      || Cabol_spada_midnight.Midnight_privacy_check.claims_source ~filename ~source) args

let main () =
  match Array.to_list Sys.argv with
  | _ :: ("midnight" :: _ as args) -> run_midnight_frontend args
  | _ :: args when midnight_selected args -> run_midnight_frontend args
  | _ :: ("parse" as sub) :: rest ->
      let opts = parse_args sub rest in
      let source = read_file opts.file in
      (match Cabol_spada.Spada.parse_source ~path:opts.file source with
       | Error ds -> print_diags_json opts.json ds; 1
       | Ok pkg ->
           let text = Cabol_spada.Spada.Pp.to_string pkg in
           if opts.json then begin
             print_endline
               (Yojson.Safe.to_string
                  (`Assoc [ ("ok", `Bool true); ("pretty", `String text) ]));
             0
           end else begin
             print_string text;
             0
           end)
  | _ :: ("check" as sub) :: rest ->
      let opts = parse_args sub rest in
      let source = read_file opts.file in
      let (ds, ck_opt) = Cabol_spada.Spada.check_source ~path:opts.file source in
      let fds =
        match ck_opt with
        | Some ck -> Cabol_spada.Spada.flow_program ck
        | None -> []
      in
      let report_ds =
        match ck_opt with
        | Some ck ->
            let r = Vc.generate_and_prove ck in
            r.Vc.diags @ Vc.mode_diags (effective_proof opts) r
        | None -> []
      in
      let all = ds @ fds @ report_ds in
      print_diags_json opts.json all;
      if D.has_error all then 1 else (if not opts.json then print_endline "ok"; 0)
  | _ :: ("compile" as sub) :: rest ->
      let opts = parse_args sub rest in
      let art = compile_opts opts in
      let text =
        if opts.emit_flat then
          (match CE.flat_bytes_gated ~target:Cabol_backend.Backend_config.Cardano_uplc_v3 art with
           | Some bytes -> Bytes.to_string bytes
           | None -> stop 1 "artifact cannot be encoded as Flat (gated encoder refused)")
        else art.Cabol_backend.Backend_artifacts.uplc_text
      in
      (match opts.output with
       | None -> output_string stdout text; 0
       | Some path ->
           (try Out_channel.with_open_bin path (fun oc -> output_string oc text)
            with Sys_error msg -> stop 1 ("cannot write " ^ path ^ ": " ^ msg));
           Printf.printf "stamp=%s ok\n"
             (Cabol_backend.Backend_artifacts.cli_stamp_of_option
                art.Cabol_backend.Backend_artifacts.residual_mode);
           0)
  | _ :: (("eval" | "run") as sub) :: rest ->
      let opts = parse_args sub rest in
      let art = compile_opts opts in
      let inp = inputs_of opts in
      if opts.pluc then begin
        (match CE.pluc_evaluate art inp with
         | Ok r ->
             output_bytes stdout r.Cabol_backend.Pluc_process.stdout;
             output_bytes stderr r.Cabol_backend.Pluc_process.stderr;
             (match r.Cabol_backend.Pluc_process.status with
              | Cabol_backend.Pluc_process.Exited 0 -> 0
              | _ -> 1)
         | Error e -> stop 1 e)
      end else begin
        let ev = CE.evaluate art inp in
        List.iter print_endline (CE.run_outcome_lines sub ev);
        if Cabol_backend.Eval_reference.is_unit_success ev then 0
        else if Cabol_backend.Eval_reference.is_unsupported ev then 3
        else 1
      end
  | _ :: ("cost" as sub) :: rest ->
      let opts = parse_args sub rest in
      let art = compile_opts opts in
      let inp = inputs_of opts in
      let cpu_mem =
        if opts.pluc || inp.CE.context <> None || inp.CE.datum <> None
           || inp.CE.redeemer <> None then begin
          (match CE.pluc_evaluate art inp with
           | Ok r ->
               (match r.Cabol_backend.Pluc_process.status with
                | Cabol_backend.Pluc_process.Exited 0 -> ()
                | _ -> stop 1 "evaluation failed while measuring cost");
               let cost =
                 Cabol_backend.Pluc_process.cost_line_of_output
                   (Bytes.to_string r.Cabol_backend.Pluc_process.stdout
                    ^ Bytes.to_string r.Cabol_backend.Pluc_process.stderr)
               in
               Option.map (fun c -> (c.Cabol_backend.Pluc_process.cpu, c.Cabol_backend.Pluc_process.mem)) cost
           | Error e -> stop 1 e)
        end else None
      in
      List.iter print_endline (CE.cost_lines ?cpu_mem art);
      0
  | _ :: "test" :: rest -> test_command rest
  | _ :: "blaster" :: rest -> Spada_blaster.run rest
  | _ :: "batch" :: rest -> batch_command rest
  | _ :: ("version" | "--version" | "-v") :: _ ->
      print_endline "spada 0.9.2 (language_id=spada)";
      0
  | _ :: ("help" | "--help" | "-h") :: _ -> usage (); 0
  | _ -> usage (); 2

let () =
  let code =
    try main ()
    with
    | Stop (code, message) -> prerr_endline ("spada: " ^ message); code
    | Sys_error message -> prerr_endline ("spada: " ^ message); 1
    | Unix.Unix_error (error, call, path) ->
        Printf.eprintf "spada: %s %S: %s\n" call path (Unix.error_message error);
        1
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
