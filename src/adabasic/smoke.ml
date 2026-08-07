(** AdaBasic vertical smoke: hand CPS → [Compile.compile_from_cps].

    Gate 4 start: prove the prototype track can produce UPLC without a surface
    frontend. No parser, no field access, no product semantics. *)

open Cabol_backend

let language_id = "adabasic"
let language_version = "0.0.0"

(** Minimal always-accept CPS via [Cps_builder] (safe under [No_fields]). *)
let smoke_program () : Cabol_cps.Cps_ast.program =
  Cps_builder.c00_accept ~name:"AdaBasic-smoke" ()

(** Build [Backend_input.t] for a smoke program.

    Purpose is the typed kernel ADT ([Script_context.Spending] by default). *)
let make_input
    ?(purpose = Some Cabol_kernel.Script_context.Spending)
    (program : Cabol_cps.Cps_ast.program) : Backend_input.t =
  {
    program;
    source_files = [];
    field_strategy = No_fields;
    language_id;
    language_version;
    purpose;
    source_map_locs = None;
  }

(** Default-ish config for AdaBasic smoke (pretty O1, no optional emits). *)
let default_config () : Backend_config.t =
  let c = Backend_config.default () in
  {
    c with
    language_id;
    language_version;
    compiler_version = "adabasic-dev";
    deterministic_seed = "adabasic-smoke";
    emit_source_map = false;
  }

(** Compile the C00-style smoke program through the pure backend.

    Returns the full [Compile.compile_outcome]. Callers (tests) assert
    [artifacts = Some _] and no [Error]-severity diagnostics. *)
let compile_smoke ?config () : Compile.compile_outcome =
  let config = Option.value config ~default:(default_config ()) in
  let input = make_input (smoke_program ()) in
  Compile.compile_from_cps config input

(* -------------------------------------------------------------------------- *)
(* A5: CIP-57-shaped blueprint path (mirrors PasCard PASC-5 / W11).           *)
(* -------------------------------------------------------------------------- *)

(** Escape a string for JSON double-quoted contexts (minimal).

    Copied verbatim from PasCard [src/pascard/smoke.ml] [json_escape]. *)
let json_escape (s : string) : string =
  let buf = Buffer.create (String.length s + 8) in
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.contents buf

(** Flat-encode UPLC text via [pluc] (mirrors PasCard [pluc_flat_encode]).

    Writes the program to a temp file and runs
    [pluc --echo --output-format flat], reading the flat bytes back. Returns
    [Error] when pluc is missing or conversion fails. *)
let pluc_flat_encode (uplc_text : string) : (bytes, string) result =
  let tmp_in = Filename.temp_file "adabasic_bp_" ".uplc" in
  let tmp_out = Filename.temp_file "adabasic_bp_" ".flat" in
  let oc = open_out tmp_in in
  output_string oc uplc_text;
  close_out oc;
  let cmd =
    Printf.sprintf "pluc --echo --output-format flat %s > %s 2>/dev/null"
      (Filename.quote tmp_in) (Filename.quote tmp_out)
  in
  let rc = Sys.command cmd in
  let bytes_opt =
    if rc = 0 && Sys.file_exists tmp_out then (
      let ic = open_in_bin tmp_out in
      let n = in_channel_length ic in
      let b = Bytes.create n in
      really_input ic b 0 n;
      close_in ic;
      Some b)
    else None
  in
  (try Sys.remove tmp_in with _ -> ());
  (try Sys.remove tmp_out with _ -> ());
  match (rc, bytes_opt) with
  | 0, Some b when Bytes.length b > 0 -> Ok b
  | 0, _ -> Error "pluc flat encode produced empty output"
  | rc, _ ->
      Error
        (Printf.sprintf
           "pluc --output-format flat failed (exit %d); ensure pluc on PATH" rc)

(** A5 CIP-57-shaped blueprint with **real** double-CBOR [compiledCode] when
    [pluc] is available; otherwise reports failure honestly (no silent empty
    compiledCode without a flag). [adabasicStub] is [false] when hex is
    present, [true] when pluc is missing or encode fails. Returns [None] when
    [out.artifacts = None]. Mirrors PasCard [blueprint_stub_json] but emits an
    [adabasicStub] key (not [pascardStub]). *)
let blueprint_stub_json ~(title : string) (out : Compile.compile_outcome) :
    string option =
  match out.artifacts with
  | None -> None
  | Some arts ->
      let uplc_chars = String.length arts.uplc_text in
      let compiled_code, is_stub, note =
        match pluc_flat_encode arts.uplc_text with
        | Ok flat ->
            let hex = Cabol_common.Cip57.double_cbor_wrap_hex flat in
            (hex, false, "double-CBOR hex via pluc flat encode")
        | Error msg ->
            ("", true, "compiledCode unavailable: " ^ msg)
      in
      let body =
        Printf.sprintf
          {|{"preamble":{"title":"%s","description":"AdaBasic CIP-57 blueprint (%s)","version":"%s","plutusVersion":"v3","license":"Apache-2.0","language":"%s"},"validators":[{"title":"%s","compiledCode":"%s","compiledCodeNote":"%s","sourceMapPresent":%s,"uplcTextChars":%d}],"definitions":{},"adabasicStub":%s,"buildFingerprint":"%s"}|}
          (json_escape title) (json_escape note) language_version language_id
          (json_escape title) (json_escape compiled_code) (json_escape note)
          (match arts.source_map_v3 with
          | Some _ -> "true"
          | None -> "false")
          uplc_chars
          (if is_stub then "true" else "false")
          (json_escape arts.build_fingerprint)
      in
      Some body

(** A5: alias for [blueprint_stub_json]. Same implementation; the stub flag
    ([adabasicStub]) is [false] when [pluc] produces a real [compiledCode].
    Exposed so callers can use the non-stub spelling once pluc is wired. *)
let blueprint_json ~(title : string) (out : Compile.compile_outcome) :
    string option =
  blueprint_stub_json ~title out
