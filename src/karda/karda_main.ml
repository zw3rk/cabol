(** Karda CLI — line-oriented TABLE/ROW/THRESHOLD surface → residual UPLC.

    The Karda frontend lowers a finite table to a residual UPLC program whose
    accept/reject OUTCOME is decided on-chain by a bounded list-walk fold
    (never a host constant). This CLI drives the surface entry points exposed
    by [Cabol_karda.Surface]:

    {[
      karda version                        # language_version + language_id
      karda compile FILE [-o OUT.uplc]     # legacy or canonical residual
      karda eval FILE                      # legacy/dummy-unit CEK outcome
      karda cost FILE                      # legacy/dummy-unit pluc costs
      karda help
    ]}

    [compile] runs [Surface.compile_auto]: it supports legacy residual
    sources plus the exact canonical FC03 route and configured canonical FC01
    and FC05 teaching-specialization routes, and writes the UPLC residual
    (stdout or [-o]). [eval] and [cost] retain their existing dummy-[Unit]
    invocation semantics; they are not live canonical FC01/FC03/FC05 context
    evaluator/cost commands because those routes need teaching [ScriptContext Data]. For
    legacy sources, [eval] additionally runs the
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
    \    [--beneficiary PKH --minimum INT --deadline INT]\n\
    \  karda compile FILE [-o OUT.uplc] --flagship fc05\n\
    \    --beneficiary PKH --custodian PKH --minimum INT --deadline INT\n\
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
let parse_and_compile ~(path : string)
    ?fc01_specialization ?fc05_specialization (src : string) :
    Compile.compile_outcome option =
  (* Canonical Syntax dispatch is owned by [Surface.compile_auto]; legacy
     vector/TABLE/SCHEMA input retains its existing residual behavior. *)
  try Some (Surface.compile_auto ~path ?fc01_specialization
              ?fc05_specialization src) with
  | Invalid_argument msg ->
      prerr_endline msg;
      None

(** [karda compile FILE] — parse → residual compile → write UPLC (stdout or
    [-o]). The residual's accept/reject outcome is decided on-chain by the
    fold; the host only reads row lovelace amounts. A parse error prints a
    located message and exits non-zero. *)
let cmd_compile (path : string) (out_opt : string option)
    (fc01_specialization : Fc01_live.specialization option)
    (fc05_specialization : Fc05_live.specialization option) : int =
  let src = read_file path in
  (* [Surface.compile_auto ~fc05_specialization] is the sole compilation and
     artifact path. This preflight is only typed structural recognition by the
     FC05 live owner; it prevents the additive FC05 flag from accidentally
     permitting the existing FC03/legacy routes. *)
  let fc05_source_is_structural =
    match fc05_specialization with
    | None -> true
    | Some specialization ->
        (match
           Fc05_live.lower_source ~path
             ~output_guard_id:Surface.public_fc05_output_guard_id
             ~signer_guard_id:Surface.public_fc05_signer_guard_id
             ~output_maximum:Surface.public_fc05_output_maximum
             ~signer_maximum:Surface.public_fc05_signer_maximum
             ~specialization src
         with
         | Ok _ -> true
         | Error error ->
             prerr_endline (Fc05_live.string_of_error error);
             false)
  in
  if not fc05_source_is_structural then 1
  else match parse_and_compile ~path ?fc01_specialization
                   ?fc05_specialization src with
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
    table summary. FC01/FC03 routes need teaching [ScriptContext Data], so
    they have no truthful live-context evaluator here. The resulting CEK
    outcome still has dummy-[Unit] semantics; [eval] is not the live context
    command, and the legacy summary is unavailable for those routes. *)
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
             syntax. Canonical FC01/FC03 routes compile successfully, but they
             are not legacy surface programs, so no table summary is
             available. *)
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
    it is not a truthful live canonical FC01/FC03 cost command because those
    routes need teaching [ScriptContext Data]. Skips with exit 0 + a note when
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

(** Parse the original no-flag [compile] grammar byte-for-byte, adapting only
    the successful result with no FC05 specialization. *)
