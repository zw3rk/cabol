(** Baseline public v2 teaching surface.

    [compile_legs] / [compile_typed] stay compositional through the sealed
    private teaching core. Residual line-DSL helpers are not a public product
    compile route. *)

module P = Pascore
module R = Cabol_backend.Residual_sc_pred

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
