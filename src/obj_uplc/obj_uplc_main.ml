(** Standalone [objuplc] CLI: check|compile|ir|parse|eval|run|cost.
    Executable-only deps ([unix]/[yojson]) live here so [cabol.obj_uplc]
    stays browser-clean (zarith + cabol.backend only). *)
module D = Cabol_backend.Diagnostic
module CP = Cabol_common.Check_policy
module CE = Cabol_backend.Cli_eval
module A = Cabol_obj_uplc.Obj_uplc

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

type opts = {
  file : string;
  level : Cabol_common.Optimization_level.t;
  output : string option;
  datum : string option;
  redeemer : string option;
  context : string option;
  params : string option;
  json : bool;
  pluc : bool;
  emit_flat : bool;
  debug_labels : bool;
  source_map : bool;
  cli : CP.cli;
}

let value_options =
  [ "-O"; "-o"; "--output"; "--datum"; "--redeemer"; "--context"; "--params" ]

(* A bare --unchecked means all classes. Explicit class lists retain the
   established family spelling, and --checked still wins. *)
let rec normalize_checks = function
  | "--unchecked" :: rest ->
      let is_classes s =
        match CP.add_unchecked CP.empty_cli s with Ok _ -> true | Error _ -> false
      in
      (match rest with
       | s :: tail when is_classes s -> "--unchecked" :: s :: normalize_checks tail
       | _ ->
           ("--unchecked=" ^ String.concat "," (List.map CP.name CP.all))
           :: normalize_checks rest)
  | "--" :: rest -> "--" :: rest
  | flag :: value :: rest when List.mem flag value_options ->
      flag :: value :: normalize_checks rest
  | x :: rest -> x :: normalize_checks rest
  | [] -> []

let parse_level = function
  | "0" -> Cabol_common.Optimization_level.O0
  | "1" -> Cabol_common.Optimization_level.O1
  | "2" -> Cabol_common.Optimization_level.O2
  | "3" -> Cabol_common.Optimization_level.O3
  | other -> stop 2 ("invalid optimization level -O" ^ other)

