(** Karda surface — the public array-language source route.

    Canonical array syntax ({!Syntax.parse}) and vector-leg sugar share one
    compile entry point ({!compile_auto}).  The retired tabular dialect is
    rejected at {!Migration} before any parser runs.  The unguarded vector
    leg parser is internal to this module and is not part of the installed
    API. *)

type vector_sc =
  | Vec_signer of string
  | Vec_paid of string * int
  | Vec_valid of int
  | Vec_signer_count of { threshold : int; authorized : string list }

type vector_sc_legs = {
  signers : string list;
  valid : int option;
  paid : (string * int) option;
  signer_count : (int * string list) option;
  redeemer_message : string option;
  redeemer_sha256 : string option;
  valid_from_datum : bool;
  mint_one : (int * string) option;
  authority : (int * string * string * int) option;
  vacuous : bool;
  mode : (Cabol_backend.Backend_artifacts.residual_mode * int) option;
}

val public_fc03_guard_id : string
val public_fc03_default_path : string
val public_fc01_guard_id : string
val public_fc05_output_guard_id : string
val public_fc05_signer_guard_id : string

val parse_vector_sc_legs : string -> (vector_sc_legs, string) result
val parse_vector_sc : string -> (vector_sc, string) result

val compile_vector_sc :
  ?name:string ->
  ?residual_mode:Cabol_backend.Backend_artifacts.residual_mode ->
  vector_sc ->
  Cabol_backend.Compile.compile_outcome

(** [compile_vector_sc] with an explicit optimization request for this call. *)
val compile_vector_sc_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?name:string ->
  ?residual_mode:Cabol_backend.Backend_artifacts.residual_mode ->
  vector_sc ->
  Cabol_backend.Compile.compile_outcome

val compile_vector_sc_legs :
  ?name:string ->
  ?residual_mode:Cabol_backend.Backend_artifacts.residual_mode ->
  ?path:string ->
  vector_sc_legs ->
  Cabol_backend.Compile.compile_outcome

(** [compile_vector_sc_legs] with an explicit optimization request for this call. *)
val compile_vector_sc_legs_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?name:string ->
  ?residual_mode:Cabol_backend.Backend_artifacts.residual_mode ->
  ?path:string ->
  vector_sc_legs ->
  Cabol_backend.Compile.compile_outcome

(** FAM-1 parity gate (lane 90 r6): the retirement below is armed only when
    the locked forward surface expresses every older-route capability. Keep
    [false] until then; flipping it re-arms KARD-SURFACE-RETIRED on every
    route at once. While [false], older routes compile exactly as on main.
    This stays a process-global [ref] so the parity flip is exactly one
    line — the default below — with no call-site or signature churn. Only
    the controller's parity commit flips the default; no test or installed
    client may set it at runtime. Tests pin both states against this one
    switch (older-route BASE behaviour when [false], the retirement
    diagnostic when [true]). *)
val retirement_enabled : bool ref

val compile_auto :
  ?name:string ->
  ?path:string ->
  ?fc01_specialization:Fc01_live.specialization ->
  ?fc05_specialization:Fc05_live.specialization ->
  ?residual_mode:Cabol_backend.Backend_artifacts.residual_mode ->
  ?params_sidecar:string * string ->
  string ->
  Cabol_backend.Compile.compile_outcome

(** [compile_auto] with an explicit optimization request for this call. *)
val compile_auto_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?name:string ->
  ?path:string ->
  ?fc01_specialization:Fc01_live.specialization ->
  ?fc05_specialization:Fc05_live.specialization ->
  ?residual_mode:Cabol_backend.Backend_artifacts.residual_mode ->
  ?params_sidecar:string * string ->
  string ->
  Cabol_backend.Compile.compile_outcome
(** Established installed entry: controlled refusals raise [Invalid_argument].
    Deprecated for new diagnostic consumers — use {!compile_located}.
    [params_sidecar ~(path, text)] (KRD-29) values the source's declared
    script parameters from that deployment sidecar through the R4-P0
    substrate (applied instance, hash-after-apply); without it a parameter
    block compiles as the declared-unvalued AUDIT form (curried, warning,
    not deployable). Sidecar law violations surface as BE-PARAM-* diagnostics
    with no artifacts. *)

val compile_located :
  ?name:string ->
  ?path:string ->
  ?fc01_specialization:Fc01_live.specialization ->
  ?fc05_specialization:Fc05_live.specialization ->
  ?residual_mode:Cabol_backend.Backend_artifacts.residual_mode ->
  string ->
  Cabol_backend.Compile.compile_outcome

(** [compile_located] with an explicit optimization request for this call. *)
val compile_located_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?name:string ->
  ?path:string ->
  ?fc01_specialization:Fc01_live.specialization ->
  ?fc05_specialization:Fc05_live.specialization ->
  ?residual_mode:Cabol_backend.Backend_artifacts.residual_mode ->
  string ->
  Cabol_backend.Compile.compile_outcome
(** Additive structured compile: native codes, filename, half-open spans, and
    honest Parser/Typing/Lowering origins. Does not call {!compile_auto} for
    controlled rejection and does not parse exception text. *)

(** Narrow additive entry for the installed public compile profile: same
    structured diagnostics as {!compile_located}, but stamps owning Source Map
    v3 [file] to the exact pretty UPLC destination. Does not extend the
    established {!compile_auto} / {!compile_located} /
    {!compile_without_header} signatures. *)
val compile_located_for_output :
  ?name:string ->
  ?path:string ->
  ?fc01_specialization:Fc01_live.specialization ->
  ?fc05_specialization:Fc05_live.specialization ->
  ?residual_mode:Cabol_backend.Backend_artifacts.residual_mode ->
  output_file:string ->
  string ->
  Cabol_backend.Compile.compile_outcome

