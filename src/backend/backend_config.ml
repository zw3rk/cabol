(** Configuration for [Compile.compile_from_cps]. *)

type target =
  | Cardano_uplc_v1
  | Cardano_uplc_v2
  | Cardano_uplc_v3

let string_of_target = function
  | Cardano_uplc_v1 -> "Plutus V1"
  | Cardano_uplc_v2 -> "Plutus V2"
  | Cardano_uplc_v3 -> "Plutus V3"

type script_param = {
  sp_name : string;
  sp_data : Cabol_uplc.Uplc_ast.data option;
}

type t = {
  target : target;
  optimization : Cabol_common.Optimization_level.t;
  pretty : bool;
  validate_semantics : bool;
  emit_source_map : bool;
  emit_blueprint : bool;
  emit_manifest : bool;
  language_id : string;
  language_version : string;
  compiler_version : string;
  deterministic_seed : string;
  residual_mode : Backend_artifacts.residual_mode option;
  script_params : script_param list;
}

let default () =
  {
    target = Cardano_uplc_v3;
    optimization = Cabol_common.Optimization_level.default;
    pretty = true;
    validate_semantics = false;
    emit_source_map = false;
    emit_blueprint = false;
    emit_manifest = false;
    language_id = "cabol";
    language_version = "0.0.0";
    compiler_version = "dev";
    deterministic_seed = "";
    residual_mode = None;
    script_params = [];
  }

(* Scoped explicit optimization request (the CLI [-O LEVEL] /
   [--no-optimize] of pascard, adabasic, karda and cardalog). Each language
   route builds its own [t] with a fixed level; the request is applied by
   [Compile.compile_from_cps] to every route alike, so no route can ignore
   it. [None] (the default) leaves every route exactly as it was. *)
let requested_key : Cabol_common.Optimization_level.t option Domain.DLS.key =
  Domain.DLS.new_key (fun () -> None)

let requested_optimization () = Domain.DLS.get requested_key

(* Set by [Compile.compile_from_cps] when it consumed an explicit request;
   read by the CLI to refuse silent ignoring on a route that never reaches
   the shared backend. *)
let applied_key : bool Domain.DLS.key = Domain.DLS.new_key (fun () -> false)

let note_request_applied () = Domain.DLS.set applied_key true
let request_was_applied () = Domain.DLS.get applied_key

let with_requested_optimization level f =
  match level with
  | None -> f ()
  | Some _ ->
      let previous = Domain.DLS.get requested_key in
      Domain.DLS.set requested_key level;
      Domain.DLS.set applied_key false;
      Fun.protect ~finally:(fun () -> Domain.DLS.set requested_key previous) f

(* CLI spelling shared by the four language compilers; same meaning and
   message as the CABOL flags ([src/cli_args.ml]): [-O LEVEL] with LEVEL in
   0..3, [--no-optimize] = [-O0], an explicit [-O] wins over [--no-optimize],
   the last [-O] wins. *)
let extract_optimization_flags args =
  let rec go level no_opt acc = function
    | [] ->
        let level =
          match (level, no_opt) with
          | Some l, _ -> Some l
          | None, true -> Some Cabol_common.Optimization_level.O0
          | None, false -> None
        in
        Ok (level, List.rev acc)
    | "-O" :: [] -> Error "option '-O' needs an argument"
    | "-O" :: value :: rest -> (
        match Cabol_common.Optimization_level.of_string value with
        | l -> go (Some l) no_opt acc rest
        | exception Failure message -> Error message)
    | "--no-optimize" :: rest -> go level true acc rest
    | arg :: rest -> go level no_opt (arg :: acc) rest
  in
  go None false [] args

(* The one wrapper each language's [compile] command uses: parse the flags,
   run the route inside the request scope, and say so on stderr when the
   route finished without ever reaching the shared backend (so the request
   cannot be ignored silently). *)
let run_with_optimization_flags ~tool ~error_exit args k =
  match extract_optimization_flags args with
  | Error message ->
      prerr_endline (Printf.sprintf "%s: %s" tool message);
      error_exit
  | Ok (level, rest) ->
      let code = with_requested_optimization level (fun () -> k rest) in
      (match level with
       | Some l when code = 0 && not (request_was_applied ()) ->
           prerr_endline
             (Printf.sprintf
                "%s: warning: -O %s was not applied: this route did not \
                 compile through the shared optimizing backend"
                tool (Cabol_common.Optimization_level.to_string l))
       | _ -> ());
      code
