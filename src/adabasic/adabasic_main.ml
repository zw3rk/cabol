(** AdaBasic CLI.

    {[
      adabasic compile FILE.abas [-o OUT.uplc] [-O0|-O1|-O2|-O3] \
        [--validator NAME] [--param NAME=VALUE ...] [--params SIDECAR.json] \
        [--source-map]
      adabasic check FILE.abas [--validator NAME]
      adabasic version | help
    ]}

    [compile] runs the single lowering path (source → [Cardano_ir] →
    [Cardano_ir_lower.compile]) and writes the UPLC text (default [-O3]);
    [--source-map] also writes [OUT.map] (Source Map v3). Midnight
    sources (map, privacy, bounded-vector, scalar state) are claimed by the
    offline Midnight front-end and dispatched before any Cardano command.
    [--param]/[--params] apply deployment values to [PARAMETER]s
    (SUB-PARAM-1): bytes-like parameters take hex, integers decimal, and
    [LIST OF ByteString|Integer] parameters a comma-separated list (a JSON
    array in the sidecar). Structured configuration, [PARAMETER Xs AS LIST
    OF <record>] and [PARAMETER X AS Data], takes Plutus Data CBOR hex. *)

open Cabol_adabasic
module CP = Cabol_common.Check_policy
module D = Cabol_backend.Diagnostic
module IR = Cabol_backend.Cardano_ir
module U = Cabol_uplc.Uplc_ast
module Test_cli = Cabol_testing.Test_cli
module Test_spec = Cabol_testing.Test_spec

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

let usage () =
  List.iter prerr_endline
    [ "Usage:";
      "  adabasic compile FILE.abas [-o OUT.uplc] [-O0|-O1|-O2|-O3] [--validator NAME]";
      "                   [--param NAME=VALUE ...] [--params SIDECAR.json] [--source-map]";
      "                   [--unchecked=CLASS[,CLASS...] | --checked=CLASS|all]";
      "  adabasic check FILE.abas [--validator NAME]";
      "                   [--unchecked=CLASS[,CLASS...] | --checked=CLASS|all]";
      "  adabasic run FILE.abas [--datum DATA|@FILE] [--redeemer DATA|@FILE]";
      "                   [--context DATA|@FILE] [--pluc] [-O LEVEL] [flags]";
      "  adabasic eval FILE.abas [same flags as run]  (alias of run)";
      "  adabasic cost FILE.abas [flags]  (flat_bytes/ast_size/cpu/mem)";
      "  adabasic midnight [FLAGS] FILE.abas  (flags may precede or follow FILE)";
      "  adabasic blaster [FLAGS] FILE.abas -o OUT_DIR";
      "  adabasic test FILE.abas [--cases N] [--seed N] [--max-shrinks N]";
      "                   [--unchecked=CLASS[,CLASS...] | --checked=CLASS|all] [-O LEVEL] [--pluc]";
      "  adabasic version";
      "  --unchecked turns run-time check classes off (ledger-context,";
      "  fault-guards, purpose, payload-shape, purpose-tag,";
      "  scriptinfo-payload, txinfo-arity, txoutref-walk, field-kinds);";
      "  --checked turns them back on and beats --unchecked and the";
      "  source PRAGMA SUPPRESS directives. OPTION LENIENT (FAM-2";
      "  lengths) is independent of both." ]

let read_file path =
  try
    let ic = open_in_bin path in
    let n = in_channel_length ic in
    let s = really_input_string ic n in
    close_in ic;
    Ok s
  with Sys_error m -> Error m

let write_file path s =
  let oc = open_out_bin path in
  output_string oc s;
  close_out oc

type opts = {
  mutable out : string option;
  mutable level : Cabol_common.Optimization_level.t option;
  mutable validator : string option;
  mutable params : (string * string) list;
  mutable sidecar : string option;
  mutable source_map : bool;
  mutable files : string list;
  mutable datum : string option;
  mutable redeemer : string option;
  mutable context : string option;
  mutable pluc : bool;
  mutable compile_target : Cabol_backend.Backend_config.target option;
  mutable flat : bool;
}

