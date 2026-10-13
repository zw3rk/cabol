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

(** [compile] with an explicit optimization request for this call. *)
val compile_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  beneficiary:(string * int) option ->
  deadline:(string * int) option ->
  unit ->
  Cabol_backend.Compile.compile_outcome
