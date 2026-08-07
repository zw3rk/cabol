(** Product CABOL **family residual** C01 on ScriptContext [Data] (DEF-001 / X1).

    This is the product residual path for CABOL-language_id C01 observational
    agreement: same residual UPLC, different [Sc_fixture] Data blobs → opposite
    CEK outcomes via [evaluate_validator_with_data].

    Host-IF [c01_vesting_*.cabol] bodies remain an optional teaching parallel
    path only — they are not the residual SC product path.

    Not full surface multi-require lowering from arbitrary CABOL AST. *)

(** Accept iff fixture redeemer = [redeemer_need] (default 0) and
    [need ≤ lovelace_have] projected from SC Data at UPLC runtime. *)
val eval_c01 :
  ?redeemer_need:int ->
  ?need:int ->
  Cabol_kernel.Sc_fixture.t ->
  Compile.compile_outcome * Eval_reference.t

(** Compile residual only (for fingerprints / UPLC inspection). *)
val compile_c01 :
  ?redeemer_need:int ->
  ?need:int ->
  unit ->
  Compile.compile_outcome