let parse_legacy_compile_args (args : string list) :
    (string * string option * Fc01_live.specialization option *
     Fc05_live.specialization option, string) result =
  let parse_z flag value =
    try Ok (Z.of_string value) with
    | _ -> Error (Printf.sprintf "karda compile: %s expects an integer, got %S"
                    flag value)
  in
  let missing_value flag =
    Error (Printf.sprintf "karda compile: %s requires an argument" flag)
  in
  let rec loop path out beneficiary minimum deadline = function
    | [] ->
        (match path with
         | None -> Error "karda compile: missing FILE"
         | Some p ->
             (match beneficiary, minimum, deadline with
              | None, None, None -> Ok (p, out, None, None)
              | Some beneficiary, Some minimum, Some deadline ->
                  if beneficiary = "" then
                    Error "karda compile: --beneficiary requires a nonempty PKH"
                  else
                    Ok (p, out,
                        Some { Fc01_live.beneficiary =
                                  Cabol_kernel.Types.Pub_key_hash.of_string beneficiary;
                              minimum; deadline }, None)
              | _ ->
                  Error
                    "karda compile: --beneficiary, --minimum, and --deadline \
                     must be supplied together"))
    | "-o" :: out_path :: rest ->
        if out <> None then Error "karda compile: duplicate -o"
        else loop path (Some out_path) beneficiary minimum deadline rest
    | "-o" :: [] -> Error "karda compile: -o requires an argument"
    | "--beneficiary" :: [] -> missing_value "--beneficiary"
    | "--beneficiary" :: value :: rest ->
        if String.length value >= 2 && String.sub value 0 2 = "--" then
          missing_value "--beneficiary"
        else if beneficiary <> None then
          Error "karda compile: duplicate --beneficiary"
        else loop path out (Some value) minimum deadline rest
    | "--minimum" :: [] -> missing_value "--minimum"
    | "--minimum" :: value :: rest ->
        if String.length value >= 2 && String.sub value 0 2 = "--" then
          missing_value "--minimum"
        else if minimum <> None then Error "karda compile: duplicate --minimum"
        else
          (match parse_z "--minimum" value with
           | Error _ as error -> error
           | Ok value -> loop path out beneficiary (Some value) deadline rest)
    | "--deadline" :: [] -> missing_value "--deadline"
    | "--deadline" :: value :: rest ->
        if String.length value >= 2 && String.sub value 0 2 = "--" then
          missing_value "--deadline"
        else if deadline <> None then Error "karda compile: duplicate --deadline"
        else
          (match parse_z "--deadline" value with
           | Error _ as error -> error
           | Ok value -> loop path out beneficiary minimum (Some value) rest)
    | flag :: _ when String.length flag > 0 && flag.[0] = '-' ->
        Error (Printf.sprintf "karda compile: unknown flag %S" flag)
    | file :: rest ->
        if path <> None then Error "karda compile: unexpected extra argument"
        else loop (Some file) out beneficiary minimum deadline rest
  in
  loop None None None None None args

(** Parse the strict FC05 grammar. This parser is called only when the exact
    [--flagship] token is present, and requires the complete FC05 option group.
    Integer values stay arbitrary-precision until [Fc05_live] validates their
    semantic domain. *)
