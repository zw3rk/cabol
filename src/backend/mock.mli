(** Deterministic mock of [Compile.compile_from_cps] for caller tests.

    Same package and same signature as the real backend entry point. Does
    **not** run CPS opt, codegen, or UPLC validation — returns synthetic
    artifacts / diagnostics only.

    Behaviour (stable for tests of callers):
    - [Backend_input.No_fields] with any [Cps_ast.TSelect] in the program →
      [Error] diagnostic [BE-E010], [artifacts = None]
    - otherwise → success with deterministic fake UPLC text and fingerprint
      derived from config + program name (byte-identical on repeated calls)

    Use this when testing CLI/LSP/batch orchestration without depending on
    Phase B real codegen. *)

val compile_from_cps :
  Backend_config.t -> Backend_input.t -> Compile.compile_outcome