(** [compile_located_for_output] with an explicit optimization request for this call. *)
val compile_located_for_output_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?name:string ->
  ?path:string ->
  ?fc01_specialization:Fc01_live.specialization ->
  ?fc05_specialization:Fc05_live.specialization ->
  ?residual_mode:Cabol_backend.Backend_artifacts.residual_mode ->
  output_file:string ->
  string ->
  Cabol_backend.Compile.compile_outcome

type expected_route = [ `Fc01 | `Fc03 | `Fc05 ]

(** Additive one-pass entry for an explicitly owned flagship route. Parses,
    checks, enforces [expected_route], and lowers exactly once. Raises
    [Invalid_argument] like {!compile_auto}. Owned Expected routes do not
    consume [name] or [residual_mode] (vector-only); those options are omitted. *)
val compile_expected_route :
  expected_route:expected_route ->
  ?path:string ->
  ?fc01_specialization:Fc01_live.specialization ->
  ?fc05_specialization:Fc05_live.specialization ->
  string ->
  Cabol_backend.Compile.compile_outcome

(** [compile_expected_route] with an explicit optimization request for this call. *)
val compile_expected_route_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  expected_route:expected_route ->
  ?path:string ->
  ?fc01_specialization:Fc01_live.specialization ->
  ?fc05_specialization:Fc05_live.specialization ->
  string ->
  Cabol_backend.Compile.compile_outcome

type canonical_route =
  [ `Fc01 | `Fc03 | `Fc05 | `Array_live | `Value_view | `Unsupported ]

val canonical_route : Syntax.program -> canonical_route

val decode_hex : string -> bytes option

val vector_shape_error : string

val family_policy_of : Syntax.program -> Family_policy.legs option

val compile_without_header :
  ?name:string ->
  ?path:string ->
  ?fc01_specialization:Fc01_live.specialization ->
  ?fc05_specialization:Fc05_live.specialization ->
  ?residual_mode:Cabol_backend.Backend_artifacts.residual_mode ->
  ?params_sidecar:string * string ->
  string ->
  Cabol_backend.Compile.compile_outcome

(** [compile_without_header] with an explicit optimization request for this call. *)
val compile_without_header_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?name:string ->
  ?path:string ->
  ?fc01_specialization:Fc01_live.specialization ->
  ?fc05_specialization:Fc05_live.specialization ->
  ?residual_mode:Cabol_backend.Backend_artifacts.residual_mode ->
  ?params_sidecar:string * string ->
  string ->
  Cabol_backend.Compile.compile_outcome

(** Whether the source declares a KRD-29 parameter block (the honesty gate the
    CLI verbs that cannot value parameters run: [eval] / [cost] / the public
    compile profile refuse such sources rather than mis-reporting an audit
    form). A parse failure is [false] — the source's own error surfaces on
    its normal route. *)
val source_declares_params : string -> bool

val compile_minting_legs :
  path:string ->
  residual_mode:Cabol_backend.Backend_artifacts.residual_mode ->
  vector_sc_legs ->
  Cabol_backend.Compile.compile_outcome

(** [compile_minting_legs] with an explicit optimization request for this call. *)
val compile_minting_legs_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  path:string ->
  residual_mode:Cabol_backend.Backend_artifacts.residual_mode ->
  vector_sc_legs ->
  Cabol_backend.Compile.compile_outcome

val compile_redeemer_legs :
  path:string ->
  residual_mode:Cabol_backend.Backend_artifacts.residual_mode ->
  vector_sc_legs ->
  Cabol_backend.Compile.compile_outcome

(** [compile_redeemer_legs] with an explicit optimization request for this call. *)
val compile_redeemer_legs_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  path:string ->
  residual_mode:Cabol_backend.Backend_artifacts.residual_mode ->
  vector_sc_legs ->
  Cabol_backend.Compile.compile_outcome

(** Scan ``unchecked:`` and merge it with the command line. [Error] is a
    located unknown-class diagnostic. [Some message] is another route
    refusing a class that stays off. *)
val resolve_check_policy :
  filename:string ->
  string ->
  Cabol_common.Check_policy.cli ->
  (Cabol_common.Check_policy.t * string option, string) result

(** The product CLI warns once, then offers that policy to compile. *)
val with_check_policy : Cabol_common.Check_policy.t -> (unit -> 'a) -> 'a

(** The route refusal as the CLI prints it: [file:line:col: KARD-E2840:
    message], pointing at the source directive that suppresses a class,
    or at the input file point for a command-line-only suppression. *)
val refusal_text :
  filename:string -> Cabol_common.Check_policy.t -> string -> string

val compile_datum_deadline_legs :
  path:string ->
  residual_mode:Cabol_backend.Backend_artifacts.residual_mode ->
  vector_sc_legs ->
  Cabol_backend.Compile.compile_outcome

(** [compile_datum_deadline_legs] with an explicit optimization request for this call. *)
val compile_datum_deadline_legs_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  path:string ->
  residual_mode:Cabol_backend.Backend_artifacts.residual_mode ->
  vector_sc_legs ->
  Cabol_backend.Compile.compile_outcome

val compile_family_datum_bound :
  ?residual_mode:Cabol_backend.Backend_artifacts.residual_mode ->
  path:string ->
  Family_policy.legs ->
  Cabol_backend.Compile.compile_outcome

(** [compile_family_datum_bound] with an explicit optimization request for this call. *)
val compile_family_datum_bound_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?residual_mode:Cabol_backend.Backend_artifacts.residual_mode ->
  path:string ->
  Family_policy.legs ->
  Cabol_backend.Compile.compile_outcome
