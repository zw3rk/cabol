(** Uniform CLI over the same CardaQL compiler used by library callers. *)
open Cabol_backend
module C = Cabol_cardaql.Cardaql
module CP = Cabol_common.Check_policy
module CC = Cabol_common.Cli_common
module TC = Cabol_testing.Test_cli
module TS = Cabol_testing.Test_spec

exception Stop of int * string
let stop code message = raise (Stop (code, message))
let result = function Ok x -> x | Error message -> stop 2 message
let read path =
  try In_channel.with_open_bin path In_channel.input_all
  with Sys_error message -> stop 1 ("cannot read " ^ path ^ ": " ^ message)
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
            match (d : Diagnostic.t).primary with
            | Some p -> diag_source_of_file p.Diagnostic.filename
            | None -> None)
      in
      prerr_endline (Diagnostic.render_with_source ?source d))
    ds
let values = [ "-O"; "-o"; "--output"; "--map-output"; "--datum";
               "--redeemer"; "--context"; "--target" ]

(* A bare --unchecked means all classes. Explicit class lists retain the
   established family spelling, and --checked still wins. *)
let rec normalize_checks = function
  | "--unchecked" :: rest ->
      let is_classes s = match CP.add_unchecked CP.empty_cli s with
        | Ok _ -> true | Error _ -> false in
      (match rest with
       | s :: tail when is_classes s -> "--unchecked" :: s :: normalize_checks tail
       | _ -> ("--unchecked=" ^ String.concat "," (List.map CP.name CP.all)) :: normalize_checks rest)
  | "--" :: rest -> "--" :: rest
  | flag :: value :: rest when List.mem flag (values @ ["--cases"; "--seed"; "--max-shrinks"]) ->
      flag :: value :: normalize_checks rest
  | x :: rest -> x :: normalize_checks rest
  | [] -> []

let policy cli level =
  let p = CP.merge ~cli ~source:[] |> CP.with_d2_for_level level in
  CP.report p;
  p

let compile ~path ~level ~checks source =
  let source = result (TC.strip_source TS.Cardaql source) in
  match C.compile_source ~requested_optimization:level ~cabol_checks:checks ~path source with
  | Error ds -> print_diags ds; stop 1 "compilation failed"
  | Ok out ->
      print_diags out.diagnostics;
      match out.artifacts with
      | Some a when not (Diagnostic.has_error out.diagnostics) -> a
      | _ -> stop 1 "compilation produced no artifact"

let parse args =
  let cli, args = match CP.extract ~value_options:values (normalize_checks args) with
    | Ok x -> x | Error (code, message) -> stop code message in
  let p = result (CC.partition ~value_options:values args) in
  let allowed = values @ [ "--source-map"; "--pluc"; "--no-optimize";
                          "--flat"; "--emit-flat"; "--verbose" ] in
  List.iter (fun (name, _) -> if not (List.mem name allowed) then
    stop 2 ("unknown option " ^ name)) p.options;
  (* CardaQL is CARDANO_UPLC_V3 only in v0.8.0: uplcrane targets are
     rejected cleanly rather than silently ignored. *)
  (match CC.last_opt "--target" p with
   | None -> ()
   | Some s -> (
       match Backend_config.target_of_string_opt s with
       | Some
           (Backend_config.Uplcrane_v1 | Backend_config.Uplcrane_v1_ext
            | Backend_config.Uplcrane_v2) ->
           stop 2
             (Printf.sprintf
                "--target %s is not supported by cardaql: CardaQL compiles \
                 to CARDANO_UPLC_V3 only in v0.8.0 (use cardano-uplc-v3)"
                s)
       | Some Backend_config.Cardano_uplc_v3 -> ()
       | Some other ->
           stop 2
             (Printf.sprintf
                "--target %s is not supported by cardaql: CardaQL compiles \
                 to CARDANO_UPLC_V3 only in v0.8.0 (got %s)"
                s (Backend_config.string_of_target other))
       | None ->
           stop 2
             (Printf.sprintf
                "unknown target %S (expected cardano-uplc-v3)" s)));
  let path = result (CC.single_file {p with positionals = p.positionals @ p.trailing}) in
  let level = Option.value (result (CC.level_of_options p.options))
      ~default:Cabol_common.Optimization_level.O3 in
  path, p, level, policy cli level

