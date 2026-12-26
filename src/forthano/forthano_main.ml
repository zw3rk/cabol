(** Standalone [forthano] CLI: [compile|check|eval|run|cost|test|blaster].
    Executable-only deps ([unix]/[yojson]) live here so [cabol.forthano]
    stays browser-clean. [--params sidecar.json] applies a SUB-PARAM-1
    deployment sidecar through [Cabol_backend.Apply_params] (the
    [BE-PARAM-*] codes are preserved); declared names are the
    lower-cased [PARAM] names, e.g. [PARAM OWNER PKH] is ["owner"]. *)
module D = Cabol_backend.Diagnostic
module CP = Cabol_common.Check_policy
module Lower = Cabol_forthano.Forthano.Lower
module Check = Cabol_forthano.Forthano.Check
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
  level : string;
  output : string option;
  debug_labels : bool;
  pluc : bool;
  datum : string option;
  redeemer : string option;
  context : string option;
  params : string option;
  emit_flat : bool;
  json : bool;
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

let level_of_string = function
  | "-O0" | "--no-optimize" -> Cabol_common.Optimization_level.O0
  | "-O1" -> Cabol_common.Optimization_level.O1
  | "-O2" -> Cabol_common.Optimization_level.O2
  | _ -> Cabol_common.Optimization_level.O3

let parse_args args =
  let (cli, args) =
    match CP.consume ~tool:"forthano" ~value_options (normalize_checks args) with
    | Ok x -> x
    | Error code -> exit code
  in
  let level = ref "-O1" in
  let output = ref None in
  let debug_labels = ref false in
  let pluc = ref false in
  let datum = ref None in
  let redeemer = ref None in
  let context = ref None in
  let params = ref None in
  let emit_flat = ref false in
  let json = ref false in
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
    | ("-O0" | "-O1" | "-O2" | "-O3") as t :: rest -> level := t; go rest
    | "-O" :: v :: rest ->
        if List.mem v [ "0"; "1"; "2"; "3" ] then (level := "-O" ^ v; go rest)
        else stop 2 ("invalid optimization level -O" ^ v)
    | "-O" :: [] -> stop 2 "-O needs a level"
    | "--no-optimize" :: rest -> level := "-O0"; go rest
    | "-o" :: v :: rest -> output := Some v; go rest
    | "-o" :: [] -> stop 2 "-o needs a value"
    | "--output" :: v :: rest -> output := Some v; go rest
    | "--output" :: [] -> stop 2 "--output needs a value"
    | "--params" :: v :: rest -> params := Some v; go rest
    | "--params" :: [] -> stop 2 "--params needs a value"
    | "--datum" :: v :: rest -> datum := Some v; go rest
    | "--datum" :: [] -> stop 2 "--datum needs a value"
    | "--redeemer" :: v :: rest -> redeemer := Some v; go rest
    | "--redeemer" :: [] -> stop 2 "--redeemer needs a value"
    | "--context" :: v :: rest -> context := Some v; go rest
    | "--context" :: [] -> stop 2 "--context needs a value"
    | "--debug-labels" :: rest -> debug_labels := true; go rest
    | "--emit-uplc" :: rest -> go rest
    | "--emit-flat" :: rest -> emit_flat := true; go rest
    | "--pluc" :: rest -> pluc := true; go rest
    | "--json" :: rest -> json := true; go rest
    | "--source-map" :: rest -> source_map := true; go rest
    | t :: _rest when String.length t > 2 && String.sub t 0 2 = "-O" ->
        stop 2 ("invalid optimization level " ^ t)
    | t :: rest when String.length t > 3 && String.sub t 0 3 = "-o=" ->
        output := Some (String.sub t 3 (String.length t - 3)); go rest
    | t :: rest when String.length t > 9 && String.sub t 0 9 = "--output=" ->
        output := Some (String.sub t 9 (String.length t - 9)); go rest
    | t :: rest when String.length t > 9 && String.sub t 0 9 = "--params=" ->
        params := Some (String.sub t 9 (String.length t - 9)); go rest
    | t :: rest when String.length t > 8 && String.sub t 0 8 = "--datum=" ->
        datum := Some (String.sub t 8 (String.length t - 8)); go rest
    | t :: rest when String.length t > 11 && String.sub t 0 11 = "--redeemer=" ->
        redeemer := Some (String.sub t 11 (String.length t - 11)); go rest
    | t :: rest when String.length t > 10 && String.sub t 0 10 = "--context=" ->
        context := Some (String.sub t 10 (String.length t - 10)); go rest
    | t :: _rest when t <> "" && t.[0] = '-' -> stop 2 ("unknown option " ^ t)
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
    | None -> stop 2 "usage: forthano <command> <file>"
  in
  { file; level = !level; output = !output; debug_labels = !debug_labels;
    pluc = !pluc; datum = !datum; redeemer = !redeemer; context = !context;
    params = !params; emit_flat = !emit_flat; json = !json;
    source_map = !source_map; cli }

