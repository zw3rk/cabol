(** CardaLog CLI — relational policy surface → residual UPLC.

    The CardaLog frontend is host-side relational: a finite fact/rule base is
    resolved host-side and lowered to a residual UPLC program whose
    accept/reject OUTCOME is decided on-chain by a bounded list-walk fold
    (never a host constant). This CLI drives the two host-side entry points
    exposed by [Cardalog.Surface]:

    {[
      cardalog explain FILE        # host-side EXPLAIN tree + residual-path note
      cardalog compile FILE [-o OUT.uplc] [--source-map]
                                   # residual path (sum-threshold / naf / rule)
      cardalog version
    ]}

    [explain] is a planner/diagnostic surface (CLOG-6): it prints the
    [Surface.explain] decision tree and the one-line residual-path note
    naming the fold [compile] would take. It does NOT compile UPLC and does
    NOT decide the sum-threshold outcome — that is a residual on-chain
    concern. [compile] runs [Surface.compile] and writes the UPLC residual
    (stdout or [-o]), optionally with a [.map] sidecar. *)

open Cabol_cardalog
open Cabol_backend

(** Version line quoted verbatim by [cardalog version] and freeze docs. The
    [language_version] is the same string embedded by every compiled
    residual (see [Relcore.cardalog_config]). *)
let version_string =
  Printf.sprintf "cardalog %s (language_id=%s)" Smoke.language_version
    Smoke.language_id

let usage () =
  prerr_endline
    "Usage:\n\
    \  cardalog explain FILE\n\
    \  cardalog compile FILE [--flagship fc01|fc03|fc05 | --native bounded-auth] [-o OUT.uplc] [--source-map]\n\
    \  cardalog plan FILE --flagship fc01|fc03|fc05\n\
    \  cardalog version\n\
    \  cardalog help"

let print_diagnostics (diags : Diagnostic.t list) =
  List.iter (fun d -> prerr_endline (Diagnostic.to_string d)) diags

let read_file (path : string) : string =
  let ic = open_in path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () ->
      let len = in_channel_length ic in
      let buf = Bytes.create len in
      really_input ic buf 0 len;
      Bytes.sub_string buf 0 len)

(** Default [.uplc] path next to the input source (mirrors the pascard CLI). *)
let default_uplc_path (src : string) : string =
  let base =
    if Filename.check_suffix src ".clog" then Filename.chop_suffix src ".clog"
    else if Filename.check_suffix src ".cardalog" then
      Filename.chop_suffix src ".cardalog"
    else src
  in
  base ^ ".uplc"

let write_text ~path text =
  let oc = open_out path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr oc)
    (fun () ->
      output_string oc text;
      if text = "" || text.[String.length text - 1] <> '\n' then
        output_char oc '\n')

let write_uplc ~path_opt text =
  match path_opt with
  | None ->
      print_string text;
      if text = "" || text.[String.length text - 1] <> '\n' then print_newline ()
  | Some path -> write_text ~path text

let cmd_version () =
  print_endline version_string;
  0

(** [cardalog explain FILE] — print the host-side EXPLAIN decision tree
    ([Surface.explain]) for the goal relation named by the program's
    [EXPLAIN] directive, plus the one-line residual-path note. The tree is
    HOST-only: it does not compile UPLC and does not decide the on-chain
    sum-threshold outcome. A parse/explain error prints a located message
    and exits non-zero (consistent with [Surface.explain] raising
    [Invalid_argument] on a malformed program). *)
let cmd_explain (path : string) : int =
  let src = read_file path in
  try
    let tree = Surface.explain src in
    print_endline tree;
    0
  with Invalid_argument msg ->
    prerr_endline (Printf.sprintf "cardalog explain: %s" msg);
    1

(** [cardalog compile FILE] — run [Surface.compile] and write the residual
    UPLC (stdout or [-o]); optional [.map] sidecar via [--source-map]. The
    residual's accept/reject outcome is decided on-chain by the fold; the
    host only projects the columns. A parse/resolve error raises
    [Invalid_argument] ([Surface.compile] convention) → non-zero exit. *)
