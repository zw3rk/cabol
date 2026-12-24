(** Standalone [linada] CLI: check|compile|ir|parse. *)
module D = Cabol_backend.Diagnostic
module CP = Cabol_common.Check_policy
module CE = Cabol_backend.Cli_eval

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
  params : string option;
  datum : string option;
  redeemer : string option;
  context : string option;
  pluc : bool;
  json : bool;
  emit_flat : bool;
  debug_labels : bool;
  source_map : bool;
  cli : CP.cli;
}

let value_options =
  [ "-O"; "-o"; "--output"; "--params"; "--datum"; "--redeemer"; "--context" ]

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

let has_prefix s pre =
  let n = String.length pre in
  String.length s >= n && String.sub s 0 n = pre

let parse_args args =
  let (cli, args) =
    match CP.consume ~tool:"linada" ~value_options (normalize_checks args) with
    | Ok x -> x
    | Error code -> exit code
  in
  let level = ref Cabol_common.Optimization_level.O3 in
  let output = ref None in
  let params = ref None in
  let datum = ref None in
  let redeemer = ref None in
  let context = ref None in
  let pluc = ref false in
  let json = ref false in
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
    | ("-o" | "--output") :: v :: rest -> output := Some v; go rest
    | ("-o" | "--output") :: [] -> stop 2 "-o/--output needs a value"
    | "--params" :: v :: rest -> params := Some v; go rest
    | "--params" :: [] -> stop 2 "--params needs a value"
    | "--datum" :: v :: rest -> datum := Some v; go rest
    | "--datum" :: [] -> stop 2 "--datum needs a value"
    | "--redeemer" :: v :: rest -> redeemer := Some v; go rest
    | "--redeemer" :: [] -> stop 2 "--redeemer needs a value"
    | "--context" :: v :: rest -> context := Some v; go rest
    | "--context" :: [] -> stop 2 "--context needs a value"
    | "--pluc" :: rest -> pluc := true; go rest
    | "--json" :: rest -> json := true; go rest
    | "--emit-flat" :: rest -> emit_flat := true; go rest
    | "--emit-uplc" :: rest -> go rest
    | "--source-map" :: rest -> source_map := true; go rest
    | "--debug-labels" :: rest -> debug_labels := true; go rest
    | t :: rest when has_prefix t "--params=" ->
        params := Some (String.sub t 9 (String.length t - 9));
        go rest
    | t :: rest when has_prefix t "--datum=" ->
        datum := Some (String.sub t 8 (String.length t - 8));
        go rest
    | t :: rest when has_prefix t "--redeemer=" ->
        redeemer := Some (String.sub t 11 (String.length t - 11));
        go rest
    | t :: rest when has_prefix t "--context=" ->
        context := Some (String.sub t 10 (String.length t - 10));
        go rest
    | t :: rest when has_prefix t "--output=" ->
        output := Some (String.sub t 9 (String.length t - 9));
        go rest
    | t :: rest when has_prefix t "-o=" ->
        output := Some (String.sub t 3 (String.length t - 3));
        go rest
    | t :: rest when has_prefix t "-O" ->
        level := parse_level (String.sub t 2 (String.length t - 2));
        go rest
    | t :: _ when String.length t > 0 && t.[0] = '-' ->
        stop 2 ("unknown flag " ^ t)
    | t :: rest -> (
        match !file with
        | None -> file := Some t; go rest
        | Some _ -> stop 2 ("unexpected argument " ^ t))
  in
  go args;
  {
    file = (match !file with Some f -> f | None -> stop 2 "expected FILE");
    level = !level;
    output = !output;
    params = !params;
    datum = !datum;
    redeemer = !redeemer;
    context = !context;
    pluc = !pluc;
    json = !json;
    emit_flat = !emit_flat;
    debug_labels = !debug_labels;
    source_map = !source_map;
    cli;
  }

let sidecar_of opts =
  match opts.params with
  | None -> None
  | Some p -> Some (p, read_file p)

let hex_of_bytes b =
  let buf = Buffer.create (Bytes.length b * 2) in
  Bytes.iter
    (fun c ->
      let n = Char.code c in
      Buffer.add_char buf "0123456789abcdef".[n / 16];
      Buffer.add_char buf "0123456789abcdef".[n mod 16])
    b;
  Buffer.contents buf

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
    Cabol_linada.Linada.compile_source ~requested_optimization:opts.level
      ~debug_labels:opts.debug_labels ?cabol_checks:(policy_of opts)
      ?params_sidecar:(sidecar_of opts) ~path:opts.file source
  with
  | Ok outcome ->
      print_diags outcome.Cabol_backend.Compile.diagnostics;
      (match outcome.Cabol_backend.Compile.artifacts with
      | Some a -> a
      | None -> stop 1 "compilation produced no artifact")
  | Error ds -> print_diags ds; stop 1 "compilation failed"