let sidecar_of opts =
  match opts.params with
  | None -> None
  | Some p -> Some (p, read_file p)

let policy_of_level cli level_s =
  let p =
    CP.merge ~cli ~source:[] |> CP.with_d2_for_level (level_of_string level_s)
  in
  CP.report p;
  if CP.cli_requested cli || p.Cabol_common.Check_policy.suppressed <> []
  then Some p
  else None

let compile_opts opts =
  let source = read_file opts.file in
  match
    Lower.compile_source ~optimization:opts.level
      ?cabol_checks:(policy_of_level opts.cli opts.level)
      ~debug_labels:opts.debug_labels
      ?emit_source_map:(if opts.source_map then Some true else None)
      ?params_sidecar:(sidecar_of opts) ~path:opts.file source
  with
  | Error ds -> print_diags ds; stop 1 "compilation failed"
  | Ok outcome ->
      print_diags outcome.Cabol_backend.Compile.diagnostics;
      (match outcome.Cabol_backend.Compile.artifacts with
      | Some a -> a
      | None -> stop 1 "compilation produced no artifacts")

let inputs_of opts =
  let data = function
    | None -> None
    | Some s -> (
        match CE.parse_data s with
        | Ok d -> Some d
        | Error msg -> stop 1 msg)
  in
  { CE.datum = data opts.datum; redeemer = data opts.redeemer;
    context = data opts.context }

let level_string = function
  | Cabol_common.Optimization_level.O0 -> "-O0"
  | Cabol_common.Optimization_level.O1 -> "-O1"
  | Cabol_common.Optimization_level.O2 -> "-O2"
  | Cabol_common.Optimization_level.O3 -> "-O3"

let test_command args =
  let module TC = Cabol_testing.Test_cli in
  let module TS = Cabol_testing.Test_spec in
  match TC.parse_args ~tool:"forthano" (normalize_checks args) with
  | Error code -> code
  | Ok opts ->
      TC.run_with_compile ~tool:"forthano" TS.Forthano opts
        ~compile:(fun level cli source ->
          let level' =
            Option.value level ~default:Cabol_common.Optimization_level.O3
          in
          let checks =
            CP.merge ~cli ~source:[] |> CP.with_d2_for_level level'
          in
          match
            Lower.compile_source
              ?optimization:(Option.map level_string level)
              ~cabol_checks:checks
              ~path:opts.TC.file source
          with
          | Ok outcome ->
              print_diags outcome.Cabol_backend.Compile.diagnostics;
              (match outcome.Cabol_backend.Compile.artifacts with
               | Some a
                 when not
                        (D.has_error
                           outcome.Cabol_backend.Compile.diagnostics) ->
                   Some a
               | _ -> None)
          | Error ds -> print_diags ds; None)

let blaster_command args =
  let module BF = Cabol_blaster.Blaster_family in
  match BF.parse_blaster_argv ~language:BF.Forthano args with
  | Error code -> code
  | Ok bargs ->
      BF.run_family_blaster ~language:BF.Forthano bargs
        (fun opt cli _dirs filename source ->
          let level' =
            Option.value opt ~default:Cabol_common.Optimization_level.O3
          in
          let checks =
            CP.merge ~cli ~source:[] |> CP.with_d2_for_level level'
          in
          match
            Lower.compile_source
              ?optimization:(Option.map level_string opt)
              ~cabol_checks:checks
              ~path:filename source
          with
          | Error ds ->
              Error (String.concat "\n" (List.map D.to_string ds))
          | Ok outcome ->
              if D.has_error outcome.Cabol_backend.Compile.diagnostics then
                Error
                  (String.concat "\n"
                     (List.map D.to_string
                        outcome.Cabol_backend.Compile.diagnostics))
              else
                (match outcome.Cabol_backend.Compile.artifacts with
                 | Some a ->
                     Ok a.Cabol_backend.Backend_artifacts.uplc_text
                 | None -> Error "forthano blaster: no artifact produced"))

