(** Datum-bound vesting residual: one artifact, many agreements.

    Compiles the [Lower.Datum_bound] plan — beneficiary PubKeyHash and
    deadline PosixTime read from the V3 spending datum at run time — into a
    residual through [Cabol_backend.Residual_sc_fragment.with_datum_field] /
    [signer_present_bound] / [validity_starts_at_or_after_bound]. The route
    carries the S-02 Spending purpose gate. *)

(** Compile the datum-bound plan. [beneficiary] / [deadline] carry
    (field name, 0-based datum index) for the bytes / integer datum fields;
    at least one must be present (the lower guarantees this, anything else
    raises [Invalid_argument]). *)
val compile :
  beneficiary:(string * int) option ->
  deadline:(string * int) option ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** Compile the PAS-26 param-bound plan (residual-closure 2026-10-05): the
    signer / validity operands are script parameters whose values arrive
    from the deployment sidecar at compile time ([?config] carries
    [script_params]). The declared parameters are the CPS program's LEADING
    binders ([declared @ ["ctx"]]); each consumed parameter is decoded once
    at entry ([unBData] / [unIData]) and the same residual signer/validity
    walks as [compile] consume it. Without sidecar values this emits the
    full curried audit form — not deployable. Raises [Invalid_argument] on
    a plan with no declared parameter or no leg (the lower guarantees
    both). *)
val compile_params :
  ?config:Cabol_backend.Backend_config.t ->
  declared:string list ->
  signer:string option ->
  validity:string option ->
  unit ->
  Cabol_backend.Compile.compile_outcome
