(** Standalone [forthano] CLI: [compile|check|eval|run|cost].
    Executable-only deps ([unix]/[yojson]) live here so [cabol.forthano]
    stays browser-clean. [--params sidecar.json] applies a SUB-PARAM-1
    deployment sidecar through [Cabol_backend.Apply_params] (the
    [BE-PARAM-*] codes are preserved); declared names are the
    lower-cased [PARAM] names, e.g. [PARAM OWNER PKH] is ["owner"]. *)
module D = Cabol_backend.Diagnostic
module Lower = Cabol_forthano.Forthano.Lower
module Check = Cabol_forthano.Forthano.Check
module CE = Cabol_backend.Cli_eval

exception Stop of int * string

let stop code message = raise (Stop (code, message))

let read_file path =
  try In_channel.with_open_bin path In_channel.input_all
  with Sys_error msg -> stop 1 ("cannot read " ^ path ^ ": " ^ msg)

let print_diags ds = List.iter (fun d -> prerr_endline (D.to_string d)) ds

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
}

let parse_args args =
  let level = ref "-O1" in
  let output = ref None in
  let debug_labels = ref false in
  let pluc = ref false in
  let datum = ref None in
  let redeemer = ref None in
  let context = ref None in
  let params = ref None in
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
    | "-O" :: v :: rest -> level := "-O" ^ v; go rest
    | "-O" :: [] -> stop 2 "-O needs a level"
    | "--no-optimize" :: rest -> level := "-O0"; go rest
    | "-o" :: v :: rest -> output := Some v; go rest
    | "--output" :: v :: rest -> output := Some v; go rest
    | "--params" :: v :: rest -> params := Some v; go rest
    | "--datum" :: v :: rest -> datum := Some v; go rest
    | "--redeemer" :: v :: rest -> redeemer := Some v; go rest
    | "--context" :: v :: rest -> context := Some v; go rest
    | "--debug-labels" :: rest -> debug_labels := true; go rest
    | "--emit-uplc" :: rest -> go rest
    | "--emit-flat" :: rest -> go rest
    | "--pluc" :: rest -> pluc := true; go rest
    | "--json" :: rest -> go rest
    | "--source-map" :: rest -> go rest
    | t :: rest when String.length t > 2 && String.sub t 0 2 = "-O" ->
        level := t; go rest
    | t :: rest when String.length t > 3 && String.sub t 0 3 = "-o=" ->
        output := Some (String.sub t 3 (String.length t - 3)); go rest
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
    params = !params }

let sidecar_of opts =
  match opts.params with
  | None -> None
  | Some p -> Some (p, read_file p)

let compile_opts opts =
  let source = read_file opts.file in
  match
    Lower.compile_source ~optimization:opts.level
      ~debug_labels:opts.debug_labels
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

let usage () =
  prerr_endline
    "usage: forthano <compile|check|ir|eval|run|cost> <file> [--params sidecar.json] [-O0|-O1|-O2|-O3] [-o out] [--datum D] [--redeemer R] [--context C] [--pluc]";

  prerr_endline "       forthano --version"

let main () =
  match Array.to_list Sys.argv with
  | _ :: "compile" :: rest ->
      let opts = parse_args rest in
      let art = compile_opts opts in
      (match opts.output with
      | Some p ->
          (try Out_channel.with_open_bin p (fun oc -> output_string oc art.Cabol_backend.Backend_artifacts.uplc_text)
           with Sys_error msg -> stop 1 ("cannot write " ^ p ^ ": " ^ msg))
      | None -> print_string art.Cabol_backend.Backend_artifacts.uplc_text);
      0
  | _ :: "check" :: rest ->
      let opts = parse_args rest in
      let source = read_file opts.file in
      let (ds, _) = Check.check_source ~path:opts.file source in
      print_diags ds;
      if D.has_error ds then 1 else 0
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
  | _ :: ("version" | "--version" | "-v") :: _ ->
      print_endline "forthano 0.8.0 (language_id=forthano)";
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
  in
  exit code