let usage () =
  prerr_endline
    "usage: forthano <compile|check|ir|eval|run|cost> <file> [--params sidecar.json] [-O0|-O1|-O2|-O3] [-o out] [--datum D] [--redeemer R] [--context C] [--pluc] [--unchecked[=CLASSES]|--checked=all]";

  prerr_endline
    "       forthano test <file> [--cases N] [--seed N] [--max-shrinks N]";
  prerr_endline "       forthano blaster <file> -o OUT_DIR";
  prerr_endline "       forthano --version"

let run_midnight_frontend args =
  Cabol_midnight_frontend.Frontend_cli.run
    ~bounded_source:
      { Cabol_midnight_frontend.Frontend_cli.claims_source =
           (fun ~filename ~source ->
             Cabol_forthano_midnight.Midnight_bounded_vector.claims_source ~filename ~source);
         check_source =
           (fun ~filename ~source ->
             Cabol_forthano_midnight.Midnight_bounded_vector.check_source ~filename ~source) }
    ~map_source:
      { Cabol_midnight_frontend.Frontend_cli.claims_source =
           (fun ~filename ~source ->
             Cabol_forthano_midnight.Midnight_map_check.claims_source ~filename ~source);
         check_source =
           (fun ~filename ~source ->
             Cabol_forthano_midnight.Midnight_map_check.check_source ~filename ~source) }
    ~privacy_source:
      { Cabol_midnight_frontend.Frontend_cli.claims_source =
           (fun ~filename ~source ->
             Cabol_forthano_midnight.Midnight_privacy_check.claims_source ~filename ~source);
         check_source =
           (fun ~filename ~source ->
             Cabol_forthano_midnight.Midnight_privacy_check.check_source ~filename ~source) }
    ~check_source:(fun ~filename ~source ->
      Cabol_forthano_midnight.Midnight_check.check_source ~filename ~source) args

let midnight_selected args =
  Cabol_midnight_frontend.Frontend_cli.selected
    ~claims_source:(fun ~filename ~source ->
      Cabol_forthano_midnight.Midnight_syntax.claims_source ~filename ~source
      || Cabol_forthano_midnight.Midnight_bounded_vector.claims_source ~filename ~source
      || Cabol_forthano_midnight.Midnight_map_check.claims_source ~filename ~source
      || Cabol_forthano_midnight.Midnight_privacy_check.claims_source ~filename ~source) args

