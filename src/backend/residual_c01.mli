(** Product CABOL residual C01 on ScriptContext [Data] (Tier-12 X1).

    Builds a minimal CPS program stamped [language_id = "cabol"] that projects
    redeemer + lovelace (TxInfo fee teaching axis) via BE-009 primops and
    evaluates with [Eval_reference.evaluate_validator_with_data].

    Not surface CABOL multi-require lowering — residual product path for family
    agreement / anti-theater field-dependent CEK. *)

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
