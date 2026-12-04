(** Canonical FC03 source-to-list-walk residual bridge.

    Signer membership is prepared from the supplied fixture by this module.
    The resulting 0/1 rows are then passed to [Array_core]'s residual
    list-walk; summation, threshold comparison, and the final decision remain
    in UPLC. *)

type error = Typed.error

type extracted

type compiled_artifact

val plan : extracted -> Array_ir.plan
val authorized : extracted -> string list
val threshold : extracted -> Z.t
val require_message : extracted -> string
val source_span : extracted -> Syntax.span

val compile_artifact :
  ?config:Cabol_backend.Backend_config.t ->
  path:string ->
  guard_id:string ->
  ?maximum:Z.t ->
  signers:string list ->
  string ->
  (compiled_artifact, error) result

(** [compile_artifact] with an explicit optimization request for this call. *)
val compile_artifact_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  path:string ->
  guard_id:string ->
  ?maximum:Z.t ->
  signers:string list ->
  string ->
  (compiled_artifact, error) result

val backend_artifact : compiled_artifact -> Cabol_backend.Backend_artifacts.t
val compiled_plan : compiled_artifact -> extracted

(** Re-check the complete public Array IR graph, including order, wiring,
    types, axes, bounds, source spans, and the canonical operation count. *)
val extract :
  ?guard_id:string ->
  ?guard_source:string ->
  ?maximum:Z.t ->
  Array_ir.plan ->
  (extracted, error) result

(** Parse, validate, lower, and strictly extract one canonical FC03 source. *)
val lower_source :
  guard_id:string ->
  ?maximum:Z.t ->
  string ->
  (extracted, error) result

(** Compile a fixture-prepared signer mask.

    Unknown signers simply produce zero rows. Duplicate or over-bound runtime
    signer data is rejected by this language-owned boundary before compilation.
    The residual artifact itself performs the list walk, sum, comparison, and
    accept/error decision and is stamped [Fixture_residual].

    A real whole-program source location and source content are supplied to the
    backend. The current CPS/backend mapping cannot retain the individual Karda
    operation spans: its Source Map v3 therefore exposes only the coarse
    backend [PROGRAM] mapping plus generated internal names. This function does
    not claim fine-grained language mappings. A supplied [config] may customize
    compilation policy, but this route always retains the Karda identity,
    fixture-residual stamp, and source-map emission. *)
val compile_source :
  ?config:Cabol_backend.Backend_config.t ->
  path:string ->
  guard_id:string ->
  ?maximum:Z.t ->
  signers:string list ->
  string ->
  (Cabol_backend.Compile.compile_outcome, error) result

(** [compile_source] with an explicit optimization request for this call. *)
val compile_source_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  path:string ->
  guard_id:string ->
  ?maximum:Z.t ->
  signers:string list ->
  string ->
  (Cabol_backend.Compile.compile_outcome, error) result
