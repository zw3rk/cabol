(** Baseline public v2 teaching surface (installed) — frozen at 4c769021d.

    Exact public signatures: nullary [Validity_datum] and
    [compile_legs : leg list -> outcome] with no [located_leg] /
    [~purpose] / [~accept_span]. Implementation delegates through the private
    compositional bridge in {!V2_teaching_core} (no [List.find_map] collapse). *)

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

let to_public_leg : leg -> V2_teaching_core.public_leg = function
  | Signer s -> V2_teaching_core.Public_leg.Signer s
  | Signer_datum field -> V2_teaching_core.Public_leg.Signer_datum field
  | Validity n -> V2_teaching_core.Public_leg.Validity n
  | Validity_datum -> V2_teaching_core.Public_leg.Validity_datum
  | Paid (a, n) -> V2_teaching_core.Public_leg.Paid (a, n)
  | Redeemer_message m -> V2_teaching_core.Public_leg.Redeemer_message m
  | Redeemer_sha256 h -> V2_teaching_core.Public_leg.Redeemer_sha256 h
  | Authority (t, i) -> V2_teaching_core.Public_leg.Authority (t, i)
  | Mint_one -> V2_teaching_core.Public_leg.Mint_one

let compile_legs (legs : leg list) : Cabol_backend.Compile.compile_outcome =
  V2_teaching_core.compile_public_legs (List.map to_public_leg legs)

let compile_typed (program : Pascore.v2_program) :
    Cabol_backend.Compile.compile_outcome =
  V2_teaching_core.compile_typed ~source:"" program