let inputs p =
  let data flag = Option.map (fun s -> result (Cli_eval.parse_data s)) (CC.last_opt flag p) in
  { Cli_eval.datum = data "--datum"; redeemer = data "--redeemer";
    context = data "--context" }

let write path bytes =
  Out_channel.with_open_bin path (fun oc -> output_string oc bytes)

let publish ~source ~output ~map_path ~text ~map =
  (* Validate all paths before creating either artifact. Temp files live beside
     their destination, so renames cannot cross filesystems. *)
  let canonical path =
    if Sys.file_exists path then Unix.realpath path
    else Filename.concat (Unix.realpath (Filename.dirname path)) (Filename.basename path) in
  let paths = List.map canonical [source; output; map_path] in
  if List.length (List.sort_uniq String.compare paths) <> 3 then
    stop 2 "source, output, and source-map paths must be distinct";
  let temp path = Filename.temp_file ~temp_dir:(Filename.dirname path) ".cardaql-" ".tmp" in
  let tmp = temp output in
  Fun.protect ~finally:(fun () -> if Sys.file_exists tmp then Sys.remove tmp) (fun () ->
    let mt = temp map_path in
    Fun.protect ~finally:(fun () -> if Sys.file_exists mt then Sys.remove mt) (fun () ->
      write tmp text; write mt map;
      Sys.rename mt map_path; Sys.rename tmp output))

let ordinary command args =
  let path, p, level, checks = parse args in
  let source = read path in
  if command = "check" then begin
    let ds = C.check_source ~path (result (TC.strip_source TS.Cardaql source)) in
    print_diags ds;
    if Diagnostic.has_error ds then 1 else (print_endline "ok"; 0)
  end else begin
    let art = compile ~path ~level ~checks source in
    match command with
    | "compile" ->
        let output = match CC.last_opt "-o" p with
          | Some _ as x -> x | None -> CC.last_opt "--output" p in
        let flat = CC.opt_present "--flat" p || CC.opt_present "--emit-flat" p in
        let text = if flat then
            (match Cli_eval.flat_bytes_gated ~target:Backend_config.Cardano_uplc_v3 art with
             | Some bytes -> Bytes.to_string bytes
             | None -> stop 1 "artifact cannot be encoded as Flat (gated encoder refused)")
          else art.uplc_text in
        (match output with
         | None ->
             if CC.opt_present "--source-map" p || CC.opt_present "--map-output" p then
               stop 2 "--source-map/--map-output requires -o OUT";
             output_string stdout text
         | Some output ->
             let map_path = Option.value (CC.last_opt "--map-output" p)
                 ~default:(output ^ ".map") in
             let map = match art.source_map_v3 with
               | Some s -> CP.annotate_json s checks
               | None -> stop 1 "compiler did not produce a source map" in
             publish ~source:path ~output ~map_path ~text ~map;
             Printf.printf "stamp=%s ok\n" (Backend_artifacts.cli_stamp_of_option art.residual_mode));
        0
    | "run" | "eval" ->
        if CC.opt_present "--pluc" p then begin
          let r = match Cli_eval.pluc_evaluate art (inputs p) with
            | Ok r -> r | Error e -> stop 1 e in
          output_bytes stdout r.stdout; output_bytes stderr r.stderr;
          match r.status with Pluc_process.Exited 0 -> 0 | _ -> 1
        end else begin
          let ev = Cli_eval.evaluate art (inputs p) in
          List.iter print_endline (Cli_eval.run_outcome_lines command ev);
          if Eval_reference.is_unit_success ev then 0
          else if Eval_reference.is_unsupported ev then 3 else 1
        end
    | "cost" ->
        let inp = inputs p in
        let cpu_mem =
          if CC.opt_present "--pluc" p || inp.context <> None || inp.datum <> None || inp.redeemer <> None then
            let r = match Cli_eval.pluc_evaluate art inp with
              | Ok r -> r | Error e -> stop 1 e in
            (match r.status with Pluc_process.Exited 0 -> ()
             | _ -> stop 1 "evaluation failed while measuring cost");
            let cost = Pluc_process.cost_line_of_output
                (Bytes.to_string r.stdout ^ Bytes.to_string r.stderr) in
            Option.map (fun c -> c.Pluc_process.cpu, c.mem) cost
          else None in
        List.iter print_endline (Cli_eval.cost_lines ?cpu_mem art); 0
    | _ -> stop 2 ("unknown command " ^ command)
  end