let parse_args args =
  let (cli, args) =
    match CP.consume ~tool:"obj-uplc" ~value_options (normalize_checks args) with
    | Ok x -> x
    | Error code -> exit code
  in
  let level = ref Cabol_common.Optimization_level.O3 in
  let output = ref None in
  let datum = ref None in
  let redeemer = ref None in
  let context = ref None in
  let params = ref None in
  let json = ref false in
  let pluc = ref false in
  let emit_flat = ref false in
  let debug_labels = ref false in
  let source_map = ref false in
  let file = ref None in
  let rec go = function
    | [] -> ()
    | "--" :: rest ->
        List.iter
          (fun t ->
            match !file with
            | None -> file := Some t
            | Some _ -> stop 2 ("unexpected argument " ^ t))
          rest
    | ("-O0" | "-O1" | "-O2" | "-O3") as t :: rest ->
        level := parse_level (String.sub t 2 1);
        go rest
    | "-O" :: v :: rest -> level := parse_level v; go rest
    | "-O" :: [] -> stop 2 "-O needs a level"
    | "--no-optimize" :: rest ->
        level := Cabol_common.Optimization_level.O0;
        go rest
    | ("-o" | "--output") :: v :: rest -> output := Some v; go rest
    | "-o" :: [] -> stop 2 "-o needs a value"
    | "--output" :: [] -> stop 2 "--output needs a value"
    | "--params" :: [] -> stop 2 "--params needs a value"
    | "--datum" :: [] -> stop 2 "--datum needs a value"
    | "--redeemer" :: [] -> stop 2 "--redeemer needs a value"
    | "--context" :: [] -> stop 2 "--context needs a value"
    | "--params=" :: _ -> stop 2 "--params= needs a value"
    | "--datum=" :: _ -> stop 2 "--datum= needs a value"
    | "--redeemer=" :: _ -> stop 2 "--redeemer= needs a value"
    | "--context=" :: _ -> stop 2 "--context= needs a value"
    | "--output=" :: _ -> stop 2 "--output= needs a value"
    | "-o=" :: _ -> stop 2 "-o= needs a value"
    | "--datum" :: v :: rest -> datum := Some v; go rest
    | "--redeemer" :: v :: rest -> redeemer := Some v; go rest
    | "--context" :: v :: rest -> context := Some v; go rest
    | "--params" :: v :: rest -> params := Some v; go rest
    | "--pluc" :: rest -> pluc := true; go rest
    | "--json" :: rest -> json := true; go rest
    | "--emit-flat" :: rest -> emit_flat := true; go rest
    | "--emit-uplc" :: rest -> go rest
    | "--source-map" :: rest -> source_map := true; go rest
    | "--debug-labels" :: rest -> debug_labels := true; go rest
    | t :: rest when String.length t > 9 && String.sub t 0 9 = "--params=" ->
        params := Some (String.sub t 9 (String.length t - 9));
        go rest
    | t :: rest when String.length t > 8 && String.sub t 0 8 = "--datum=" ->
        datum := Some (String.sub t 8 (String.length t - 8));
        go rest
    | t :: rest when String.length t > 11 && String.sub t 0 11 = "--redeemer=" ->
        redeemer := Some (String.sub t 11 (String.length t - 11));
        go rest
    | t :: rest when String.length t > 10 && String.sub t 0 10 = "--context=" ->
        context := Some (String.sub t 10 (String.length t - 10));
        go rest
    | t :: rest when String.length t > 9 && String.sub t 0 9 = "--output=" ->
        output := Some (String.sub t 9 (String.length t - 9));
        go rest
    | t :: rest when String.length t > 2 && String.sub t 0 2 = "-O" ->
        level := parse_level (String.sub t 2 (String.length t - 2));
        go rest
    | t :: rest when String.length t > 3 && String.sub t 0 3 = "-o=" ->
        output := Some (String.sub t 3 (String.length t - 3));
        go rest
    | t :: _ when String.length t > 0 && t.[0] = '-' ->
        stop 2 ("unknown flag " ^ t)
    | t :: rest -> (
        match !file with
        | None -> file := Some t; go rest
        | Some _ -> stop 2 ("unexpected argument " ^ t))
  in
  go args;
  if !source_map && not !json && !output = None then
    stop 2 "--source-map requires -o OUT or --json";
  {
    file = (match !file with Some f -> f | None -> stop 2 "expected FILE");
    level = !level;
    output = !output;
    datum = !datum;
    redeemer = !redeemer;
    context = !context;
    params = !params;
    json = !json;
    pluc = !pluc;
    emit_flat = !emit_flat;
    debug_labels = !debug_labels;
    source_map = !source_map;
    cli;
  }

let sidecar_of opts =
  match opts.params with
  | None -> None
  | Some p -> Some (p, read_file p)

let policy_of opts =
  let p =
    CP.merge ~cli:opts.cli ~source:[] |> CP.with_d2_for_level opts.level
  in
  CP.report p;
  (* All-on with no explicit check request forwards [None] so the
     checked build keeps the library-default preamble bytes (the
     Pascard route); any suppressed class forwards [Some]. *)
  if CP.cli_requested opts.cli || p.Cabol_common.Check_policy.suppressed <> []
  then Some p
  else None

let compile_opts opts =
  let source = read_file opts.file in
  match
    A.compile_source ~requested_optimization:opts.level
      ~debug_labels:opts.debug_labels ?cabol_checks:(policy_of opts)
      ?params_sidecar:(sidecar_of opts) ~path:opts.file source
  with
  | Ok outcome ->
      print_diags outcome.Cabol_backend.Compile.diagnostics;
      (match outcome.Cabol_backend.Compile.artifacts with
      | Some a -> a
      | None -> stop 1 "compilation produced no artifact")
  | Error ds -> print_diags ds; stop 1 "compilation failed"

