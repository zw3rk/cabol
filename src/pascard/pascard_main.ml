(** PasCard CLI — line-oriented surface → UPLC.

    {[
      pascard compile FILE.pascard [-o OUT.uplc]
        [--source-map] [--cost-report] [--blueprint]
      pascard check FILE.pascard
      pascard parse FILE.pascard
      pascard version
    ]} *)

open Cabol_pascard
open Cabol_backend

let version_string =
  Printf.sprintf "pascard %s (language_id=%s)" Pascard.language_version
    Pascard.language_id

let usage () =
  prerr_endline
    "Usage:\n\
    \  pascard compile FILE.pascard [-o OUT.uplc] [--language-version 1|2] [--source-map] \
     [--cost-report] [--blueprint]\n\
    \  pascard check FILE.pascard\n\
    \  pascard parse FILE.pascard\n\
    \  pascard version\n\
    \  pascard help"

let body_kind (s : Pascard.Ast.stmt) : string =
  match s with
  | Pascard.Ast.Accept -> "accept"
  | Pascard.Ast.Reject _ -> "reject"
  | Pascard.Ast.If _ -> "if"
  | Pascard.Ast.Seq _ -> "seq"
  | Pascard.Ast.Let _ -> "let"
  | Pascard.Ast.Require _ -> "require"
  | Pascard.Ast.Require_cardano _ -> "require-cardano"
  | Pascard.Ast.RequireLovelaceLeq _ -> "require-lovelace-leq"
  | Pascard.Ast.RequireValueLeq _ -> "require-value-leq"
  | Pascard.Ast.Call_stmt _ -> "call"
  | Pascard.Ast.Case _ -> "case"
  | Pascard.Ast.Narrow _ -> "narrow"

let purpose_kind (p : Cabol_kernel.Script_context.purpose option) : string =
  match p with
  | None -> "None (default Spending at compile)"
  | Some purp ->
      "Some " ^ Cabol_kernel.Script_context.purpose_to_string purp

let redeemer_kind (r : Pascard.Ast.redeemer_tag option) : string =
  match r with
  | None -> "None"
  | Some Pascard.Ast.Unit -> "Some unit"
  | Some (Pascard.Ast.Int n) -> Printf.sprintf "Some %d" n
  | Some (Pascard.Ast.Bool true) -> "Some true"
  | Some (Pascard.Ast.Bool false) -> "Some false"
  | Some Pascard.Ast.Opaque -> "Some opaque"

let print_diagnostics (diags : Diagnostic.t list) =
  List.iter (fun d -> prerr_endline (Diagnostic.to_string d)) diags

let write_text ~path text =
  Out_channel.with_open_text path (fun oc ->
      output_string oc text;
      if text = "" || text.[String.length text - 1] <> '\n' then
        output_char oc '\n')

let write_uplc ~path_opt text =
  match path_opt with
  | None ->
      print_string text;
      if text = "" || text.[String.length text - 1] <> '\n' then
        print_newline ()
  | Some path -> write_text ~path text

(** Default .uplc path next to the input source (for file emit / maps). *)
let default_uplc_path (src : string) : string =
  let base =
    if Filename.check_suffix src ".pascard" then
      Filename.chop_suffix src ".pascard"
    else src
  in
  base ^ ".uplc"

let cmd_version () =
  print_endline version_string;
  0

let cmd_parse path =
  match Pascard.Parse.of_file path with
  | Error msg ->
      prerr_endline msg;
      1
  | Ok prog ->
      Printf.printf "name: %s\n" prog.name;
      Printf.printf "params: [%s]\n"
        (String.concat ", " prog.params);
      Printf.printf "purpose: %s\n" (purpose_kind prog.purpose);
      Printf.printf "redeemer: %s\n" (redeemer_kind prog.redeemer);
      Printf.printf "body: %s\n" (body_kind prog.body);
      0

(** Compile [path]; write UPLC (stdout or [-o]); optional [.map] sidecar.
    When [~cost_report], emit one [cost_report_json] line on stdout after
    UPLC (PASC-5). When [~blueprint], emit [blueprint_stub_json] (or a
    one-line error marker when [None]). *)