let test args =
  match TC.parse_args ~tool:"cardaql" (normalize_checks args) with
  | Error code -> code
  | Ok opts -> TC.run_with_compile ~tool:"cardaql" TS.Cardaql opts
      ~compile:(fun level cli source ->
        let level = Option.value level ~default:Cabol_common.Optimization_level.O3 in
        try Some (compile ~path:opts.file ~level ~checks:(policy cli level) source)
        with Stop (_, message) -> prerr_endline message; None)

let usage () = print_endline
  "Usage: cardaql compile|check|run|eval|cost|test|blaster [FLAGS] FILE.upql\n\
   Flags may precede or follow FILE. compile: -o OUT, --source-map, --flat;\n\
   -O0..-O3, --unchecked[=CLASSES], --checked=all;\n\
   run/eval/cost: --datum DATA, --redeemer DATA, --context DATA, --pluc.\n\
   blaster: -o OUT_DIR; test: --cases N, --seed N, --max-shrinks N.\n\
   cardaql version"

let run_midnight_frontend args =
  Cabol_midnight_frontend.Frontend_cli.run
    ~bounded_source:
      { Cabol_midnight_frontend.Frontend_cli.claims_source =
           (fun ~filename ~source ->
             Cabol_cardaql_midnight.Midnight_bounded_vector.claims_source ~filename ~source);
         check_source =
           (fun ~filename ~source ->
             Cabol_cardaql_midnight.Midnight_bounded_vector.check_source ~filename ~source) }
    ~map_source:
      { Cabol_midnight_frontend.Frontend_cli.claims_source =
           (fun ~filename ~source ->
             Cabol_cardaql_midnight.Midnight_map_check.claims_source ~filename ~source);
         check_source =
           (fun ~filename ~source ->
             Cabol_cardaql_midnight.Midnight_map_check.check_source ~filename ~source) }
    ~privacy_source:
      { Cabol_midnight_frontend.Frontend_cli.claims_source =
           (fun ~filename ~source ->
             Cabol_cardaql_midnight.Midnight_privacy_check.claims_source ~filename ~source);
         check_source =
           (fun ~filename ~source ->
             Cabol_cardaql_midnight.Midnight_privacy_check.check_source ~filename ~source) }
    ~check_source:(fun ~filename ~source ->
      Cabol_cardaql_midnight.Midnight_check.check_source ~filename ~source) args

let midnight_selected args =
  Cabol_midnight_frontend.Frontend_cli.selected
    ~claims_source:(fun ~filename ~source ->
      Cabol_cardaql_midnight.Midnight_syntax.claims_source ~filename ~source
      || Cabol_cardaql_midnight.Midnight_bounded_vector.claims_source ~filename ~source
      || Cabol_cardaql_midnight.Midnight_map_check.claims_source ~filename ~source
      || Cabol_cardaql_midnight.Midnight_privacy_check.claims_source ~filename ~source) args

let main () = match Array.to_list Sys.argv with
  | _ :: ("version" | "--version" | "-v") :: _ ->
      print_endline (CC.version_banner ~tool:"cardaql" ~version:C.language_version ~language_id:C.language_id); 0
  | _ :: ("help" | "--help" | "-h") :: _ -> usage (); 0
  | _ :: ("midnight" :: _ as args) -> run_midnight_frontend args
  | _ :: args when midnight_selected args -> run_midnight_frontend args
  | _ :: "test" :: args -> test args
  | _ :: "blaster" :: args -> Cardaql_blaster.run (normalize_checks args)
  | _ :: (("compile" | "check" | "run" | "eval" | "cost") as command) :: args -> ordinary command args
  | _ -> usage (); 2

let () =
  let code = try main () with
    | Stop (code, message) -> prerr_endline ("cardaql: " ^ message); code
    | Sys_error message -> prerr_endline ("cardaql: " ^ message); 1
    | Unix.Unix_error (error, call, path) ->
        Printf.eprintf "cardaql: %s %S: %s\n" call path (Unix.error_message error); 1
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
        1 in
  exit code
