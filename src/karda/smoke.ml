(** Karda vertical smoke: hand CPS → [Compile.compile_from_cps].

    Gate 4 start: prove the prototype track can produce UPLC without a surface
    frontend. No parser, no field access, no product semantics.

    L41 sync note: this file is an accepted near-copy of the Cardalog smoke
    (src/cardalog/smoke.ml) — same skeleton, different language_id/version
    constants. Keep the two in sync when the backend input/config records
    change; the shared skeleton deliberately lives per-language because each
    pins its own identity strings. *)

open Cabol_backend

let language_id = "karda"
let language_version = "0.0.0"

(** Minimal always-accept CPS via [Cps_builder] (safe under [No_fields]). *)
let smoke_program () : Cabol_cps.Cps_ast.program =
  let program = Cps_builder.c00_accept ~name:"Karda-smoke" () in
  { program with body = Cabol_cps.Cps_ast.strip_locations program.body }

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

(** Default-ish config for Karda smoke (pretty O1, no optional emits). *)
let default_config () : Backend_config.t =
  let c = Backend_config.default () in
  {
    c with
    language_id;
    language_version;
    compiler_version = "karda-dev";
    deterministic_seed = "karda-smoke";
    emit_source_map = false;
  }

(** Compile the C00-style smoke program through the pure backend.

    Returns the full [Compile.compile_outcome]. Callers (tests) assert
    [artifacts = Some _] and no [Error]-severity diagnostics. *)
let compile_smoke ?config () : Compile.compile_outcome =
  let config = Option.value config ~default:(default_config ()) in
  let input = make_input (smoke_program ()) in
  Compile.compile_from_cps config input