let inputs_of opts =
  let parse_opt = function
    | None -> None
    | Some s -> (
        match CE.parse_data s with
        | Ok d -> Some d
        | Error e -> stop 2 e)
  in
  {
    CE.datum = parse_opt opts.datum;
    redeemer = parse_opt opts.redeemer;
    context = parse_opt opts.context;
  }

let hex_of_bytes b =
  let buf = Buffer.create (Bytes.length b * 2) in
  let hex = "0123456789abcdef" in
  Bytes.iter
    (fun c ->
      let n = Char.code c in
      Buffer.add_char buf hex.[n / 16];
      Buffer.add_char buf hex.[n mod 16])
    b;
  Buffer.contents buf

let write_output opts ~residual text =
  match opts.output with
  | None -> output_string stdout text
  | Some path ->
      (try
         Out_channel.with_open_bin path (fun oc -> output_string oc text)
       with Sys_error msg ->
         stop 1 ("cannot write " ^ path ^ ": " ^ msg));
      Printf.printf "stamp=%s ok\n"
        (Cabol_backend.Backend_artifacts.cli_stamp_of_option residual)

let compile_for_test level cli path source =
  let module CP = Cabol_common.Check_policy in
  let level' =
    Option.value level ~default:Cabol_common.Optimization_level.O3
  in
  let checks =
    CP.merge ~cli ~source:[] |> CP.with_d2_for_level level'
  in
  match
    A.compile_source ~requested_optimization:level' ~cabol_checks:checks
      ~path source
  with
  | Ok outcome ->
      print_diags outcome.Cabol_backend.Compile.diagnostics;
      (match outcome.Cabol_backend.Compile.artifacts with
       | Some a
         when not (D.has_error outcome.Cabol_backend.Compile.diagnostics) ->
           Some a
       | _ -> None)
  | Error ds -> print_diags ds; None

let test_command args =
  let module TC = Cabol_testing.Test_cli in
  let module TS = Cabol_testing.Test_spec in
  match TC.parse_args ~tool:"obj-uplc" (normalize_checks args) with
  | Error code -> code
  | Ok opts ->
      TC.run_with_compile ~tool:"obj-uplc" TS.Obj_uplc opts
        ~compile:(fun level cli source ->
          compile_for_test level cli opts.TC.file source)

let blaster_command args =
  let module BF = Cabol_blaster.Blaster_family in
  match BF.parse_blaster_argv ~language:BF.Obj_uplc args with
  | Error code -> code
  | Ok bargs ->
      BF.run_family_blaster ~language:BF.Obj_uplc bargs
        (fun opt cli _dirs filename source ->
          match compile_for_test opt cli filename source with
          | Some a -> Ok a.Cabol_backend.Backend_artifacts.uplc_text
          | None -> Error "objuplc blaster: compilation failed")

let usage () =
  prerr_endline
    "Usage:\n\
    \  objuplc check FILE [--params SIDECAR.json] [--json]\n\
    \  objuplc compile FILE [-o OUT] [-O0|-O1|-O2|-O3] [--params SIDECAR.json] [--emit-flat] [--json] [--source-map] [--debug-labels] [--unchecked[=CLASSES]|--checked=all]\n\
    \  objuplc ir FILE [--json]\n\
    \  objuplc parse FILE [--json]\n\
    \  objuplc eval|run|cost FILE [--datum DATA] [--redeemer DATA] [--context DATA] [--pluc] [--params SIDECAR.json]\n\
    \  objuplc test FILE [--cases N] [--seed N] [--max-shrinks N]\n\
    \  objuplc blaster FILE [-o OUT_DIR]\n\
    \  objuplc midnight check|compile FILE\n\
    \  objuplc --version"