let emit_text opts art =
  if opts.json then begin
    let fields = ref [] in
    if opts.emit_flat then begin
      (match CE.flat_bytes_gated ~target:Cabol_backend.Backend_config.Cardano_uplc_v3 art with
      | Some bytes ->
          fields := ("flat_hex", `String (hex_of_bytes bytes)) :: !fields
      | None -> stop 1 "artifact cannot be encoded as Flat")
    end else
      fields :=
        ("uplc", `String art.Cabol_backend.Backend_artifacts.uplc_text) :: !fields;
    if opts.source_map then
      (match art.Cabol_backend.Backend_artifacts.source_map_v3 with
      | Some sm -> fields := ("source_map", `String sm) :: !fields
      | None -> ())
    else ();
    Yojson.Safe.to_string (`Assoc (List.rev !fields)) ^ "\n"
  end else if opts.emit_flat then begin
    (* Raw Flat bytes, like every other family CLI; hex text is only
       for the --json flat_hex field above. *)
    match CE.flat_bytes_gated ~target:Cabol_backend.Backend_config.Cardano_uplc_v3 art with
    | Some bytes -> Bytes.to_string bytes
    | None -> stop 1 "artifact cannot be encoded as Flat"
  end else art.Cabol_backend.Backend_artifacts.uplc_text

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

let compile_for_test level cli path source =
  let module CP = Cabol_common.Check_policy in
  let level' =
    Option.value level ~default:Cabol_common.Optimization_level.O3
  in
  let checks =
    CP.merge ~cli ~source:[] |> CP.with_d2_for_level level'
  in
  match
    Cabol_linada.Linada.compile_source ~requested_optimization:level'
      ~cabol_checks:checks ~path source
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
  match TC.parse_args ~tool:"linada" (normalize_checks args) with
  | Error code -> code
  | Ok opts ->
      TC.run_with_compile ~tool:"linada" TS.Linada opts
        ~compile:(fun level cli source ->
          compile_for_test level cli opts.TC.file source)

let blaster_command args =
  let module BF = Cabol_blaster.Blaster_family in
  match BF.parse_blaster_argv ~language:BF.Linada args with
  | Error code -> code
  | Ok bargs ->
      BF.run_family_blaster ~language:BF.Linada bargs
        (fun opt cli _dirs filename source ->
          match compile_for_test opt cli filename source with
          | Some a -> Ok a.Cabol_backend.Backend_artifacts.uplc_text
          | None -> Error "linada blaster: compilation failed")

let usage () =
  prerr_endline
    "Usage:\n\
    \  linada check FILE [--params SIDECAR.json]\n\
    \  linada compile FILE [-o OUT] [-O0|-O1|-O2|-O3] [--params SIDECAR.json] [--emit-flat] [--json] [--source-map] [--debug-labels] [--unchecked[=CLASSES]|--checked=all]\n\
    \  linada ir FILE [--params SIDECAR.json]\n\
    \  linada parse FILE\n\
    \  linada run|eval FILE [--datum DATA] [--redeemer DATA] [--context DATA] [--pluc]\n\
    \  linada cost FILE [--datum DATA] [--redeemer DATA] [--context DATA] [--pluc]\n\
    \  linada test FILE [--cases N] [--seed N] [--max-shrinks N]\n\
    \  linada blaster FILE [-o OUT_DIR]\n\
    \  linada --version"

let ir_report prog =
  Printf.printf "program %s\n" prog.Cabol_backend.Cardano_ir.prog_name;
  Printf.printf "purpose %s\n"
    (match prog.Cabol_backend.Cardano_ir.purpose with
    | Some Cabol_kernel.Script_context.Spending -> "spending"
    | Some Cabol_kernel.Script_context.Minting -> "minting"
    | Some Cabol_kernel.Script_context.Certifying -> "certifying"
    | Some Cabol_kernel.Script_context.Rewarding -> "rewarding"
    | Some Cabol_kernel.Script_context.Voting -> "voting"
    | Some Cabol_kernel.Script_context.Proposing -> "proposing"
    | None -> "dispatch");
  List.iter
    (fun (n, _) -> Printf.printf "param %s\n" n)
    prog.Cabol_backend.Cardano_ir.script_params;
  List.iter
    (fun f -> Printf.printf "fn %s\n" f.Cabol_backend.Cardano_ir.fn_name)
    prog.Cabol_backend.Cardano_ir.fns;
  0

let run_midnight_frontend args =
  Cabol_midnight_frontend.Frontend_cli.run
    ~bounded_source:
      { Cabol_midnight_frontend.Frontend_cli.claims_source =
           (fun ~filename ~source ->
             Cabol_linada_midnight.Midnight_bounded_vector.claims_source ~filename ~source);
         check_source =
           (fun ~filename ~source ->
             Cabol_linada_midnight.Midnight_bounded_vector.check_source ~filename ~source) }
    ~map_source:
      { Cabol_midnight_frontend.Frontend_cli.claims_source =
           (fun ~filename ~source ->
             Cabol_linada_midnight.Midnight_map_check.claims_source ~filename ~source);
         check_source =
           (fun ~filename ~source ->
             Cabol_linada_midnight.Midnight_map_check.check_source ~filename ~source) }
    ~privacy_source:
      { Cabol_midnight_frontend.Frontend_cli.claims_source =
           (fun ~filename ~source ->
             Cabol_linada_midnight.Midnight_privacy_check.claims_source ~filename ~source);
         check_source =
           (fun ~filename ~source ->
             Cabol_linada_midnight.Midnight_privacy_check.check_source ~filename ~source) }
    ~check_source:(fun ~filename ~source ->
      Cabol_linada_midnight.Midnight_check.check_source ~filename ~source) args

let midnight_selected args =
  Cabol_midnight_frontend.Frontend_cli.selected
    ~claims_source:(fun ~filename ~source ->
      Cabol_linada_midnight.Midnight_syntax.claims_source ~filename ~source
      || Cabol_linada_midnight.Midnight_bounded_vector.claims_source ~filename ~source
      || Cabol_linada_midnight.Midnight_map_check.claims_source ~filename ~source
      || Cabol_linada_midnight.Midnight_privacy_check.claims_source ~filename ~source) args

let main () =
  match Array.to_list Sys.argv with
  | _ :: ("midnight" :: _ as args) -> run_midnight_frontend args
  | _ :: args when midnight_selected args -> run_midnight_frontend args
  | _ :: ("--version" | "-v" | "version") :: _ ->
      print_endline "linada 0.9.1";
      0
  | _ :: "parse" :: rest ->
      let opts = parse_args rest in
      let source = read_file opts.file in
      (match Cabol_linada.Linada.parse_source ~path:opts.file source with
      | Error ds -> print_diags ds; 1
      | Ok p ->
          let text = Cabol_linada.Linada.Pp.program_to_string p in
          if opts.json then begin
            print_endline
              (Yojson.Safe.to_string
                 (`Assoc [ ("ok", `Bool true); ("pretty", `String text) ]));
            0
          end else begin
            print_string text;
            0
          end)
  | _ :: "check" :: rest ->
      (* full check + lowering + sidecar binding *)
      let opts = parse_args rest in
      let source = read_file opts.file in
      let result =
        try
          let p = Cabol_linada.Linada.Parse.parse_source ~path:opts.file source in
          let ck = Cabol_linada.Linada.Check.check_program p in
          (match Cabol_linada.Linada.Lower.program_of_checked ck with
          | Error ds -> Error ds
          | Ok prog -> (
              match sidecar_of opts with
              | None -> Ok prog
              | Some sc -> (
                  match Cabol_linada.Linada.Lower.bind_sidecar prog ~sidecar:sc with
                  | Ok _ -> Ok prog
                  | Error ds -> Error ds)))
        with Cabol_linada.Linada.Ast.Refuse (code, sp, msg, help, related) ->
          Error
            [
              D.error ~code ~message:msg ~primary:sp ?help ~related
                ~origin:(Cabol_linada.Linada.Ast.origin_of_code code)
                ~language_id:"linada" ();
            ]
      in
      let purpose_str prog =
        match prog.Cabol_backend.Cardano_ir.purpose with
        | Some Cabol_kernel.Script_context.Spending -> "spending"
        | Some Cabol_kernel.Script_context.Minting -> "minting"
        | Some Cabol_kernel.Script_context.Certifying -> "certifying"
        | Some Cabol_kernel.Script_context.Rewarding -> "rewarding"
        | Some Cabol_kernel.Script_context.Voting -> "voting"
        | Some Cabol_kernel.Script_context.Proposing -> "proposing"
        | None -> "dispatch"
      in
      (match result with
      | Ok prog when opts.json ->
          print_endline
            (Yojson.Safe.to_string
               (`Assoc
                  [
                    ("ok", `Bool true);
                    ( "program",
                      `String prog.Cabol_backend.Cardano_ir.prog_name );
                    ("purpose", `String (purpose_str prog));
                  ]));
          0
      | Error ds when opts.json ->
          print_endline
            (Yojson.Safe.to_string
               (`Assoc
                  [
                    ("ok", `Bool false);
                    ( "diagnostics",
                      `List
                        (List.map
                           (fun d ->
                             `Assoc
                               [
                                 ("code", `String d.D.code);
                                 ("message", `String d.D.message);
                               ])
                           ds) );
                  ]));
          1
      | Ok prog ->
          Printf.printf "%s (%s) ok\n" prog.Cabol_backend.Cardano_ir.prog_name
            (match prog.Cabol_backend.Cardano_ir.purpose with
            | Some Cabol_kernel.Script_context.Spending -> "spending"
            | Some Cabol_kernel.Script_context.Minting -> "minting"
            | Some Cabol_kernel.Script_context.Certifying -> "certifying"
            | Some Cabol_kernel.Script_context.Rewarding -> "rewarding"
            | Some Cabol_kernel.Script_context.Voting -> "voting"
            | Some Cabol_kernel.Script_context.Proposing -> "proposing"
            | None -> "dispatch");
          0
      | Error ds -> print_diags ds; 1)
  | _ :: "ir" :: rest ->
      let opts = parse_args rest in
      let source = read_file opts.file in
      (match Cabol_linada.Linada.program_of_source ~path:opts.file source with
      | Error ds -> print_diags ds; 1
      | Ok prog -> (
          match sidecar_of opts with
          | Some sc -> (
              match Cabol_linada.Linada.Lower.bind_sidecar prog ~sidecar:sc with
              | Error ds -> print_diags ds; 1
              | Ok _ -> ir_report prog)
          | None -> ir_report prog))
  | _ :: "compile" :: rest ->
      let opts = parse_args rest in
      let art = compile_opts opts in
      let text = emit_text opts art in
      (match opts.output with
      | None -> output_string stdout text; 0
      | Some path ->
          (try Out_channel.with_open_bin path (fun oc -> output_string oc text)
           with Sys_error msg -> stop 1 ("cannot write " ^ path ^ ": " ^ msg));
          (* M1: non-JSON --source-map writes a .map sidecar next to -o *)
          if opts.source_map && not opts.json then
            (match art.Cabol_backend.Backend_artifacts.source_map_v3 with
            | Some sm ->
                let map_path = path ^ ".map" in
                (try Out_channel.with_open_bin map_path (fun oc -> output_string oc sm)
                 with Sys_error msg ->
                   stop 1 ("cannot write " ^ map_path ^ ": " ^ msg))
            | None -> ());
          if not opts.json then
            Printf.printf "stamp=%s ok\n"
              (Cabol_backend.Backend_artifacts.cli_stamp_of_option
                 art.Cabol_backend.Backend_artifacts.residual_mode);
          0)
  | _ :: (("eval" | "run") as sub) :: rest ->
      let opts = parse_args rest in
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
  | _ :: "cost" :: rest ->
      let opts = parse_args rest in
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
              let out =
                Bytes.to_string r.Cabol_backend.Pluc_process.stdout
                ^ Bytes.to_string r.Cabol_backend.Pluc_process.stderr
              in
              Option.map
                (fun c -> (c.Cabol_backend.Pluc_process.cpu, c.Cabol_backend.Pluc_process.mem))
                (Cabol_backend.Pluc_process.cost_line_of_output out)
          | Error e -> stop 1 e)
        end else None
      in
      List.iter print_endline (CE.cost_lines ?cpu_mem art);
      0
  | _ :: "test" :: rest -> test_command rest
  | _ :: "blaster" :: rest -> blaster_command rest
  | _ :: ("help" | "--help" | "-h") :: _ -> usage (); 0
  | _ -> usage (); 2

let () =
  let code =
    try main ()
    with
    | Stop (code, message) -> prerr_endline ("linada: " ^ message); code
    | Sys_error message -> prerr_endline ("linada: " ^ message); 1
    | Unix.Unix_error (error, call, path) ->
        Printf.eprintf "linada: %s %S: %s\n" call path (Unix.error_message error);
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