let cmd_compile_legacy (path : string) (out_opt : string option)
    ~(source_map : bool) : int =
  let src = read_file path in
  let outcome =
    try Some (Surface.compile src)
    with Invalid_argument msg ->
      prerr_endline (Printf.sprintf "cardalog compile: %s" msg);
      None
  in
  (* [Surface.compile] raised on a parse/resolve error when [outcome = None];
     otherwise the compile ran — inspect artifacts + diagnostics. *)
  match outcome with
  | None -> 1
  | Some out ->
    if Diagnostic.has_error out.diagnostics then begin
      print_diagnostics out.diagnostics;
      1
    end
    else
      match out.artifacts with
      | None ->
          prerr_endline
            "cardalog: compile produced no artifacts without Error \
             diagnostics (internal)";
          print_diagnostics out.diagnostics;
          1
      | Some a ->
          let uplc_path =
            match out_opt with
            | Some p -> Some p
            | None when source_map -> Some (default_uplc_path path)
            | None -> None
          in
          write_uplc ~path_opt:uplc_path a.uplc_text;
          Printf.printf "stamp=%s ok\n"
            (Cabol_backend.Backend_artifacts.cli_stamp_of_option
               a.residual_mode);
          let map_status =
            if not source_map then Ok ()
            else
              match (uplc_path, a.source_map_v3) with
              | None, _ ->
                  Error
                    "cardalog compile: --source-map requires a file output (-o \
                     or default .uplc path)"
              | Some uplc, Some map_json ->
                  let map_file = uplc ^ ".map" in
                  write_text ~path:map_file map_json;
                  Ok ()
              | Some _, None ->
                  Error
                    "cardalog compile: --source-map requested but backend \
                     returned no source_map_v3"
          in
          (match map_status with
           | Error msg ->
             prerr_endline msg;
             1
           | Ok () ->
             print_diagnostics out.diagnostics;
             0)

let cmd_compile_flagship (path : string) (out_opt : string option)
    ~(source_map : bool) (flagship : Cardalog_tooling.flagship) : int =
  match Cardalog_tooling.compile_flagship ~input_file:path flagship with
  | Error message ->
      prerr_endline (Printf.sprintf "cardalog compile: %s" message);
      1
  | Ok artifact ->
      let uplc_path =
        match out_opt with
        | Some p -> Some p
        | None when source_map -> Some (default_uplc_path path)
        | None -> None
      in
      write_uplc ~path_opt:uplc_path artifact.uplc_text;
      Printf.printf "stamp=%s ok\n"
        (Cabol_backend.Backend_artifacts.cli_stamp_of_option
           artifact.residual_mode);
      if source_map then
        match uplc_path with
        | None ->
            prerr_endline
              "cardalog compile: --source-map requires a file output (-o or default .uplc path)";
            1
        | Some uplc ->
            write_text ~path:(uplc ^ ".map") artifact.source_map;
            0
      else 0

let cmd_compile_native (path : string) (out_opt : string option)
    ~(source_map : bool) : int =
  match Cardalog_tooling.compile_bounded_auth ~input_file:path with
  | Error message ->
      prerr_endline (Printf.sprintf "cardalog compile: %s" message);
      1
  | Ok artifact ->
      let uplc_path =
        match out_opt with
        | Some p -> Some p
        | None when source_map -> Some (default_uplc_path path)
        | None -> None
      in
      write_uplc ~path_opt:uplc_path artifact.uplc_text;
      Printf.printf "stamp=%s ok\n"
        (Cabol_backend.Backend_artifacts.cli_stamp_of_option artifact.residual_mode);
      if source_map then
        match uplc_path with
        | None ->
            prerr_endline
              "cardalog compile: --source-map requires a file output (-o or default .uplc path)";
            1
        | Some uplc ->
            write_text ~path:(uplc ^ ".map") artifact.source_map;
            0
      else 0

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
  | _ :: "explain" :: path :: [] -> cmd_explain path
  | _ :: "explain" :: _ ->
      prerr_endline "Usage: cardalog explain FILE";
      1
  | _ :: "compile" :: rest -> (
      match Cardalog_tooling.parse_compile_args rest with
      | Error msg ->
          prerr_endline (Printf.sprintf "cardalog compile: %s" msg);
          1
      | Ok { input_file = path; output_file = out_opt; source_map; flagship = None; native = None } ->
          cmd_compile_legacy path out_opt ~source_map
      | Ok { input_file = path; output_file = out_opt; source_map; flagship = Some flagship; native = None } ->
          cmd_compile_flagship path out_opt ~source_map flagship
      | Ok { input_file = path; output_file = out_opt; source_map;
            flagship = None; native = Some Cardalog_tooling.Bounded_auth } ->
          cmd_compile_native path out_opt ~source_map
      | Ok { flagship = Some _; native = Some _; _ } ->
          prerr_endline "cardalog compile: cannot combine --flagship with --native";
          1)
  | _ :: "plan" :: rest -> Cabol_cardalog.Cardalog_tooling.run_plan rest
  | _ :: other :: _ ->
      prerr_endline (Printf.sprintf "cardalog: unknown command %S" other);
      usage ();
      1

let () = exit (main ())