let run_midnight_frontend args =
  Cabol_midnight_frontend.Frontend_cli.run
    ~bounded_source:
      { Cabol_midnight_frontend.Frontend_cli.claims_source =
           (fun ~filename ~source ->
             Cabol_obj_uplc_midnight.Midnight_bounded_vector.claims_source ~filename ~source);
         check_source =
           (fun ~filename ~source ->
             Cabol_obj_uplc_midnight.Midnight_bounded_vector.check_source ~filename ~source) }
    ~map_source:
      { Cabol_midnight_frontend.Frontend_cli.claims_source =
           (fun ~filename ~source ->
             Cabol_obj_uplc_midnight.Midnight_map_check.claims_source ~filename ~source);
         check_source =
           (fun ~filename ~source ->
             Cabol_obj_uplc_midnight.Midnight_map_check.check_source ~filename ~source) }
    ~privacy_source:
      { Cabol_midnight_frontend.Frontend_cli.claims_source =
           (fun ~filename ~source ->
             Cabol_obj_uplc_midnight.Midnight_privacy_check.claims_source ~filename ~source);
         check_source =
           (fun ~filename ~source ->
             Cabol_obj_uplc_midnight.Midnight_privacy_check.check_source ~filename ~source) }
    ~check_source:(fun ~filename ~source ->
      Cabol_obj_uplc_midnight.Midnight_check.check_source ~filename ~source) args

let midnight_selected args =
  Cabol_midnight_frontend.Frontend_cli.selected
    ~claims_source:(fun ~filename ~source ->
      Cabol_obj_uplc_midnight.Midnight_syntax.claims_source ~filename ~source
      || Cabol_obj_uplc_midnight.Midnight_bounded_vector.claims_source ~filename ~source
      || Cabol_obj_uplc_midnight.Midnight_map_check.claims_source ~filename ~source
      || Cabol_obj_uplc_midnight.Midnight_privacy_check.claims_source ~filename ~source) args

