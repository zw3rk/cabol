(** A4c bounded SIGNER_PRESENT fixture lowering, extended in A4d with
    short-circuit Boolean graphs for the fixed pairwise 2-of-3 FC03 fixture.
    This is not a general N-of-M or threshold implementation.

    This module is deliberately a library seam, not a CLI route.  It accepts
    a checked AdaBasic Core validator plus nominal [Basic_eval.value] fixture
    arguments, validates the exact SIGNER_PRESENT wedge, and emits a CPS
    program whose CEK execution performs byte equality over a bounded Data
    list.  It does not decode ScriptContext Data. *)

type error = Syntax.error

val unknown_validator : string
val unsupported_purpose : string
val fixture_arity : string
val fixture_nominal_mismatch : string
val residual_bound_exceeded : string
val unsupported_core_expression : string
val unsupported_core_statement : string
val malformed_core : string
val fixture_missing_signer_present : string
val backend_failure : string

val error_to_string : error -> string

type prepared = private {
  contract : Basic_core.contract;
  validator : Basic_core.validator;
  source_filename : string;
  source_content : string;
  list_type_name : string;
  declared_max : Z.t;
  (** Opaque byte sequences, retaining injection order and duplicates. *)
  signer_bytes : string list;
  (** The first required signer, retained for A4c source compatibility. *)
  required_bytes : string;
  (** Required parameter names and opaque bytes in validator parameter order. *)
  required_signers : (string * string) list;
}

type lowering = private {
  program : Cabol_cps.Cps_ast.program;
  (** The CPS AST currently has no term-local spans.  The backend builder
      accepts spans for API stability but discards them; these frontend-owned
      name tables therefore provide exact source attribution for generated
      CPS names and the best available term-level map. *)
  source_map_locs : Cabol_backend.Backend_input.source_map_locs;
}

type compiled = private {
  prepared : prepared;
  lowering : lowering;
  input : Cabol_backend.Backend_input.t;
  config : Cabol_backend.Backend_config.t;
  outcome : Cabol_backend.Compile.compile_outcome;
}

(** Parse and check ordinary located structured AdaBasic source. *)
val check_source :
  filename:string -> string -> (Basic_core.contract, error) result

(** Prepare one selected validator and its nominal fixture arguments.  When
    [validator] is omitted, exactly one source validator must be present. *)
val prepare_source :
  ?validator:string ->
  filename:string ->
  source:string ->
  Basic_eval.value list ->
  (prepared, error) result

(** The Core-side half of [prepare_source], useful for hand-built Core tests. *)
val prepare_core :
  ?validator:string ->
  filename:string ->
  source:string ->
  Basic_core.contract ->
  Basic_eval.value list ->
  (prepared, error) result

(** Lower a prepared fixture to CPS and frontend-owned source-map tables. *)
val lower : prepared -> (lowering, error) result

(** Prepare and lower hand-built Core in one total operation. *)
val lower_core :
  ?validator:string ->
  filename:string ->
  source:string ->
  Basic_core.contract ->
  Basic_eval.value list ->
  (lowering, error) result

val backend_input : prepared -> lowering -> Cabol_backend.Backend_input.t
val backend_config : unit -> Cabol_backend.Backend_config.t

(** Compile through the shared [No_fields] backend.  Backend diagnostics are
    converted to the stable located [backend_failure] error when no artifact
    is produced. *)
val compile_prepared : prepared -> (compiled, error) result

val compile_core :
  ?validator:string ->
  filename:string ->
  source:string ->
  Basic_core.contract ->
  Basic_eval.value list ->
  (compiled, error) result

val compile_source :
  ?validator:string ->
  filename:string ->
  source:string ->
  Basic_eval.value list ->
  (compiled, error) result

(** Compile plus the in-tree reference CEK evaluation convenience. *)
val compile_and_evaluate :
  ?validator:string ->
  filename:string ->
  source:string ->
  Basic_eval.value list ->
  (compiled * Cabol_backend.Eval_reference.t, error) result

val evaluate_compiled : compiled -> Cabol_backend.Eval_reference.t
