(** Datum-bound vesting residual: one artifact, many agreements.

    Compiles the [Lower.Datum_bound] plan — beneficiary PubKeyHash and
    deadline PosixTime read from the V3 spending datum at run time — into a
    residual through [Cabol_backend.Residual_sc_fragment.with_datum_field] /
    [signer_present_bound] / [validity_starts_at_or_after_bound], wrapped in
    an explicit [declare_purpose Guard_spending] before source-map conversion.
    [Backend_input.purpose] alone is metadata and does not gate Minting. *)

module F = Cabol_backend.Residual_sc_fragment

(** Exact source sites for the public teaching shortcut. Legacy callers may
    omit [sites] and keep the historical synthetic line defaults. *)
type sites = {
  beneficiary_field : F.site;
  deadline_field : F.site;
  signer : F.site;
  validity : F.site;
  accept : F.site;
  purpose : F.site;
}

(** Compile the datum-bound plan. [beneficiary] / [deadline] carry
    (field name, 0-based datum index) for the bytes / integer datum fields;
    at least one must be present (the lower guarantees this, anything else
    raises [Invalid_argument]).

    Optional [filename] / [output_file] / [source] / [config] / [sites] are
    additive. When [sites] is supplied, every retained fragment site uses the
    caller span (including the Spending purpose guard). Omitted [sites] keeps
    legacy synthetic lines under [filename]. *)
val compile :
  ?config:Cabol_backend.Backend_config.t ->
  ?filename:string ->
  ?output_file:string ->
  ?source:string ->
  ?sites:sites ->
  beneficiary:(string * int) option ->
  deadline:(string * int) option ->
  unit ->
  Cabol_backend.Compile.compile_outcome