let cmd_compile path out_opt ~source_map ~cost_report ~blueprint ~surface_version =
  let output_file =
    match out_opt with
    | Some output -> Some output
    | None -> Some (default_uplc_path path)
  in
  let out = Pascard.compile_file ~surface_version ?output_file path in
  let emit_stubs () =
    if cost_report then print_endline (Pascard.cost_report_json out);
    if blueprint then
      match Pascard.blueprint_stub_json ~title:(Filename.basename path) out with
      | Some bp -> print_endline bp
      | None ->
          print_endline
            {|{"ok":false,"pascardStub":true,"error":"no artifacts"}|}
  in
  if Diagnostic.has_error out.diagnostics then (
    print_diagnostics out.diagnostics;
    emit_stubs ();
    1)
  else
    match out.artifacts with
    | None ->
        prerr_endline
          "pascard: compile produced no artifacts without Error \
           diagnostics (internal)";
        print_diagnostics out.diagnostics;
        emit_stubs ();
        1
    | Some arts ->
        let uplc_path =
          match out_opt with
          | Some p -> Some p
          | None when source_map -> Some (default_uplc_path path)
          | None -> None
        in
        write_uplc ~path_opt:uplc_path arts.uplc_text;
        let map_status =
          if not source_map then Ok ()
          else
            match (uplc_path, arts.source_map_v3) with
            | None, _ ->
                Error
                  "pascard compile: --source-map requires a file output \
                   (-o or default .uplc path)"
            | Some uplc, Some map_json ->
                let map_file = uplc ^ ".map" in
                write_text ~path:map_file map_json;
                Ok ()
            | Some _, None ->
                Error
                  "pascard compile: --source-map requested but backend \
                   returned no source_map_v3"
        in
        (match map_status with
        | Error msg ->
            prerr_endline msg;
            1
        | Ok () ->
            Printf.printf "stamp=%s ok\n"
              (Cabol_backend.Backend_artifacts.cli_stamp_of_option
                 arts.residual_mode);
            emit_stubs ();
            print_diagnostics out.diagnostics;
            0)

(** Parse + compile; print ok/fail diagnostics only (no UPLC emit). *)
let cmd_check path =
  let out = Pascard.compile_file path in
  if Diagnostic.has_error out.diagnostics then (
    prerr_endline (Printf.sprintf "fail: %s" path);
    print_diagnostics out.diagnostics;
    1)
  else
    match out.artifacts with
    | None ->
        prerr_endline (Printf.sprintf "fail: %s" path);
        prerr_endline
          "pascard check: no artifacts without Error diagnostics (internal)";
        print_diagnostics out.diagnostics;
        1
    | Some _ ->
        print_endline (Printf.sprintf "ok: %s" path);
        print_diagnostics out.diagnostics;
        0

(** Parse [compile FILE [-o OUT] [--source-map] [--cost-report] [--blueprint]]. *)
let parse_compile_args (args : string list) :
    (string * string option * bool * bool * bool * Pascard.surface_version, string) result =
  let rec loop path out source_map cost_report blueprint version_seen surface_version = function
    | [] -> (
        match path with
        | None -> Error "pascard compile: missing FILE.pascard"
        | Some p -> Ok (p, out, source_map, cost_report, blueprint, surface_version))
    | "-o" :: out_path :: rest ->
        if out <> None then Error "pascard compile: duplicate -o"
        else loop path (Some out_path) source_map cost_report blueprint version_seen surface_version rest
    | "-o" :: [] -> Error "pascard compile: -o requires an argument"
    | "--source-map" :: rest ->
        if source_map then Error "pascard compile: duplicate --source-map"
        else loop path out true cost_report blueprint version_seen surface_version rest
    | "--cost-report" :: rest ->
        if cost_report then Error "pascard compile: duplicate --cost-report"
        else loop path out source_map true blueprint version_seen surface_version rest
    | "--blueprint" :: rest ->
        if blueprint then Error "pascard compile: duplicate --blueprint"
        else loop path out source_map cost_report true version_seen surface_version rest
    | "--language-version" :: [] ->
        Error "pascard compile: --language-version requires 1 or 2"
    | "--language-version" :: value :: rest ->
        let selected =
          match value with
          | "1" -> Ok Pascard.V1
          | "2" -> Ok Pascard.V2
          | _ -> Error (Printf.sprintf "pascard compile: unknown language version %S" value)
        in
        (match selected with
         | Error message -> Error message
         | Ok version ->
             if version_seen then
               Error "pascard compile: duplicate --language-version"
             else loop path out source_map cost_report blueprint true version rest)
    | flag :: _ when String.length flag > 0 && flag.[0] = '-' ->
        Error (Printf.sprintf "pascard compile: unknown flag %S" flag)
    | file :: rest ->
        if path <> None then
          Error "pascard compile: unexpected extra argument"
        else loop (Some file) out source_map cost_report blueprint version_seen surface_version rest
  in
  loop None None false false false false Pascard.V1 args

let main () =
  match Array.to_list Sys.argv with
  | [] | [ _ ] ->
      usage ();
      1
  | _ :: "help" :: _ | _ :: "-h" :: _ | _ :: "--help" :: _ ->
      usage ();
      0
  | _ :: "version" :: _ | _ :: "--version" :: _ | _ :: "-v" :: _ ->
      cmd_version ()
  | _ :: "parse" :: path :: [] -> cmd_parse path
  | _ :: "parse" :: _ ->
      prerr_endline "Usage: pascard parse FILE.pascard";
      1
  | _ :: "check" :: path :: [] -> cmd_check path
  | _ :: "check" :: _ ->
      prerr_endline "Usage: pascard check FILE.pascard";
      1
  | _ :: "compile" :: rest -> (
      match parse_compile_args rest with
      | Error msg ->
          prerr_endline msg;
          1
      | Ok (path, out_opt, source_map, cost_report, blueprint, surface_version) ->
          cmd_compile path out_opt ~source_map ~cost_report ~blueprint
            ~surface_version)
  | _ :: other :: _ ->
      prerr_endline
        (Printf.sprintf "pascard: unknown command %S" other);
      usage ();
      1

let () = exit (main ())
