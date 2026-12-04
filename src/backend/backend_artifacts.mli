(** Artifacts produced by a successful [Compile.compile_from_cps] call.

    Cost reports and pluc evaluation results are intentionally absent —
    those are separate services over this record (PROGRAMME-PLAN §2.2). *)

type structural_report = {
  pre_opt_ok : bool;
  post_opt_ok : bool;
  messages : string list;
}

(** W5-014 residual honesty label.

    - [Host_fold] — compiler decided accept/reject; residual walk absent
    - [Residual] — on-chain CEK decides via primop walk
    - [Fixture_residual] — residual vars host-injected from Sc_fixture
      ([with_sc_fixture]); not pure surface SC Data decode alone *)
type residual_mode = Host_fold | Residual | Fixture_residual

val string_of_residual_mode : residual_mode -> string

(** W8-004: bracketed CLI stamp [HOST-FOLD] | [FIXTURE-RESIDUAL] | [RESIDUAL-SC]. *)
val cli_stamp_of_residual_mode : residual_mode -> string

(** [None] → [HOST-FOLD] (legacy unstamped host fold). *)
val cli_stamp_of_option : residual_mode option -> string

(** R4-P0 compile-time parameter application mode (design-review option
    i-a). [Params_applied] — every declared parameter carried a sidecar
    value; the emitted instance is the deployable artifact and the
    deployment hash is ITS hash (hash-after-apply; never hash the unapplied
    form). [Params_audit] — at least one declared parameter was unvalued;
    the artifact is the curried audit form and is NOT deployable. *)
type params_mode = Params_applied | Params_audit

val string_of_params_mode : params_mode -> string

(** Compile-time parameter stamp next to [build_fingerprint]. Present iff
    the compile declared script parameters. [params_digest] is the sha256
    hex over the canonical params rendering ([Apply_params.digest]):
    declaration order, canonical lowercase CBOR-hex values, so identical
    (declaration, values) produce identical digests regardless of sidecar
    formatting. [params_names] is the declared binder names in order
    (the list a deployment sidecar must match exactly). *)
type params_info = {
  params_digest : string;
  params_names : string list;
  params_mode : params_mode;
}

type t = {
  uplc_program : Cabol_uplc.Uplc_ast.program;
  uplc_text : string;
  uplc_compact_text : string option;
  (** Serialized source-map v3 JSON when requested; [None] if not emitted. *)
  source_map_v3 : string option;
  structural_report : structural_report;
  build_fingerprint : string;
  (** [None] = legacy/unknown (pre-W5-014). Prefer explicit labels. *)
  residual_mode : residual_mode option;
  (** The optimization level ACTUALLY applied, not necessarily the level
      requested in [Backend_config.optimization]: unmapped residual
      artifacts are force-raised to O3+ (constant residuals only fold at
      O3; mapped routes are exempt). When this differs from the request,
      Compile also emits a [BE-OPT-FORCE] info diagnostic. *)
  effective_optimization : Cabol_common.Optimization_level.t;
  script_params_info : params_info option;
  (** R4-P0: [Some _] iff the compile declared script parameters. *)
}
