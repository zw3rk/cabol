(** Karda CLI — line-oriented TABLE/ROW/THRESHOLD surface → residual UPLC.

    The Karda frontend lowers a finite table to a residual UPLC program whose
    accept/reject OUTCOME is decided on-chain by a bounded list-walk fold
    (never a host constant). This CLI drives the surface entry points exposed
    by [Cabol_karda.Surface]:

    {[
      karda version                        # language_version + language_id
      karda compile FILE [-o OUT.uplc]     # legacy residual or exact canonical FC03
      karda eval FILE                      # legacy/dummy-unit CEK outcome
      karda cost FILE                      # legacy/dummy-unit pluc costs
      karda help
    ]}

    [compile] runs [Surface.compile_auto]: it supports legacy residual
    sources plus the exact canonical FC03 public route, and writes the UPLC
    residual (stdout or [-o]). [eval] and [cost] retain their existing
    dummy-[Unit] invocation semantics; they are not live canonical FC03
    context evaluator/cost commands because canonical FC03 needs teaching
    [ScriptContext Data]. For legacy sources, [eval] additionally runs the
    in-tree [Eval_reference] evaluator and prints the W5-009 table summary;
    [cost] shells out to [pluc --costs-stdout] (skipped with exit 0 + a note
    when pluc is not on PATH). *)

open Cabol_karda
open Cabol_backend

(** Version line quoted verbatim by [karda version]. The [language_version] is
    the same string embedded by every compiled residual (see
    [Smoke.language_version]). *)
let version_string =
  Printf.sprintf "karda %s (language_id=%s)" Smoke.language_version
    Smoke.language_id

let usage () =
  prerr_endline
    "Usage:\n\
    \  karda version\n\
    \  karda compile FILE [-o OUT.uplc]\n\
    \  karda eval FILE\n\
    \  karda cost FILE\n\
    \  karda plan FILE --flagship fc01 ...\n\
    \  karda audit-normalize FILE --flagship fc01 ...\n\
    \  karda help"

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

(** Parse + compile a source file to a [compile_outcome]. A parse error prints
    the located message and returns [None]. *)
let parse_and_compile ~(path : string) (src : string) : Compile.compile_outcome option =
  (* Canonical Syntax dispatch is owned by [Surface.compile_auto]; legacy
     vector/TABLE/SCHEMA input retains its existing residual behavior. *)
  try Some (Surface.compile_auto ~path src) with
  | Invalid_argument msg ->
      prerr_endline msg;
      None

(** [karda compile FILE] — parse → residual compile → write UPLC (stdout or
    [-o]). The residual's accept/reject outcome is decided on-chain by the
    fold; the host only reads row lovelace amounts. A parse error prints a
    located message and exits non-zero. *)
let cmd_compile (path : string) (out_opt : string option) : int =
  let src = read_file path in
  match parse_and_compile ~path src with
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
            "karda: compile produced no artifacts without Error diagnostics \
             (internal)";
          print_diagnostics out.diagnostics;
          1
      | Some a ->
          let uplc_path =
            match out_opt with Some p -> Some p | None -> None
          in
          write_uplc ~path_opt:uplc_path a.uplc_text;
          Printf.printf "stamp=%s ok\n"
            (Cabol_backend.Backend_artifacts.cli_stamp_of_option
               a.residual_mode);
          print_diagnostics out.diagnostics;
          0

(** [karda eval FILE] — parse → residual compile → run the in-tree
    [Eval_reference] reference evaluator on the artifacts (applies a dummy
    [Unit] as ScriptContext stand-in). Legacy sources also print the W5-009
    table summary; canonical FC03 has no truthful live context evaluator here
    because it needs teaching [ScriptContext Data], so that legacy summary is
    unavailable. The resulting CEK outcome remains the existing dummy-unit
    behavior. *)
let cmd_eval (path : string) : int =
  let src = read_file path in
  match parse_and_compile ~path src with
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
            "karda eval: compile produced no artifacts without Error \
             diagnostics (internal)";
          1
      | Some a ->
          (* The W5-009 summary is available only for legacy [Surface.program]
             syntax. Canonical FC03 compiles successfully but is not a legacy
             surface program, so no table summary is available. *)
          (match Surface.parse src with
           | Ok p ->
               print_string
                 (Surface.eval_summary ~reject_message:("karda: "
                   ^ p.Surface.table_name ^ " below threshold") p)
           | Error _ -> ());
          let ev = Eval_reference.evaluate_validator a in
          print_endline (Eval_reference.string_of_outcome ev);
          if Eval_reference.is_unit_success ev then 0
          else if Eval_reference.is_unsupported ev then
            (* The residual walk builtins may exceed the in-tree reference's
               coverage (BE-009 fragment); report as a non-fatal limitation. *)
            0
          else 1

(** [karda cost FILE] — parse → residual compile → measure the ledger cost via
    [pluc --costs-stdout]. This retains the dummy [Unit] argument semantics;
    it is not a truthful live canonical FC03 cost command because canonical
    FC03 needs teaching [ScriptContext Data]. Skips with exit 0 + a note when
    [pluc] is not on PATH. The residual needs a dummy argument applied to
    execute the walk, so [--arg '(con unit ())'] is passed. *)
let cmd_cost (path : string) : int =
  let src = read_file path in
  match parse_and_compile ~path src with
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
            "karda cost: compile produced no artifacts without Error \
             diagnostics (internal)";
          1
      | Some a ->
          if not (Array_core.pluc_on_path ()) then begin
            prerr_endline "karda cost: pluc not on PATH; skipping cost report";
            0
          end
          else
            (match
               Array_core.pluc_cost_of_uplc ~apply:"(con unit ())" a.uplc_text
             with
             | Error msg -> prerr_endline msg; 1
             | Ok cost -> print_endline (Array_core.string_of_pluc_cost cost); 0)

(** Parse [compile FILE [-o OUT]]. Returns [Error msg] on any bad combination
    (missing FILE, unknown flag, duplicate option). *)
let parse_compile_args (args : string list) :
    (string * string option, string) result =
  let rec loop path out = function
    | [] -> (match path with
      | None -> Error "karda compile: missing FILE"
      | Some p -> Ok (p, out))
    | "-o" :: out_path :: rest ->
        if out <> None then Error "karda compile: duplicate -o"
        else loop path (Some out_path) rest
    | "-o" :: [] -> Error "karda compile: -o requires an argument"
    | flag :: _ when String.length flag > 0 && flag.[0] = '-' ->
        Error (Printf.sprintf "karda compile: unknown flag %S" flag)
    | file :: rest ->
        if path <> None then Error "karda compile: unexpected extra argument"
        else loop (Some file) out rest
  in
  loop None None args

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
  | _ :: "compile" :: rest -> (match parse_compile_args rest with
    | Error msg -> prerr_endline msg; 1
    | Ok (path, out_opt) -> cmd_compile path out_opt)
  | _ :: "eval" :: path :: [] -> cmd_eval path
  | _ :: "eval" :: _ ->
      prerr_endline "Usage: karda eval FILE";
      1
  | _ :: "cost" :: path :: [] -> cmd_cost path
  | _ :: "cost" :: _ ->
      prerr_endline "Usage: karda cost FILE";
      1
  | _ :: "plan" :: rest -> Karda_tooling.run Karda_tooling.Plan rest
  | _ :: "audit-normalize" :: rest ->
      Karda_tooling.run Karda_tooling.Audit_normalize rest
  | _ :: other :: _ ->
      prerr_endline (Printf.sprintf "karda: unknown command %S" other);
      usage ();
      1

let () = exit (main ())
