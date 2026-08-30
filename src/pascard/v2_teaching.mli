(** Baseline public v2 teaching surface (installed) — frozen at 4c769021d.

    The 4c769 module had no [.mli]; its inferred install surface exported
    [P], [R], [RSS], [hex_bytes], [leg_of_predicate], and [extract_legs] in
    addition to [leg] / [compile_legs] / [compile_typed]. This explicit [.mli]
    preserves that full surface (no retirement). [compile_legs] stays
    compositional via the sealed private teaching core; located / purpose-span
    machinery remains core-only. Canonical_v2 embeds the same sealed core. *)

module P = Pascore
module R = Cabol_backend.Residual_sc_pred
module RSS = Residual_sc_surface

val hex_bytes : string -> bytes option

type leg =
  | Signer of string
  | Signer_datum of string
  | Validity of int
  | Validity_datum
  | Paid of string * int
  | Redeemer_message of string
  | Redeemer_sha256 of string
  | Authority of string * int
  | Mint_one

val leg_of_predicate : P.v2_predicate -> (leg, string) result

val extract_legs : P.v2_statement list -> (leg list, string) result

val compile_legs :
  leg list -> Cabol_backend.Compile.compile_outcome

val compile_typed :
  P.v2_program -> Cabol_backend.Compile.compile_outcome