let main () =
  match Array.to_list Sys.argv with
  | _ :: ("midnight" :: _ as args) -> run_midnight_frontend args
  | _ :: args when midnight_selected args -> run_midnight_frontend args
  | _ :: "compile" :: rest ->
      let opts = parse_args rest in
      let art = compile_opts opts in
      if opts.source_map then begin
        let map_path =
          match opts.output with
          | Some p -> p ^ ".map"
          | None -> opts.file ^ ".uplc.map"
        in
        (match art.Cabol_backend.Backend_artifacts.source_map_v3 with
        | None -> stop 1 "compilation produced no source map"
        | Some text ->
            (try Out_channel.with_open_bin map_path (fun oc -> output_string oc text)
             with Sys_error msg ->
               stop 1 ("cannot write " ^ map_path ^ ": " ^ msg)))
      end;
      let (text, flat_hex) =
        if opts.emit_flat then
          (match
             CE.flat_bytes_gated
               ~target:Cabol_backend.Backend_config.Cardano_uplc_v3 art
           with
          | Some bytes ->
              let hex =
                String.concat ""
                  (List.init (Bytes.length bytes) (fun i ->
                       Printf.sprintf "%02x" (Bytes.get_uint8 bytes i)))
              in
              (Bytes.to_string bytes, Some hex)
          | None ->
              stop 1 "artifact cannot be encoded as Flat (gated encoder refused)")
        else (art.Cabol_backend.Backend_artifacts.uplc_text, None)
      in
      if opts.json then begin
        let payload =
          Yojson.Safe.to_string
            (`Assoc
               (match flat_hex with
               | Some hex -> [ ("flat_hex", `String hex) ]
               | None -> [ ("uplc_text", `String text) ]))
        in
        (match opts.output with
        | Some p ->
            (try Out_channel.with_open_bin p (fun oc -> output_string oc (payload ^ "\n"))
             with Sys_error msg -> stop 1 ("cannot write " ^ p ^ ": " ^ msg))
        | None -> print_endline payload);
        0
      end else begin
        (match opts.output with
        | Some p ->
            (try Out_channel.with_open_bin p (fun oc -> output_string oc text)
             with Sys_error msg -> stop 1 ("cannot write " ^ p ^ ": " ^ msg))
        | None -> print_string text);
        0
      end
  | _ :: "check" :: rest ->
      let opts = parse_args rest in
      let source = read_file opts.file in
      let (ds, ck_opt) = Check.check_source ~path:opts.file source in
      if D.has_error ds then (print_diags ds; 1)
      else
        (match ck_opt with
        | None -> print_diags ds; 1
        | Some ck -> (
            match Lower.build_program ck with
            | Error ds2 -> print_diags (ds @ ds2); 1
            | Ok prog -> (
                match sidecar_of opts with
                | None -> print_diags ds; 0
                | Some sc ->
                    let tys =
                      List.map (fun (n, ty, _) -> (n, ty)) ck.Check.ck_params
                    in
                    (match Lower.bind_sidecar ~param_tys:tys prog ~sidecar:sc with
                    | Error ds3 -> print_diags ds3; 1
                    | Ok _ -> print_diags ds; 0))))
  | _ :: (("eval" | "run") as sub) :: rest ->
      let opts = parse_args rest in
      let art = compile_opts opts in
      let inp = inputs_of opts in
      if opts.pluc then
        (match CE.pluc_evaluate art inp with
        | Ok r ->
            output_bytes stdout r.Cabol_backend.Pluc_process.stdout;
            output_bytes stderr r.Cabol_backend.Pluc_process.stderr;
            (match r.Cabol_backend.Pluc_process.status with
            | Cabol_backend.Pluc_process.Exited 0 -> 0
            | _ -> 1)
        | Error e -> stop 1 e)
      else begin
        let ev = CE.evaluate art inp in
        List.iter print_endline (CE.run_outcome_lines sub ev);
        if Cabol_backend.Eval_reference.is_unit_success ev then 0
        else if Cabol_backend.Eval_reference.is_unsupported ev then 3
        else 1
      end
  | _ :: "ir" :: rest ->
      let opts = parse_args rest in
      let source = read_file opts.file in
      (match Lower.program_of_source ~path:opts.file source with
       | Error ds -> print_diags ds; 1
       | Ok prog ->
           let open Cabol_backend.Cardano_ir in
           let purpose_str = function
             | None -> "none"
             | Some Cabol_kernel.Script_context.Spending -> "Spending"
             | Some Cabol_kernel.Script_context.Minting -> "Minting"
             | Some Cabol_kernel.Script_context.Rewarding -> "Rewarding"
             | Some Cabol_kernel.Script_context.Certifying -> "Certifying"
             | Some Cabol_kernel.Script_context.Voting -> "Voting"
             | Some Cabol_kernel.Script_context.Proposing -> "Proposing"
           in
           Printf.printf "program: %s\n" prog.prog_name;
           Printf.printf "purpose: %s\n" (purpose_str prog.purpose);
           List.iter
             (fun (n, _) -> Printf.printf "param: %s\n" n)
             prog.script_params;
           List.iter
             (fun (f : Cabol_backend.Cardano_ir.fn_decl) ->
               Printf.printf "fn %s (%d params, %d nodes)\n" f.fn_name
                 (List.length f.fn_params)
                 (Lower.count_expr_nodes f.fn_body))
             prog.fns;
           Printf.printf "body: %d nodes\n"
             (Lower.count_expr_nodes prog.body);
           0)
  | _ :: "cost" :: rest ->
      let opts = parse_args rest in
      let art = compile_opts opts in
      List.iter print_endline (CE.cost_lines art);
      0
  | _ :: "test" :: rest -> test_command rest
  | _ :: "blaster" :: rest -> blaster_command rest
  | _ :: ("version" | "--version" | "-v") :: _ ->
      print_endline "forthano 0.9.2 (language_id=forthano)";
      0
  | _ :: ("help" | "--help" | "-h") :: _ -> usage (); 0
  | _ -> usage (); 2

let () =
  let code =
    try main ()
    with
    | Stop (code, message) -> prerr_endline ("forthano: " ^ message); code
    | Sys_error message -> prerr_endline ("forthano: " ^ message); 1
    | Unix.Unix_error (error, call, path) ->
        Printf.eprintf "forthano: %s %S: %s\n" call path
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