let main () =
  match Array.to_list Sys.argv with
  | _ :: ("midnight" :: _ as args) -> run_midnight_frontend args
  | _ :: args when midnight_selected args -> run_midnight_frontend args
  | _ :: ("parse" as _sub) :: rest ->
      let opts = parse_args rest in
      let source = read_file opts.file in
      (match A.parse_source ~path:opts.file source with
      | Error ds -> print_diags ds; 1
      | Ok p ->
          let text = A.Pp.to_string p in
          if opts.json then begin
            print_endline
              (Yojson.Safe.to_string
                 (`Assoc [ ("ok", `Bool true); ("pretty", `String text) ]));
            0
          end
          else begin
            print_string text;
            0
          end)
  | _ :: "check" :: rest ->
      let opts = parse_args rest in
      let source = read_file opts.file in
      let (ds, ck_opt) = A.check_source ~path:opts.file source in
      print_diags ds;
      if D.has_error ds then 1
      else
        (match ck_opt with
        | None -> 1
        | Some ck ->
            (* R1-D1: lowering raises [Ast.Refuse] (e.g. [OU-E-GUARD],
               [OU-E-SEL]) instead of returning [Error]; catch it here
               and emit the located diagnostic like every other
               refusal, never a raw exception dump. *)
            (try (match A.Lower.program_of_checked ck with
               | Error ds2 ->
                   print_diags ds2;
                   1
               | Ok prog -> (
                   let bound_ok =
                     match sidecar_of opts with
                     | None -> true
                     | Some sc -> (
                         match A.Lower.bind_sidecar prog ~sidecar:sc with
                         | Ok _ -> true
                         | Error ds3 -> print_diags ds3; false)
                   in
                if not bound_ok then 1
                else if opts.json then begin
                  print_endline
                    (Yojson.Safe.to_string
                       (`Assoc
                          [ ("ok", `Bool true);
                            ("program", `String prog.Cabol_backend.Cardano_ir.prog_name);
                            ("params",
                             `List
                               (List.map
                                  (fun (n, _) -> `String n)
                                  prog.Cabol_backend.Cardano_ir.script_params)) ]));
                  0
                end
                else begin
                  print_endline "ok";
                  0
                end))
            with A.Ast.Refuse (code, sp, msg, help, related) ->
              print_diags
                [ A.diag_of_refuse (code, sp, msg, help, related) ];
              1))
  | _ :: "ir" :: rest ->
      let opts = parse_args rest in
      let source = read_file opts.file in
      let (ds, ck_opt) = A.check_source ~path:opts.file source in
      print_diags ds;
      if D.has_error ds then begin
        if opts.json then print_endline "{\"ok\":false}";
        1
      end
      else
      (match ck_opt with
      | None -> 1
      | Some ck -> (
          match A.Lower.program_of_checked ck with
          | Error ds2 -> print_diags ds2; 1
          | Ok prog ->
              let purpose =
                match prog.Cabol_backend.Cardano_ir.purpose with
                | None -> "Dispatch"
                | Some p ->
                    Cabol_kernel.Script_context.purpose_to_string p
              in
              if opts.json then begin
                print_endline
                  (Yojson.Safe.to_string
                     (`Assoc
                        [ ("ok", `Bool true);
                          ("name",
                           `String prog.Cabol_backend.Cardano_ir.prog_name);
                          ("purpose", `String purpose);
                          ("params",
                           `List
                             (List.map
                                (fun (n, _) -> `String n)
                                prog.Cabol_backend.Cardano_ir.script_params));
                          ("fns",
                           `List
                             (List.map
                                (fun f -> `String f.Cabol_backend.Cardano_ir.fn_name)
                                prog.Cabol_backend.Cardano_ir.fns)) ]));
                0
              end
              else begin
                Printf.printf "program %s\n"
                  prog.Cabol_backend.Cardano_ir.prog_name;
                Printf.printf "purpose %s\n" purpose;
                List.iter
                  (fun (n, _) -> Printf.printf "param %s\n" n)
                  prog.Cabol_backend.Cardano_ir.script_params;
                List.iter
                  (fun f ->
                    Printf.printf "fn %s\n"
                      f.Cabol_backend.Cardano_ir.fn_name)
                  prog.Cabol_backend.Cardano_ir.fns;
                0
              end))
  | _ :: "compile" :: rest ->
      let opts = parse_args rest in
      let art = compile_opts opts in
      if opts.json then begin
        let fields =
          if opts.emit_flat then begin
            match
              CE.flat_bytes_gated
                ~target:Cabol_backend.Backend_config.Cardano_uplc_v3 art
            with
            | Some bytes -> [ ("flat_hex", `String (hex_of_bytes bytes)) ]
            | None -> stop 1 "artifact cannot be encoded as Flat"
          end
          else [ ("uplc_text", `String art.Cabol_backend.Backend_artifacts.uplc_text) ]
        in
        let fields =
          match art.Cabol_backend.Backend_artifacts.source_map_v3 with
          | Some sm when opts.source_map ->
              fields @ [ ("source_map", `String sm) ]
          | _ -> fields
        in
        let text = Yojson.Safe.to_string (`Assoc fields) in
        (match opts.output with
        | None -> print_endline text; 0
        | Some path ->
            (try
               Out_channel.with_open_bin path (fun oc ->
                   output_string oc (text ^ "\n"))
             with Sys_error msg ->
               stop 1 ("cannot write " ^ path ^ ": " ^ msg));
            Printf.printf "stamp=%s ok\n"
              (Cabol_backend.Backend_artifacts.cli_stamp_of_option
                 art.Cabol_backend.Backend_artifacts.residual_mode);
            0)
      end
      else begin
        let text =
          if opts.emit_flat then
            (match
               CE.flat_bytes_gated
                 ~target:Cabol_backend.Backend_config.Cardano_uplc_v3 art
             with
            | Some bytes -> Bytes.to_string bytes
            | None -> stop 1 "artifact cannot be encoded as Flat")
          else art.Cabol_backend.Backend_artifacts.uplc_text
        in
        write_output opts ~residual:art.Cabol_backend.Backend_artifacts.residual_mode text;
        (match opts.output, art.Cabol_backend.Backend_artifacts.source_map_v3 with
        | Some path, Some sm when opts.source_map ->
            let map_path = path ^ ".map" in
            (try
               Out_channel.with_open_bin map_path (fun oc ->
                   output_string oc (sm ^ "\n"))
             with Sys_error msg ->
               stop 1 ("cannot write " ^ map_path ^ ": " ^ msg));
            0
        | Some _, None when opts.source_map ->
            stop 1 "compilation produced no source map"
        | _ -> 0)
      end
  | _ :: (("eval" | "run") as sub) :: rest ->
      let opts = parse_args rest in
      let art = compile_opts opts in
      let inp = inputs_of opts in
      if opts.pluc then begin
        match CE.pluc_evaluate art inp with
        | Ok r ->
            output_bytes stdout r.Cabol_backend.Pluc_process.stdout;
            output_bytes stderr r.Cabol_backend.Pluc_process.stderr;
            (match r.Cabol_backend.Pluc_process.status with
            | Cabol_backend.Pluc_process.Exited 0 -> 0
            | _ -> 1)
        | Error e -> stop 1 e
      end
      else begin
        let ev = CE.evaluate art inp in
        List.iter print_endline (CE.run_outcome_lines sub ev);
        if Cabol_backend.Eval_reference.is_unit_success ev then 0
        else if Cabol_backend.Eval_reference.is_unsupported ev then 3
        else 1
      end
  | _ :: "cost" :: rest ->
      let opts = parse_args rest in
      let art = compile_opts opts in
      let inp = inputs_of opts in
      let cpu_mem =
        if
          opts.pluc || inp.CE.context <> None || inp.CE.datum <> None
          || inp.CE.redeemer <> None
        then
          match CE.pluc_evaluate art inp with
          | Ok r ->
              (match r.Cabol_backend.Pluc_process.status with
              | Cabol_backend.Pluc_process.Exited 0 -> ()
              | _ -> stop 1 "evaluation failed while measuring cost");
              let out =
                Bytes.to_string r.Cabol_backend.Pluc_process.stdout
                ^ Bytes.to_string r.Cabol_backend.Pluc_process.stderr
              in
              Option.map
                (fun c ->
                  (c.Cabol_backend.Pluc_process.cpu,
                   c.Cabol_backend.Pluc_process.mem))
                (Cabol_backend.Pluc_process.cost_line_of_output out)
          | Error e -> stop 1 e
        else None
      in
      List.iter print_endline (CE.cost_lines ?cpu_mem art);
      0
  | _ :: ("version" | "--version" | "-v") :: _ ->
      print_endline "objuplc 0.9.3";
      0
  | _ :: "test" :: rest -> test_command rest
  | _ :: "blaster" :: rest -> blaster_command rest
  | _ :: ("help" | "--help" | "-h") :: _ -> usage (); 0
  | _ -> usage (); 2

let () =
  let code =
    try main ()
    with
    (* R1-D1 sweep: any subcommand (ir/compile/eval/cost/test/blaster)
       that reaches a lowering [Ast.Refuse] gets the same located
       diagnostic + exit 1, never a raw exception dump. *)
    | A.Ast.Refuse (code, sp, msg, help, related) ->
        print_diags [ A.diag_of_refuse (code, sp, msg, help, related) ];
        1
    | Stop (code, message) -> prerr_endline ("objuplc: " ^ message); code
    | Sys_error message -> prerr_endline ("objuplc: " ^ message); 1
    | Unix.Unix_error (error, call, path) ->
        Printf.eprintf "objuplc: %s %S: %s\n" call path
          (Unix.error_message error);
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