let parse_opts args =
  let o =
    { out = None; level = None; validator = None; params = []; sidecar = None;
      source_map = false; files = []; datum = None; redeemer = None;
      context = None; pluc = false; compile_target = None; flat = false }
  in
  let rec go = function
    | [] -> Ok o
    | "-o" :: p :: r ->
        o.out <- Some p;
        go r
    | ("-O0" | "-O1" | "-O2" | "-O3") as f :: r ->
        o.level <- Some (Cabol_common.Optimization_level.of_string (String.sub f 2 1));
        go r
    | "-O" :: l :: r ->
        o.level <- Some (Cabol_common.Optimization_level.of_string l);
        go r
    | "--no-optimize" :: r ->
        o.level <- Some Cabol_common.Optimization_level.O0;
        go r
    | "--validator" :: n :: r ->
        o.validator <- Some n;
        go r
    | "--param" :: kv :: r -> (
        match String.index_opt kv '=' with
        | Some i ->
            o.params <-
              o.params
              @ [ (String.sub kv 0 i,
                   String.sub kv (i + 1) (String.length kv - i - 1)) ];
            go r
        | None -> Error ("--param expects NAME=VALUE, found " ^ kv))
    | "--params" :: p :: r ->
        o.sidecar <- Some p;
        go r
    | "--source-map" :: r ->
        o.source_map <- true;
        go r
    | "--pluc" :: r ->
        o.pluc <- true;
        go r
    | "--datum" :: v :: r ->
        o.datum <- Some v;
        go r
    | "--redeemer" :: v :: r ->
        o.redeemer <- Some v;
        go r
    | "--context" :: v :: r ->
        o.context <- Some v;
        go r
    | f :: r when String.starts_with ~prefix:"--datum=" f ->
        o.datum <- Some (String.sub f 8 (String.length f - 8));
        go r
    | f :: r when String.starts_with ~prefix:"--redeemer=" f ->
        o.redeemer <- Some (String.sub f 11 (String.length f - 11));
        go r
    | f :: r when String.starts_with ~prefix:"--context=" f ->
        o.context <- Some (String.sub f 10 (String.length f - 10));
        go r
    | "--" :: r ->
        List.iter (fun f -> o.files <- o.files @ [ f ]) r;
        Ok o
    | f :: _ when String.length f > 1 && f.[0] = '-' ->
        Error ("unknown option " ^ f)
    | f :: r ->
        o.files <- o.files @ [ f ];
        go r
  in
  go args

let hex_decode s =
  let n = String.length s in
  if n mod 2 <> 0 then None
  else
    try
      Some
        (Bytes.init (n / 2) (fun i ->
             Char.chr (int_of_string ("0x" ^ String.sub s (2 * i) 2))))
    with _ -> None