let parse_fc05_compile_args (args : string list) :
    (string * string option * Fc01_live.specialization option *
     Fc05_live.specialization option, string) result =
  let parse_z flag value =
    try Ok (Z.of_string value) with
    | _ -> Error (Printf.sprintf "karda compile: %s expects an integer, got %S"
                    flag value)
  in
  let is_flag value = String.length value > 0 && value.[0] = '-' in
  let is_integer value =
    try ignore (Z.of_string value); true with _ -> false
  in
  let missing_value flag =
    Error (Printf.sprintf "karda compile: %s requires an argument" flag)
  in
  let rec loop path out flagship beneficiary custodian minimum deadline = function
    | [] ->
        (match path with
         | None -> Error "karda compile: missing FILE"
         | Some p ->
             if not flagship then
               Error "karda compile: --flagship fc05 is required"
             else
               match beneficiary, custodian, minimum, deadline with
               | Some beneficiary, Some custodian, Some minimum, Some deadline ->
                   if beneficiary = "" then
                     Error "karda compile: --beneficiary requires a nonempty PKH"
                   else if custodian = "" then
                     Error "karda compile: --custodian requires a nonempty PKH"
                   else
                     Ok (p, out, None,
                         Some { Fc05_live.beneficiary =
                                   Cabol_kernel.Types.Pub_key_hash.of_string beneficiary;
                               custodian =
                                 Cabol_kernel.Types.Pub_key_hash.of_string custodian;
                               minimum; deadline })
               | _ ->
                   Error
                     "karda compile: --flagship fc05 requires --beneficiary, \
                      --custodian, --minimum, and --deadline")
    | "-o" :: out_path :: rest ->
        if is_flag out_path then missing_value "-o"
        else if out <> None then Error "karda compile: duplicate -o"
        else loop path (Some out_path) flagship beneficiary custodian minimum deadline rest
    | "-o" :: [] -> Error "karda compile: -o requires an argument"
    | "--flagship" :: [] -> missing_value "--flagship"
    | "--flagship" :: value :: rest ->
        if is_flag value then missing_value "--flagship"
        else if flagship then Error "karda compile: duplicate --flagship"
        else if value = "fc01" then
          Error
            "karda compile: --flagship fc01 is not accepted; omit --flagship for the compatible FC01 form"
        else if value <> "fc05" then
          Error
            (Printf.sprintf "karda compile: unknown flagship %S (expected fc05)" value)
        else loop path out true beneficiary custodian minimum deadline rest
    | "--beneficiary" :: [] -> missing_value "--beneficiary"
    | "--beneficiary" :: value :: rest ->
        if is_flag value then
          missing_value "--beneficiary"
        else if beneficiary <> None then
          Error "karda compile: duplicate --beneficiary"
        else loop path out flagship (Some value) custodian minimum deadline rest
    | "--custodian" :: [] -> missing_value "--custodian"
    | "--custodian" :: value :: rest ->
        if is_flag value then
          missing_value "--custodian"
        else if custodian <> None then
          Error "karda compile: duplicate --custodian"
        else loop path out flagship beneficiary (Some value) minimum deadline rest
    | "--minimum" :: [] -> missing_value "--minimum"
    | "--minimum" :: value :: rest ->
        if is_flag value && not (is_integer value) then
          missing_value "--minimum"
        else if minimum <> None then Error "karda compile: duplicate --minimum"
        else
          (match parse_z "--minimum" value with
           | Error _ as error -> error
           | Ok value -> loop path out flagship beneficiary custodian (Some value) deadline rest)
    | "--deadline" :: [] -> missing_value "--deadline"
    | "--deadline" :: value :: rest ->
        if is_flag value && not (is_integer value) then
          missing_value "--deadline"
        else if deadline <> None then Error "karda compile: duplicate --deadline"
        else
          (match parse_z "--deadline" value with
           | Error _ as error -> error
           | Ok value -> loop path out flagship beneficiary custodian minimum (Some value) rest)
    | flag :: _ when String.length flag > 0 && flag.[0] = '-' ->
        Error (Printf.sprintf "karda compile: unknown flag %S" flag)
    | file :: rest ->
        if path <> None then Error "karda compile: unexpected extra argument"
        else loop (Some file) out flagship beneficiary custodian minimum deadline rest
  in
  loop None None false None None None None args

let has_effective_flagship_option (args : string list) : bool =
  let rec scan = function
    | [] -> false
    | "--flagship" :: _ -> true
    | ("-o" | "--beneficiary" | "--minimum" | "--deadline") :: [] -> false
    | ("-o" | "--beneficiary" | "--minimum" | "--deadline") :: _ :: rest ->
        scan rest
    | _ :: rest -> scan rest
  in
  scan args

let parse_compile_args (args : string list) :
    (string * string option * Fc01_live.specialization option *
     Fc05_live.specialization option, string) result =
  if has_effective_flagship_option args then
    parse_fc05_compile_args args
  else
    parse_legacy_compile_args args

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
    | Ok (path, out_opt, fc01_specialization, fc05_specialization) ->
        cmd_compile path out_opt fc01_specialization fc05_specialization)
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
