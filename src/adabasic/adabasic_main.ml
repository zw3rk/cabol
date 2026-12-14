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

let print_diags ds = List.iter (fun d -> prerr_endline (D.to_string d)) ds

let usage () =
  List.iter prerr_endline
    [ "Usage:";
      "  adabasic compile FILE.abas [-o OUT.uplc] [-O0|-O1|-O2|-O3] [--validator NAME]";
      "                   [--param NAME=VALUE ...] [--params SIDECAR.json] [--source-map]";
      "                   [--unchecked=CLASS[,CLASS...] | --checked=CLASS|all]";
      "  adabasic check FILE.abas [--validator NAME]";
      "                   [--unchecked=CLASS[,CLASS...] | --checked=CLASS|all]";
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
}

let parse_opts args =
  let o =
    { out = None; level = None; validator = None; params = []; sidecar = None;
      source_map = false; files = [] }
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
  | Ok src -> f src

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

let cmd_compile args =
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
      match o.files with
      | [ path ] ->
          with_source path (fun src ->
              match Adabasic.check ~filename:path src with
              | Error ds ->
                  print_diags ds;
                  1
              | Ok g -> (
                  let policy, cabol_checks =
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
                          let kvs =
                            match o.sidecar with
                            | None -> Ok o.params
                            | Some p ->
                                Result.map
                                  (fun side -> side @ o.params)
                                  (sidecar_values p)
                          in
                          match Result.bind kvs (param_values prog) with
                          | Error m ->
                              prerr_endline ("error: " ^ m);
                              1
                          | Ok values -> (
                              let params =
                                if values = [] then None else Some values
                              in
                              let cabol_checks =
                                Adabasic.cabol_checks_for_level o.level
                                  cabol_checks
                              in
                              match
                                Cabol_backend.Cardano_ir_lower.compile
                                  ?requested_optimization:o.level ?params
                                  ?cabol_checks
                                  (Cabol_backend.Backend_config.default ())
                                  prog
                              with
                              | Error ds ->
                                  print_diags ds;
                                  1
                              | Ok out -> (
                                  List.iter
                                    (fun d ->
                                      prerr_endline (D.to_string d))
                                    (List.filter
                                       (fun (d : D.t) ->
                                         d.D.severity = D.Warning)
                                       out.Cabol_backend.Compile.diagnostics);
                                  match
                                    out.Cabol_backend.Compile.artifacts
                                  with
                                  | None ->
                                      print_diags
                                        out.Cabol_backend.Compile.diagnostics;
                                      1
                                  | Some a ->
                                      let text =
                                        a.Cabol_backend.Backend_artifacts.uplc_text
                                      in
                                      (match o.out with
                                      | Some p ->
                                          write_file p text;
                                          if o.source_map then
                                            Option.iter
                                              (write_file (p ^ ".map"))
                                              (Option.map
                                                 (fun map_json ->
                                                   CP.annotate_json map_json
                                                     policy)
                                                 a.Cabol_backend.Backend_artifacts.source_map_v3)
                                      | None -> print_string text);
                                      0))))))
      | _ ->
          usage ();
          1))

let main () =
  match Array.to_list Sys.argv with
  | _ :: args
    when Cabol_midnight_frontend.Frontend_cli.selected
           ~claims_source:(fun ~filename ~source ->
             Midnight_map_check.claims_composition_source ~filename ~source
             || Midnight_map_check.claims_source ~filename ~source
             || Midnight_bounded_vector.claims_source ~filename ~source
             || Midnight_privacy_check.claims_source ~filename ~source
             || Midnight_syntax.claims_source ~filename ~source)
           args ->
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
  | _ :: cmd :: _ ->
      prerr_endline ("adabasic: unknown command " ^ cmd);
      usage ();
      1

let () = exit (main ())