(** Deployment values keyed by parameter name, typed by the declaration. *)
let param_values (prog : IR.program) (kvs : (string * string) list) =
  let fail m = Error m in
  List.fold_left
    (fun acc (name, v) ->
      match acc with
      | Error _ -> acc
      | Ok l -> (
          match List.assoc_opt (Basic_ast.norm name) prog.IR.script_params with
          | None -> fail (Printf.sprintf "no PARAMETER named '%s'" name)
          | Some ty ->
              if IR.is_int_like ty then
                match Z.of_string v with
                | z -> Ok (l @ [ (Basic_ast.norm name, U.I z) ])
                | exception _ ->
                    fail (Printf.sprintf "%s: '%s' is not an integer" name v)
              else if IR.is_bytes_like ty then
                match hex_decode v with
                | Some b -> Ok (l @ [ (Basic_ast.norm name, U.B b) ])
                | None -> fail (Printf.sprintf "%s: '%s' is not hex" name v)
              else
                match ty with
                | IR.TList elem when IR.is_int_like elem || IR.is_bytes_like elem -> (
                    (* [PARAMETER Xs AS LIST OF ByteString|Integer]: a
                       comma-separated value (a JSON array in the sidecar);
                       the empty string is the empty list. *)
                    let items = if v = "" then [] else String.split_on_char ',' v in
                    let conv s =
                      if IR.is_int_like elem then
                        match Z.of_string s with
                        | z -> Some (U.I z)
                        | exception _ -> None
                      else Option.map (fun b -> U.B b) (hex_decode s)
                    in
                    let datas = List.map conv items in
                    if List.exists Option.is_none datas then
                      fail (Printf.sprintf "%s: '%s' is not a list of %s" name v
                              (if IR.is_int_like elem then "integers" else "hex byte strings"))
                    else
                      Ok (l @ [ (Basic_ast.norm name, U.DataList (List.filter_map Fun.id datas)) ]))
                | IR.TList _ | IR.TOpaqueData -> (
                    (* Structured deployment configuration: [PARAMETER Xs AS
                       LIST OF <record|Data>] or [PARAMETER X AS Data] takes
                       the value as Plutus Data CBOR hex (the shape of the
                       applied PData argument of the original). A list
                       parameter's value must be a Data list. *)
                    match Cabol_kernel.Plutus_data_cbor.decode_hex v with
                    | Error e ->
                        fail (Printf.sprintf "%s: not Plutus Data CBOR hex (%s)" name
                                (Cabol_kernel.Plutus_data_cbor.error_to_string e))
                    | Ok (U.DataList _ as d) -> Ok (l @ [ (Basic_ast.norm name, d) ])
                    | Ok d when IR.equal_ty ty IR.TOpaqueData -> Ok (l @ [ (Basic_ast.norm name, d) ])
                    | Ok _ ->
                        fail (Printf.sprintf "%s: a LIST parameter needs a Plutus Data list value" name))
                | _ ->
                    fail (Printf.sprintf "%s: only bytes, integer, LIST OF bytes/integer and Data-shaped (Plutus Data CBOR hex) parameters can be applied" name)))
    (Ok []) kvs

let sidecar_values path =
  match read_file path with
  | Error m -> Error m
  | Ok text -> (
      match Yojson.Safe.from_string text with
      | `Assoc kvs ->
          let kvs =
            match List.assoc_opt "params" kvs with
            | Some (`Assoc inner) -> inner
            | _ -> kvs
          in
          Ok
            (List.filter_map
               (fun (k, v) ->
                 match v with
                 | `String s -> Some (k, s)
                 | `Int i -> Some (k, string_of_int i)
                 | `List items ->
                     (* A list-valued parameter: a JSON array of hex strings
                        or integers, passed on as a comma-separated value. *)
                     Some
                       ( k,
                         String.concat ","
                           (List.filter_map
                              (function
                                | `String s -> Some s
                                | `Int i -> Some (string_of_int i)
                                | _ -> None)
                              items) )
                 | _ -> None)
               kvs)
      | _ -> Error (path ^ ": expected a JSON object of NAME: value")
      | exception _ -> Error (path ^ ": invalid JSON"))

let with_source path f =
  match read_file path with
  | Error m ->
      prerr_endline m;
      1
  | Ok src -> (
      match Test_cli.strip_source Test_spec.Adabasic src with
      | Error e ->
          prerr_endline ("adabasic: " ^ e);
          2
      | Ok stripped -> f stripped)

(** Resolve CLI + source check classes and report each class left
    off. Returns the merged policy and the backend policy ([Some]
    only when a flag was named or a class is off). *)
let resolve_check_policy check_cli g =
  let policy, cabol_checks =
    Adabasic.resolve_check_policy ~cli:check_cli
      ~source:(Adabasic.checks_of_genv g)
  in
  if
    CP.cli_requested check_cli
    || policy.CP.suppressed <> []
  then CP.report policy;
  (policy, cabol_checks)

let cmd_check args =
  match
    CP.consume ~tool:"adabasic check" ~value_options:[ "--validator" ] args
  with
  | Error status -> status
  | Ok (check_cli, args) -> (
  match parse_opts args with
  | Error m ->
      prerr_endline m;
      1
  | Ok o -> (
      match o.files with
      | [ path ] ->
          with_source path (fun src ->
              match Adabasic.check ~filename:path src with
              | Error ds ->
                  print_diags ds;
                  1
              | Ok g -> (
                  let _policy, _cabol_checks =
                    resolve_check_policy check_cli g
                  in
                  match Adabasic.select g ?validator:o.validator () with
                  | Error ds ->
                      print_diags ds;
                      1
                  | Ok v -> (
                      match Basic_lower.lower_validator g v with
                      | Error ds ->
                          print_diags ds;
                          1
                      | Ok prog -> (
                          match IR.validate prog with
                          | Error ds ->
                              print_diags ds;
                              1
                          | Ok () ->
                              Option.iter
                                (fun d -> prerr_endline (D.to_string d))
                                (IR.unconditional_accept_warning prog);
                              Printf.printf "%s: ok (%s)\n" path
                                prog.IR.prog_name;
                              0))))
      | _ ->
          usage ();
          1))

(** Compile [path]/[src] through the single lowering path to backend
    artifacts (shared by [compile], [run]/[eval], and [cost]). *)
let compile_to_artifacts_cardano check_cli o path src :
    (Cabol_backend.Backend_artifacts.t * CP.t, int) result =
  match Adabasic.check ~filename:path src with
  | Error ds ->
      print_diags ds;
      Error 1
  | Ok g -> (
      let policy, cabol_checks = resolve_check_policy check_cli g in
      match Adabasic.select g ?validator:o.validator () with
      | Error ds ->
          print_diags ds;
          Error 1
      | Ok v -> (
          match Basic_lower.lower_validator g v with
          | Error ds ->
              print_diags ds;
              Error 1
          | Ok prog -> (
              let kvs =
                match o.sidecar with
                | None -> Ok o.params
                | Some p ->
                    Result.map (fun side -> side @ o.params) (sidecar_values p)
              in
              match Result.bind kvs (param_values prog) with
              | Error m ->
                  prerr_endline ("error: " ^ m);
                  Error 1
              | Ok values -> (
                  let params = if values = [] then None else Some values in
                  let cabol_checks =
                    Adabasic.cabol_checks_for_level o.level cabol_checks
                  in
                  match
                    Cabol_backend.Cardano_ir_lower.compile
                      ?requested_optimization:o.level ?params ?cabol_checks
                      (Option.value (config_of_target o.compile_target)
                         ~default:(Cabol_backend.Backend_config.default ()))
                      prog
                  with
                  | Error ds ->
                      print_diags ds;
                      Error 1
                  | Ok out -> (
                      List.iter
                        (fun d -> prerr_endline (D.to_string d))
                        (List.filter
                           (fun (d : D.t) -> d.D.severity = D.Warning)
                           out.Cabol_backend.Compile.diagnostics);
                      match out.Cabol_backend.Compile.artifacts with
                      | None ->
                          print_diags out.Cabol_backend.Compile.diagnostics;
                          Error 1
                      | Some a -> Ok (a, policy))))))

let compile_to_artifacts check_cli o path src :
    (Cabol_backend.Backend_artifacts.t * CP.t, int) result =
  match
    Adabasic.ffi_outcome ?config:(config_of_target o.compile_target)
      ~filename:path src
  with
  | Some (Error ds) ->
      print_diags ds;
      Error 1
  | Some (Ok out) -> (
      List.iter
        (fun d -> prerr_endline (D.to_string d))
        out.Cabol_backend.Compile.diagnostics;
      match out.Cabol_backend.Compile.artifacts with
      | None -> Error 1
      | Some a ->
          Ok (a, CP.merge ~cli:check_cli ~source:[]))
  | None -> compile_to_artifacts_cardano check_cli o path src

let cmd_compile args =
  match
    Cabol_backend.Backend_config.extract_target_flags
      ~value_options:["-o"; "--validator"; "--param"; "--params"; "--datum"; "--redeemer"; "--context"]
      args
  with
  | Error (code, message) ->
      prerr_endline (Printf.sprintf "adabasic compile: %s" message);
      code
  | Ok (compile_target, flat, args) ->
  match
    CP.consume_compile ~tool:"adabasic compile"
      ~legacy_values:[ "-o"; "--validator"; "--param"; "--params" ]
      args
  with
  | Error status -> status
  | Ok (check_cli, args) -> (
  match parse_opts args with
  | Error m ->
      prerr_endline m;
      1
  | Ok o -> (
      o.compile_target <- compile_target;
      o.flat <- flat;
      match o.files with
      | [ path ] ->
          with_source path (fun src ->
              match compile_to_artifacts check_cli o path src with
              | Error status -> status
              | Ok (a, policy) ->
                  let text_opt =
                    if flat then
                      Cabol_backend.Cli_eval.flat_bytes_gated
                        ~target:(Option.value compile_target
                                   ~default:Cabol_backend.Backend_config.Cardano_uplc_v3) a
                    else None
                  in
                  let text =
                    if flat then
                      Option.value (Option.map Bytes.to_string text_opt) ~default:""
                    else a.Cabol_backend.Backend_artifacts.uplc_text
                  in
                  if flat && text_opt = None then begin
                    prerr_endline
                      "adabasic compile: [FFI-E4001] flat encoding refused \
                       (uplcrane builtin on Cardano target, or unencodable term)";
                    1
                  end else begin
                  (match o.out with
                  | Some p ->
                      write_file p text;
                      if o.source_map then
                        Option.iter
                          (write_file (p ^ ".map"))
                          (Option.map
                             (fun map_json -> CP.annotate_json map_json policy)
                             a.Cabol_backend.Backend_artifacts.source_map_v3)
                  | None -> print_string text);
                  0 end)
      | _ ->
          usage ();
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

let cmd_run ~label args =
  match
    CP.consume ~tool:("adabasic " ^ label)
      ~value_options:
        [ "--validator"; "--param"; "--params"; "--datum"; "--redeemer";
          "--context" ]
      args
  with
  | Error status -> status
  | Ok (check_cli, args) -> (
  match parse_opts args with
  | Error m ->
      prerr_endline m;
      1
  | Ok o -> (
      match o.files with
      | [ path ] ->
          with_source path (fun src ->
              match compile_to_artifacts check_cli o path src with
              | Error status -> status
              | Ok (arts, _policy) ->
                  let inputs = eval_inputs_of o in
                  if o.pluc && has_inputs inputs then
                    match Cabol_backend.Cli_eval.pluc_evaluate arts inputs with
                    | Error msg ->
                        prerr_endline msg;
                        1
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
                    else 1)
      | _ ->
          usage ();
          1))

let cmd_cost args =
  match
    CP.consume ~tool:"adabasic cost"
      ~value_options:
        [ "--validator"; "--param"; "--params"; "--datum"; "--redeemer";
          "--context" ]
      args
  with
  | Error status -> status
  | Ok (check_cli, args) -> (
  match parse_opts args with
  | Error m ->
      prerr_endline m;
      1
  | Ok o -> (
      match o.files with
      | [ path ] ->
          with_source path (fun src ->
              match compile_to_artifacts check_cli o path src with
              | Error status -> status
              | Ok (arts, _policy) ->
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
                  0)
      | _ ->
          usage ();
          1))

let diag_text ds = String.concat "\n" (List.map D.to_string ds)

let uplc_text_of ~what (out : Cabol_backend.Compile.compile_outcome) =
  if D.has_error out.diagnostics then Error (diag_text out.diagnostics)
  else
    match out.artifacts with
    | Some art -> Ok art.Cabol_backend.Backend_artifacts.uplc_text
    | None ->
        Error (what ^ ": compile produced no UPLC\n" ^ diag_text out.diagnostics)

(** Same -O / --unchecked resolution as [adabasic compile]. *)
let blaster_compile opt cli _dirs filename source =
  match Adabasic.check ~filename source with
  | Error ds -> Error (diag_text ds)
  | Ok g ->
      let policy, cabol_checks =
        Adabasic.resolve_check_policy ~cli
          ~source:(Adabasic.checks_of_genv g)
      in
      if CP.cli_requested cli || policy.CP.suppressed <> [] then
        CP.report policy;
      match
        Adabasic.compile ?requested_optimization:opt ?cabol_checks ~filename
          source
      with
      | Error ds -> Error (diag_text ds)
      | Ok out -> uplc_text_of ~what:"adabasic blaster" out
let cmd_test args =
  match Test_cli.parse_args ~tool:"adabasic" args with
  | Error status -> status
  | Ok opts ->
      Test_cli.run_with_compile ~tool:"adabasic" Test_spec.Adabasic opts
        ~compile:(fun level check_cli stripped ->
          let o =
            { out = None; level; validator = None; params = []; sidecar = None;
              source_map = false; files = [ opts.file ]; datum = None;
              redeemer = None; context = None; pluc = false;
              compile_target = None; flat = false }
          in
          match compile_to_artifacts check_cli o opts.file stripped with
          | Ok (arts, _policy) -> Some arts
          | Error _ -> None)

let run_midnight_frontend args =
      Cabol_midnight_frontend.Frontend_cli.run
        ~bounded_source:
          { claims_source = Midnight_bounded_vector.claims_source;
            check_source = Midnight_bounded_vector.check_source }
        ~composition_source:
          { claims_source = Midnight_map_check.claims_composition_source;
            check_source = Midnight_map_check.check_composition_source }
        ~map_source:
          { claims_source = Midnight_map_check.claims_source;
            check_source = Midnight_map_check.check_source }
        ~privacy_source:
          { claims_source = Midnight_privacy_check.claims_source;
            check_source = Midnight_privacy_check.check_source }
        ~check_source:Midnight_check.check_source args

let main () =
  match Array.to_list Sys.argv with
  | _ :: "blaster" :: rest -> (
      match
        Cabol_blaster.Blaster_family.parse_blaster_argv ~language:Adabasic rest
      with
      | Error status -> status
      | Ok args ->
          Cabol_blaster.Blaster_family.run_family_blaster ~language:Adabasic
            args blaster_compile)
  | _ :: ("midnight" :: _ as args) -> run_midnight_frontend args
  | _ :: args
    when Cabol_midnight_frontend.Frontend_cli.selected
           ~claims_source:(fun ~filename ~source ->
             Midnight_map_check.claims_composition_source ~filename ~source
             || Midnight_map_check.claims_source ~filename ~source
             || Midnight_bounded_vector.claims_source ~filename ~source
             || Midnight_privacy_check.claims_source ~filename ~source
             || Midnight_syntax.claims_source ~filename ~source)
           args ->
      run_midnight_frontend args
  | [] | [ _ ] ->
      usage ();
      1
  | _ :: ("help" | "-h" | "--help") :: _ ->
      usage ();
      0
  | _ :: ("version" | "--version" | "-v") :: _ ->
      Printf.printf "adabasic %s (language_id=%s)\n" Adabasic.language_version
        Adabasic.language_id;
      0
  | _ :: "compile" :: rest -> cmd_compile rest
  | _ :: "check" :: rest -> cmd_check rest
  | _ :: ("run" | "eval" as label) :: rest -> cmd_run ~label rest
  | _ :: "cost" :: rest -> cmd_cost rest
  | _ :: "test" :: rest -> cmd_test rest
  | _ :: cmd :: _ ->
      prerr_endline ("adabasic: unknown command " ^ cmd);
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
